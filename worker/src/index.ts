import { Hono } from "hono";
import { cors } from "hono/cors";
import { z } from "zod";
import type { AiChatRequest, VisionSyncRequest, WaitUntilContext, WorkerBindings } from "./types.js";
import { fetchBrawlersCatalog } from "./services/brawlify.js";
import {
  fetchActiveEvents,
  fetchClubDetails,
  fetchEnrichedPlayer,
  fetchPlayerBattleLog,
  sanitizePlayerTag,
} from "./services/brawlstars.js";
import { analyzeBattleLogForensics } from "./services/battlelog_forensics.js";
import { evaluateShopOffer } from "./services/game_constants_2026.js";
import { scoreMapForRoster } from "./services/map_scoring_engine.js";
import { inspectLinkSafely } from "./services/security_inspector.js";
import { getCurrentSeason } from "./services/season_data.js";
import { getLiveNewsFeed } from "./services/news_service.js";
import { runCoachChatStream, runGeminiCoachChat, runVisionSync } from "./services/gemini_agent.js";
import { runDeepAnalyticsWithFallback } from "./services/python_bridge.js";

const app = new Hono<{ Bindings: WorkerBindings }>();

app.use("*", async (c, next) => {
  const allowed = (c.env.ALLOWED_ORIGINS || "*").trim();
  const middleware = cors({
    origin: allowed === "*" ? "*" : allowed.split(",").map((s) => s.trim()),
    allowMethods: ["GET", "POST", "OPTIONS"],
    allowHeaders: ["Content-Type", "Authorization", "X-StarrIQ-Client"],
    maxAge: 86400,
  });
  return middleware(c, next);
});

app.use("*", async (c, next) => {
  const started = Date.now();
  await next();
  c.header("X-Content-Type-Options", "nosniff");
  c.header("Referrer-Policy", "no-referrer");
  console.log(
    JSON.stringify({
      message: "http_request",
      method: c.req.method,
      path: c.req.path,
      status: c.res.status,
      durationMs: Date.now() - started,
    })
  );
});

async function checkRateLimit(
  request: Request,
  limitPerMin: number,
  ctx: WaitUntilContext
): Promise<boolean> {
  const ip = request.headers.get("CF-Connecting-IP") || "local";
  const minuteBucket = Math.floor(Date.now() / 60000);
  const keyReq = new Request(`https://starriq-ratelimit.local/${encodeURIComponent(ip)}/${minuteBucket}`);
  const cache = caches.default;
  const hit = await cache.match(keyReq);
  const currentCount = hit ? Number(await hit.text()) || 0 : 0;
  if (currentCount >= limitPerMin) return false;
  ctx.waitUntil(
    cache.put(
      keyReq,
      new Response(String(currentCount + 1), {
        headers: { "Cache-Control": "public, max-age=65" },
      })
    )
  );
  return true;
}

const AiChatBodySchema = z.object({
  message: z.string().min(1).max(4000),
  locale: z.enum(["fa", "en"]).default("fa"),
  accountContext: z.object({
    tag: z.string().min(2).max(20),
    name: z.string().min(1).max(80),
    trophies: z.number().int().min(0),
    highestTrophies: z.number().int().min(0),
    threeVsThreeVictories: z.number().int().min(0),
    soloVictories: z.number().int().min(0),
    duoVictories: z.number().int().min(0),
    clubTag: z.string().nullable().optional(),
    clubName: z.string().nullable().optional(),
    rankedCurrent: z.string().nullable().optional(),
    rankedElo: z.number().int().min(0).nullable().optional(),
    rankedHighest: z.string().nullable().optional(),
    fameTier: z.string().nullable().optional(),
    famePoints: z.number().int().min(0).nullable().optional(),
    prestigeCount: z.number().int().min(0).nullable().optional(),
    ownedBrawlers: z.number().int().min(0),
    totalBrawlers: z.number().int().min(1),
    power11Count: z.number().int().min(0),
    hyperchargeCount: z.number().int().min(0),
    timezoneOffsetMinutes: z.number().int().min(-720).max(840).optional(),
    resources: z
      .object({
        gems: z.number().int().min(0),
        coins: z.number().int().min(0),
        powerPoints: z.number().int().min(0),
        bling: z.number().int().min(0),
        updatedAt: z.string().optional(),
      })
      .nullable()
      .optional(),
    cosmetics: z
      .object({
        rareSkins: z.number().int().min(0).optional(),
        superRareSkins: z.number().int().min(0).optional(),
        epicSkins: z.number().int().min(0).optional(),
        mythicSkins: z.number().int().min(0).optional(),
        legendarySkins: z.number().int().min(0).optional(),
        hyperchargeSkins: z.number().int().min(0).optional(),
        sprays: z.number().int().min(0).optional(),
        pins: z.number().int().min(0).optional(),
        profileIcons: z.number().int().min(0).optional(),
        accountCreationYear: z.number().int().min(2017).max(2030).nullable().optional(),
      })
      .nullable()
      .optional(),
    personalMemory: z
      .object({
        pushGoal: z.string().max(240).optional(),
        preferredModes: z.array(z.string().max(60)).max(10).optional(),
        favoriteBrawlers: z.array(z.string().max(60)).max(12).optional(),
        dislikedBrawlers: z.array(z.string().max(60)).max(15).optional(),
        notes: z.string().max(600).optional(),
        aiTone: z.enum(["bro", "balanced", "concise"]).optional(),
      })
      .nullable()
      .optional(),
    trophyRoadNext: z
      .object({
        target: z.number().int().min(0),
        remaining: z.number().int().min(0),
        rewardLabel: z.string().max(120),
      })
      .nullable()
      .optional(),
    powerIndex: z.any().optional(),
    topUpgradeCandidates: z.array(z.any()).optional(),
    easyPushBrawlers: z.array(z.any()).optional(),
    seasonEndsAtUtc: z.string().optional(),
    battleLogSummary: z.any().optional(),
    focusedBrawler: z.any().optional(),
    brawlerRosterCompact: z.array(z.any()).max(150).optional(),
  }),
  history: z
    .array(
      z.object({
        role: z.enum(["user", "assistant"]),
        content: z.string().max(4000),
      })
    )
    .max(20)
    .optional(),
  imageBase64: z.string().max(6_500_000).optional(),
  imageMimeType: z.enum(["image/jpeg", "image/png", "image/webp"]).optional(),
});

app.get("/", (c) =>
  c.json({
    service: "StarrIQ Tactical Gateway",
    version: "1.3.0",
    engine: "StarrIQ Tactical Core",
    endpoints: [
      "/api/v1/health",
      "/api/v1/player/:tag",
      "/api/v1/player/:tag/battlelog",
      "/api/v1/club/:clubTag",
      "/api/v1/brawlers",
      "/api/v1/events/active",
      "/api/v1/maps/analyze",
      "/api/v1/season/current",
      "/api/v1/news",
      "/api/v1/security/inspect-link",
      "/api/v1/shop/evaluate",
      "/api/v1/analytics/deep",
      "/api/v1/ai/chat",
      "/api/v1/ai/chat/stream",
      "/api/v1/ai/vision-sync",
    ],
  })
);

app.get("/api/v1/health", (c) =>
  c.json({
    status: "ok",
    version: "1.3.0",
    engine: "StarrIQ Tactical Core",
    timestamp: new Date().toISOString(),
    ready: {
      tacticalCore: Boolean(c.env.GEMINI_API_KEY?.trim()),
      gameApi: Boolean(c.env.BRAWL_STARS_API_TOKEN?.trim()),
      liveFeeds: true,
      scamShield: true,
    },
  })
);

app.get("/api/v1/club/:clubTag", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const tag = sanitizePlayerTag(c.req.param("clubTag"));
  if (!tag) return c.json({ error: "Invalid club tag." }, 400);
  try {
    const club = await fetchClubDetails(tag, c.env, c.executionCtx);
    return c.json(club);
  } catch (error) {
    const code = error instanceof Error ? error.message : "CLUB_ERROR";
    if (code === "CLUB_NOT_FOUND") return c.json({ error: "Club not found." }, 404);
    return c.json({ error: "Failed to fetch live club details.", code }, 502);
  }
});

app.get("/api/v1/player/:tag/battlelog", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const tag = sanitizePlayerTag(c.req.param("tag"));
  if (!tag) return c.json({ error: "Invalid player tag." }, 400);
  const tzOffset = Number(c.req.query("tzOffset") ?? "210");
  try {
    const items = await fetchPlayerBattleLog(tag, c.env, c.executionCtx);
    const forensics = analyzeBattleLogForensics(
      `#${tag}`,
      items,
      Number.isFinite(tzOffset) ? tzOffset : 210
    );
    return c.json({ tag: `#${tag}`, count: items.length, items, forensics });
  } catch (error) {
    const code = error instanceof Error ? error.message : "BATTLELOG_ERROR";
    return c.json({ error: "Failed to fetch battle log.", code }, 502);
  }
});

app.get("/api/v1/player/:tag", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const tag = sanitizePlayerTag(c.req.param("tag"));
  if (!tag) return c.json({ error: "Invalid player tag." }, 400);
  try {
    const profile = await fetchEnrichedPlayer(tag, c.env, c.executionCtx);
    return c.json(profile);
  } catch (error) {
    const code = error instanceof Error ? error.message : "UNKNOWN_ERROR";
    if (code === "PLAYER_NOT_FOUND") return c.json({ error: "Player tag not found." }, 404);
    return c.json({ error: "Failed to fetch live player profile.", code }, 502);
  }
});

app.post("/api/v1/security/inspect-link", async (c) => {
  const raw = (await c.req.json().catch(() => null)) as { url?: string } | null;
  if (!raw?.url || typeof raw.url !== "string" || raw.url.trim().length > 2048) {
    return c.json({ error: "Missing or invalid url." }, 400);
  }
  const result = await inspectLinkSafely(raw.url);
  return c.json(result);
});

app.post("/api/v1/maps/analyze", async (c) => {
  const body = (await c.req.json().catch(() => null)) as {
    playerTag?: string;
    mapId?: number;
    mapName?: string;
    modeName?: string;
    dislikedBrawlers?: string[];
  } | null;
  const tag = sanitizePlayerTag(body?.playerTag ?? "");
  if (!tag) return c.json({ error: "Valid playerTag required." }, 400);
  try {
    const [player, events, battleLog] = await Promise.all([
      fetchEnrichedPlayer(tag, c.env, c.executionCtx),
      fetchActiveEvents(c.env, c.executionCtx),
      fetchPlayerBattleLog(tag, c.env, c.executionCtx).catch(() => []),
    ]);
    const matched =
      events.find((e) => (body?.mapId && (e.mapId === body.mapId || e.slotId === body.mapId))) ??
      events.find((e) => body?.mapName && e.mapName.toLowerCase() === body.mapName.toLowerCase()) ??
      events[0];
    if (!matched) return c.json({ error: "No active event found." }, 404);
    const analysis = scoreMapForRoster(matched, player.brawlers, battleLog, body?.dislikedBrawlers ?? []);
    return c.json(analysis);
  } catch (error) {
    const code = error instanceof Error ? error.message : "MAP_ANALYZE_ERROR";
    return c.json({ error: "Failed to analyze map.", code }, 502);
  }
});

app.post("/api/v1/shop/evaluate", async (c) => {
  const body = (await c.req.json().catch(() => null)) as {
    priceGems?: number;
    items?: Record<string, number>;
  } | null;
  if (!body || typeof body.priceGems !== "number" || body.priceGems <= 0) {
    return c.json({ error: "Valid priceGems required." }, 400);
  }
  return c.json(evaluateShopOffer(body.items ?? {}, body.priceGems));
});

app.get("/api/v1/news", async (c) => {
  try {
    const category = c.req.query("category");
    const feed = await getLiveNewsFeed(c.env, c.executionCtx, category);
    return c.json(feed);
  } catch (error) {
    console.error(JSON.stringify({ message: "news_fetch_failed", error: String(error) }));
    return c.json({ error: "Failed to fetch live news feed." }, 502);
  }
});

app.get("/api/v1/brawlers", async (c) => {
  try {
    const list = await fetchBrawlersCatalog(c.env, c.executionCtx);
    return c.json({ count: list.length, list });
  } catch {
    return c.json({ error: "Failed to fetch brawlers catalog." }, 502);
  }
});

app.get("/api/v1/events/active", async (c) => {
  try {
    const events = await fetchActiveEvents(c.env, c.executionCtx);
    return c.json({ count: events.length, events });
  } catch {
    return c.json({ error: "Failed to fetch active events." }, 502);
  }
});

app.get("/api/v1/season/current", async (c) => {
  const season = await getCurrentSeason(c.env);
  return c.json(season);
});

app.post("/api/v1/analytics/deep", async (c) => {
  const rawBody = await c.req.json().catch(() => null);
  if (!rawBody) return c.json({ error: "Invalid payload." }, 400);
  const intelligence = await runDeepAnalyticsWithFallback(rawBody as never, c.env, c.executionCtx);
  return c.json(intelligence);
});

app.post("/api/v1/ai/chat", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const rawBody = await c.req.json().catch(() => null);
  const parsed = AiChatBodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: "Invalid chat payload.", issues: parsed.error.issues }, 400);
  }
  try {
    const response = await runGeminiCoachChat(parsed.data as AiChatRequest, c.env, c.executionCtx);
    return c.json(response);
  } catch (error) {
    const code = error instanceof Error ? error.message : "CORE_ERROR";
    if (code === "MISSING_AI_KEY") {
      return c.json({ error: "StarrIQ Tactical Core credentials are not configured." }, 503);
    }
    console.error(JSON.stringify({ message: "ai_chat_failed", error: code }));
    return c.json({ error: "StarrIQ Tactical Core failed to generate a reply." }, 502);
  }
});

app.post("/api/v1/ai/chat/stream", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const rawBody = await c.req.json().catch(() => null);
  const parsed = AiChatBodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: "Invalid chat payload.", issues: parsed.error.issues }, 400);
  }
  const stream = runCoachChatStream(parsed.data as AiChatRequest, c.env, c.executionCtx);
  return new Response(stream, {
    headers: {
      "Content-Type": "text/event-stream; charset=utf-8",
      "Cache-Control": "no-cache, no-transform",
      Connection: "keep-alive",
    },
  });
});

app.post("/api/v1/ai/vision-sync", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const rawBody = await c.req.json().catch(() => null);
  if (!rawBody || typeof (rawBody as VisionSyncRequest).imageBase64 !== "string") {
    return c.json({ error: "Invalid vision-sync payload." }, 400);
  }
  try {
    const result = await runVisionSync(rawBody as VisionSyncRequest, c.env);
    return c.json(result);
  } catch (error) {
    const code = error instanceof Error ? error.message : "VISION_ERROR";
    if (code === "MISSING_AI_KEY") {
      return c.json({ error: "StarrIQ Tactical Core credentials are not configured." }, 503);
    }
    return c.json({ error: "Screenshot extraction failed." }, 502);
  }
});

app.notFound((c) => c.json({ error: "Route not found." }, 404));
app.onError((err, c) => {
  console.error(JSON.stringify({ message: "unhandled_worker_error", error: err.message, path: c.req.path }));
  return c.json({ error: "Internal server error." }, 500);
});

export default {
  fetch: app.fetch,
} satisfies ExportedHandler<WorkerBindings>;
