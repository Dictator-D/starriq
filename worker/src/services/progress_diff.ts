import type {
  EnrichedPlayerProfile,
  ProgressAlertEvent,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { sendOneSignalPush } from "./onesignal.js";

/**
 * Real-Time Account Progress Diff & Instant Prestige Alert Engine (v1.4.0)
 *
 * - Persists a compact baseline snapshot per player tag in KV (`snapshot:v1:<TAG>`).
 * - Whenever a live API fetch runs (app launch, resume, manual refresh, or Cron sweep),
 *   diffs live trophies, Prestige levels (per-brawler & total), Ranked rank, Fame tier,
 *   and Level 11 count against the previous snapshot.
 * - Immediately emits structured `progressEvents` back to the client AND fires a
 *   targeted OneSignal push (`include_aliases: { external_id: [tag] }`).
 * - First snapshot for a tag establishes baseline silently (zero spam).
 */

const SNAPSHOT_PREFIX = "snapshot:v1:";
const TRACKED_TAGS_KEY = "tracked:tags:v1";
const SNAPSHOT_TTL_SECONDS = 60 * 60 * 24 * 90; // 90 days
const MAX_TRACKED_TAGS = 120;
const MAX_SWEEP_PER_CRON = 15;

interface BrawlerSnap {
  id: number;
  name: string;
  power: number;
  trophies: number;
  prestige: number;
}

interface PlayerProgressSnapshot {
  tag: string;
  trophies: number;
  totalPrestige: number;
  power11Count: number;
  rankedRankId: number;
  rankedTier: string;
  fameTier: string;
  famePoints: number;
  brawlers: Record<string, BrawlerSnap>;
  updatedAt: string;
}

const FA_DIGITS = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"];
function toFaDigits(input: string): string {
  return input.replace(/\d/g, (d) => FA_DIGITS[Number(d)] ?? d);
}

function effectivePrestige(prestigeLevel: number | undefined, trophies: number): number {
  return Math.max(prestigeLevel ?? 0, Math.floor(trophies / 1000));
}

function buildSnapshot(profile: EnrichedPlayerProfile): PlayerProgressSnapshot {
  const brawlers: Record<string, BrawlerSnap> = {};
  for (const b of profile.brawlers) {
    brawlers[String(b.id)] = {
      id: b.id,
      name: b.name,
      power: b.power,
      trophies: b.trophies,
      prestige: effectivePrestige(b.prestigeLevel, b.trophies),
    };
  }
  const summedPrestige = Object.values(brawlers).reduce((sum, b) => sum + b.prestige, 0);
  return {
    tag: profile.tag.replace(/^#/, "").toUpperCase(),
    trophies: profile.trophies,
    totalPrestige: Math.max(profile.prestige?.count ?? 0, summedPrestige),
    power11Count: profile.power11Count,
    rankedRankId: profile.ranked?.currentRankId ?? 0,
    rankedTier: profile.ranked?.currentTier ?? "",
    fameTier: profile.fame?.tier ?? "",
    famePoints: profile.fame?.points ?? 0,
    brawlers,
    updatedAt: new Date().toISOString(),
  };
}

export function diffPlayerSnapshots(
  prev: PlayerProgressSnapshot,
  next: PlayerProgressSnapshot,
  nowIso = new Date().toISOString()
): ProgressAlertEvent[] {
  const events: ProgressAlertEvent[] = [];

  // 1. Per-brawler Prestige milestones (highest priority!)
  for (const [idStr, curr] of Object.entries(next.brawlers)) {
    const old = prev.brawlers[idStr];
    if (!old) continue;
    if (curr.prestige > old.prestige) {
      const lvlFa = toFaDigits(String(curr.prestige));
      events.push({
        kind: "prestige_up",
        titleFa: `پرستیژ جدید برای ${curr.name}!`,
        titleEn: `New Prestige on ${curr.name}!`,
        bodyFa: `${curr.name} به پرستیژ ${lvlFa} رسید (${toFaDigits(String(curr.trophies))} کاپ). نشان جدیدت ثبت شد!`,
        bodyEn: `${curr.name} reached Prestige ${curr.prestige} (${curr.trophies} trophies)!`,
        brawlerId: curr.id,
        brawlerName: curr.name,
        newLevel: curr.prestige,
        route: `brawler_detail:${curr.id}`,
        detectedAt: nowIso,
      });
    } else if (curr.power >= 11 && old.power < 11) {
      events.push({
        kind: "new_l11",
        titleFa: `${curr.name} به لول ۱۱ رسید!`,
        titleEn: `${curr.name} hit Power 11!`,
        bodyFa: `ارتقای ${curr.name} به لول ۱۱ با موفقیت در اکانتت شناسایی شد.`,
        bodyEn: `${curr.name} is now maxed at Power 11 on your account.`,
        brawlerId: curr.id,
        brawlerName: curr.name,
        newLevel: 11,
        route: `brawler_detail:${curr.id}`,
        detectedAt: nowIso,
      });
    }
  }

  // 2. Fallback total prestige bump (if API updated aggregate before individual field)
  if (
    events.every((e) => e.kind !== "prestige_up") &&
    next.totalPrestige > prev.totalPrestige
  ) {
    events.push({
      kind: "new_prestige_total",
      titleFa: "مجموع پرستیژ اکانت افزایش یافت!",
      titleEn: "Account Prestige Increased!",
      bodyFa: `پرستیژ کل از ${toFaDigits(String(prev.totalPrestige))} به ${toFaDigits(String(next.totalPrestige))} رسید.`,
      bodyEn: `Total Prestige climbed from ${prev.totalPrestige} to ${next.totalPrestige}.`,
      newLevel: next.totalPrestige,
      route: "prestige",
      detectedAt: nowIso,
    });
  }

  // 3. Ranked promotion
  if (next.rankedRankId > 0 && prev.rankedRankId > 0 && next.rankedRankId > prev.rankedRankId) {
    events.push({
      kind: "ranked_up",
      titleFa: "ارتقای رتبه رنکد!",
      titleEn: "Ranked Promotion!",
      bodyFa: `به رتبه ${next.rankedTier} صعود کردی.`,
      bodyEn: `You climbed to ${next.rankedTier}.`,
      route: "stats",
      detectedAt: nowIso,
    });
  }

  // 4. Fame tier upgrade
  if (
    next.fameTier &&
    prev.fameTier &&
    next.fameTier.toLowerCase() !== prev.fameTier.toLowerCase() &&
    next.famePoints >= prev.famePoints
  ) {
    events.push({
      kind: "fame_up",
      titleFa: "ارتقای سطح فیم!",
      titleEn: "New Fame Tier!",
      bodyFa: `فیم اکانتت به ${next.fameTier} ارتقا پیدا کرد.`,
      bodyEn: `Your account Fame reached ${next.fameTier}.`,
      route: "fame",
      detectedAt: nowIso,
    });
  }

  // 5. Major 1,000-trophy milestone
  const prevBucket = Math.floor(prev.trophies / 1000);
  const nextBucket = Math.floor(next.trophies / 1000);
  if (nextBucket > prevBucket && nextBucket >= 10) {
    const milestone = nextBucket * 1000;
    events.push({
      kind: "trophy_milestone",
      titleFa: `عبور از ${toFaDigits(milestone.toLocaleString("en-US"))} کاپ!`,
      titleEn: `Passed ${milestone.toLocaleString("en-US")} Trophies!`,
      bodyFa: `اکانتت به ${toFaDigits(next.trophies.toLocaleString("en-US"))} کاپ رسید.`,
      bodyEn: `Your account reached ${next.trophies.toLocaleString("en-US")} trophies.`,
      route: "trophy_road",
      detectedAt: nowIso,
    });
  }

  return events;
}

async function registerTrackedTag(tag: string, env: WorkerBindings): Promise<void> {
  const clean = tag.replace(/^#/, "").toUpperCase();
  if (!clean) return;
  const list = (await env.STARRIQ_KV.get<string[]>(TRACKED_TAGS_KEY, "json").catch(() => null)) ?? [];
  const next = [clean, ...list.filter((t) => t !== clean)].slice(0, MAX_TRACKED_TAGS);
  if (next.length === list.length && list[0] === clean) return;
  await env.STARRIQ_KV.put(TRACKED_TAGS_KEY, JSON.stringify(next)).catch(() => {});
}

export async function detectAndPersistProgressEvents(
  sanitizedTag: string,
  profile: EnrichedPlayerProfile,
  env: WorkerBindings,
  ctx: WaitUntilContext,
  options?: { sendPush?: boolean }
): Promise<ProgressAlertEvent[]> {
  const cleanTag = sanitizedTag.replace(/^#/, "").toUpperCase();
  const snapKey = `${SNAPSHOT_PREFIX}${cleanTag}`;
  const prev = await env.STARRIQ_KV.get<PlayerProgressSnapshot>(snapKey, "json").catch(() => null);
  const next = buildSnapshot(profile);

  // Register tag for background Cron monitoring
  ctx.waitUntil(registerTrackedTag(cleanTag, env));

  // Save updated snapshot
  ctx.waitUntil(
    env.STARRIQ_KV.put(snapKey, JSON.stringify(next), {
      expirationTtl: SNAPSHOT_TTL_SECONDS,
    }).catch(() => {})
  );

  if (!prev) {
    return [];
  }

  const events = diffPlayerSnapshots(prev, next);
  if (events.length === 0) return [];

  if (options?.sendPush !== false) {
    // Dispatch targeted push for top milestone (prioritize Prestige!)
    const top = events[0];
    ctx.waitUntil(
      sendOneSignalPush(
        {
          headingFa: top.titleFa,
          headingEn: top.titleEn,
          contentFa: top.bodyFa,
          contentEn: top.bodyEn,
          data: {
            type: "progress_alert",
            kind: top.kind,
            route: top.route,
            ...(top.brawlerId ? { brawlerId: String(top.brawlerId) } : {}),
          },
          externalIds: [cleanTag, `#${cleanTag}`],
        },
        env
      ).catch(() => {})
    );
  }

  return events;
}

/**
 * Periodically checks tracked player tags inside the scheduled Cron trigger
 * so Prestige milestones trigger push alerts even when the app stays closed.
 */
export async function sweepTrackedPlayerProgress(
  env: WorkerBindings,
  _ctx: WaitUntilContext,
  fetchLive: (tag: string) => Promise<EnrichedPlayerProfile>
): Promise<{ checked: number; eventsFound: number }> {
  const tags = (await env.STARRIQ_KV.get<string[]>(TRACKED_TAGS_KEY, "json").catch(() => null)) ?? [];
  const slice = tags.slice(0, MAX_SWEEP_PER_CRON);
  let checked = 0;
  let eventsFound = 0;

  for (const tag of slice) {
    try {
      const profile = await fetchLive(tag);
      checked++;
      if (profile.progressEvents && profile.progressEvents.length > 0) {
        eventsFound += profile.progressEvents.length;
      }
    } catch {
      // Skip transient upstream issues for individual tags.
    }
  }
  if (checked > 0) {
    console.log(JSON.stringify({ message: "progress_sweep_done", checked, eventsFound }));
  }
  return { checked, eventsFound };
}
