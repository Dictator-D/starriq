import type { WaitUntilContext, WorkerBindings } from "../types.js";
import { fetchEnrichedPlayer } from "./brawlstars.js";
import { fetchFreshLiveNewsItems } from "./news_service.js";
import { sendOneSignalPush } from "./onesignal.js";
import { sweepTrackedPlayerProgress } from "./progress_diff.js";
import {
  countSmartAlerts,
  hasSmartAlert,
  insertSmartAlert,
  markSmartAlertNotified,
  sha256Hex,
  type SmartAlertRow,
} from "./supabase_client.js";

// Real-Time Smart Alert Cron Engine (v1.4.0)
//
// Triggered periodically by Cloudflare Cron Trigger (`*/30 * * * *`):
//   1. Fetches genuinely fresh Brawl Stars news/events from live sources.
//   2. Deduplicates strictly against Supabase `smart_alerts` (`source_hash`)
//      with KV secondary guard (`alert:seen:<hash>`) if schema isn't migrated yet.
//   3. Persists newly discovered alerts into `smart_alerts`.
//   4. Dispatches OneSignal push notifications (`target_channel: "push"`).
//   5. Sweeps tracked player tags for new Prestige / Ranked / Fame milestones.
//   6. First-run flood guard: seeds existing articles without spamming old pushes.

const ALERT_INIT_KV_KEY = "alerts:initialized:v1";
const ALERT_SEEN_PREFIX = "alert:seen:v1:";
const MAX_PUSH_PER_RUN = 2;
const MAX_ALERT_AGE_MS = 72 * 60 * 60 * 1000; // 72 hours

export interface AlertSweepResult {
  fetched: number;
  inserted: number;
  pushed: number;
  skippedDuplicates: number;
  seededInitial: boolean;
  supabaseSchemaMissing: boolean;
  progressChecked: number;
  progressEvents: number;
  errors: number;
}

export async function runSmartAlertSweep(
  env: WorkerBindings,
  ctx: WaitUntilContext
): Promise<AlertSweepResult> {
  const result: AlertSweepResult = {
    fetched: 0,
    inserted: 0,
    pushed: 0,
    skippedDuplicates: 0,
    seededInitial: false,
    supabaseSchemaMissing: false,
    progressChecked: 0,
    progressEvents: 0,
    errors: 0,
  };

  try {
    const progressSweep = await sweepTrackedPlayerProgress(env, ctx, (tag) =>
      fetchEnrichedPlayer(tag, env, ctx, { bypassCache: true, sendProgressPush: true })
    ).catch(() => ({ checked: 0, eventsFound: 0 }));
    result.progressChecked = progressSweep.checked;
    result.progressEvents = progressSweep.eventsFound;

    const items = await fetchFreshLiveNewsItems(env, ctx);
    result.fetched = items.length;
    if (items.length === 0) return result;

    // Refresh news feed cache simultaneously so client gets fresh data right away.
    ctx.waitUntil(
      env.STARRIQ_KV.put(
        "news:feed:v5",
        JSON.stringify({
          count: items.length,
          updatedAt: new Date().toISOString(),
          items,
          source: "live_aggregated",
        }),
        { expirationTtl: 1800 }
      ).catch(() => {})
    );

    const kvInit = await env.STARRIQ_KV.get(ALERT_INIT_KV_KEY).catch(() => null);
    const dbCount = await countSmartAlerts(env).catch(() => ({ count: 0, schemaMissing: false }));
    if (dbCount.schemaMissing) result.supabaseSchemaMissing = true;
    const isInitialSeed = !kvInit && dbCount.count === 0;
    if (isInitialSeed) result.seededInitial = true;

    const nowMs = Date.now();
    // Process oldest-to-newest so push ordering is natural.
    const chronological = [...items].reverse();

    for (const item of chronological) {
      const sourceHash =
        item.sourceHash || (await sha256Hex(`${item.externalId ?? item.url}|${item.title.toLowerCase()}`));
      const externalId = item.externalId || item.id;

      // Secondary KV dedupe check (prevents double-pushes even if DB is temporarily unreachable)
      const kvSeen = await env.STARRIQ_KV.get(`${ALERT_SEEN_PREFIX}${sourceHash}`).catch(() => null);
      if (kvSeen) {
        result.skippedDuplicates++;
        continue;
      }

      if (!result.supabaseSchemaMissing) {
        try {
          const check = await hasSmartAlert(sourceHash, env);
          if (check.schemaMissing) {
            result.supabaseSchemaMissing = true;
          } else if (check.exists) {
            result.skippedDuplicates++;
            await env.STARRIQ_KV.put(`${ALERT_SEEN_PREFIX}${sourceHash}`, "1", {
              expirationTtl: 60 * 60 * 24 * 30,
            }).catch(() => {});
            continue;
          }
        } catch (err) {
          result.errors++;
          console.error(
            JSON.stringify({
              message: "alert_dedupe_check_error",
              error: err instanceof Error ? err.message : String(err),
            })
          );
          continue;
        }
      }

      const row: SmartAlertRow = {
        source_hash: sourceHash,
        external_id: externalId,
        category: item.category,
        title: item.title,
        title_fa: item.titleFa,
        summary: item.summary,
        summary_fa: item.summaryFa,
        source_name: item.sourceName,
        url: item.url,
        image_url: item.imageUrl || null,
        published_at: item.publishedAt,
      };

      if (!result.supabaseSchemaMissing) {
        const ins = await insertSmartAlert(row, env);
        if (ins.schemaMissing) {
          result.supabaseSchemaMissing = true;
        } else if (ins.inserted) {
          result.inserted++;
        }
      }

      // Mark seen in KV regardless so retries never duplicate push.
      await env.STARRIQ_KV.put(`${ALERT_SEEN_PREFIX}${sourceHash}`, "1", {
        expirationTtl: 60 * 60 * 24 * 30,
      }).catch(() => {});

      const ageMs = nowMs - Date.parse(item.publishedAt);
      const isFresh = Number.isFinite(ageMs) && ageMs >= -60_000 && ageMs <= MAX_ALERT_AGE_MS;

      if (!isInitialSeed && isFresh && result.pushed < MAX_PUSH_PER_RUN) {
        const push = await sendOneSignalPush(
          {
            headingFa: item.titleFa,
            headingEn: item.title,
            contentFa: item.summaryFa,
            contentEn: item.summary,
            url: item.url,
            imageUrl: item.imageUrl,
            data: {
              category: item.category,
              sourceHash,
              route: "news",
            },
          },
          env
        );
        if (push.ok) {
          result.pushed++;
          if (!result.supabaseSchemaMissing) {
            await markSmartAlertNotified(sourceHash, push.notificationId, env).catch(() => {});
          }
        } else {
          result.errors++;
        }
      }
    }

    if (isInitialSeed) {
      await env.STARRIQ_KV.put(ALERT_INIT_KV_KEY, new Date().toISOString()).catch(() => {});
    }

    console.log(JSON.stringify({ message: "smart_alert_sweep_done", ...result }));
    return result;
  } catch (err) {
    result.errors++;
    console.error(
      JSON.stringify({
        message: "smart_alert_sweep_exception",
        error: err instanceof Error ? err.message : String(err),
      })
    );
    return result;
  }
}
