import { Hono } from "hono";
import { cors } from "hono/cors";
import { z } from "zod";
import type { AiChatRequest, VisionSyncRequest, WaitUntilContext, WorkerBindings } from "./types.js";
import { fetchBrawlersCatalog } from "./services/brawlify.js";
import {
  fetchActiveEvents,
  fetchEnrichedPlayer,
  fetchPlayerBattleLog,
  sanitizePlayerTag,
} from "./services/brawlstars.js";
import { getCurrentSeason } from "./services/season_data.js";
import { getLiveNewsFeed } from "./services/news_service.js";
import { runGeminiCoachChat, runVisionSync } from "./services/gemini_agent.js";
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
  if (currentCount >= limitPerMin) {
    return false;
  }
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
    personalMemory: z
      .object({
        pushGoal: z.string().max(240).optional(),
        preferredModes: z.array(z.string().max(60)).max(10).optional(),
        favoriteBrawlers: z.array(z.string().max(60)).max(12).optional(),
        notes: z.string().max(600).optional(),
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
    battleLogSummary: z
      .object({
        matchesAnalyzed: z.number().int().min(0),
        recentResults: z.array(z.enum(["W", "L", "D"])),
        winRate: z.number(),
        currentStreak: z.number().int(),
        tiltStatus: z.enum(["LOCKED_IN", "STABLE", "TILT_WARNING", "HIGH_TILT"]),
        netTrophyDelta: z.number().int(),
        nemesisName: z.string().nullable().optional(),
        nemesisBrawlerId: z.number().int().nullable().optional(),
        nemesisLosses: z.number().int().nullable().optional(),
      })
      .nullable()
      .optional(),
    powerIndex: z
      .object({
        overallScore: z.number(),
        maxedDepth: z.number(),
        trophyEfficiency: z.number(),
        competitiveMastery: z.number(),
        collectionCompleteness: z.number(),
        grade: z.string(),
      })
      .optional(),
    topUpgradeCandidates: z
      .array(
        z.object({
          id: z.number(),
          name: z.string(),
          power: z.number(),
          trophies: z.number(),
          priorityScore: z.number(),
          coinsNeeded: z.number(),
          ppNeeded: z.number(),
          reasonCode: z.string(),
        })
      )
      .optional(),
    easyPushBrawlers: z
      .array(
        z.object({
          id: z.number(),
          name: z.string(),
          power: z.number(),
          trophies: z.number(),
          gainPotential: z.number(),
        })
      )
      .optional(),
    seasonEndsAtUtc: z.string().optional(),
    focusedBrawler: z
      .object({
        id: z.number(),
        name: z.string(),
        power: z.number(),
        trophies: z.number(),
        highestTrophies: z.number(),
        rarityName: z.string(),
        className: z.string(),
        hasHypercharge: z.boolean(),
        ownedStarPowers: z.array(z.string()),
        missingStarPowers: z.array(z.string()),
        ownedGadgets: z.array(z.string()),
        missingGadgets: z.array(z.string()),
      })
      .optional(),
    brawlerRosterCompact: z
      .array(
        z.object({
          id: z.number(),
          name: z.string(),
          power: z.number(),
          trophies: z.number(),
          hc: z.boolean(),
          highest: z.number().optional(),
          streak: z.number().optional(),
        })
      )
      .max(150)
      .optional(),
  }),
  history: z
    .array(
      z.object({
        role: z.enum(["user", "assistant"]),
        content: z.string().max(4000),
      })
    )
    .max(16)
    .optional(),
  imageBase64: z.string().max(6_500_000).optional(),
  imageMimeType: z.enum(["image/jpeg", "image/png", "image/webp"]).optional(),
});

const VisionSyncBodySchema = z.object({
  imageBase64: z.string().min(20).max(6_500_000),
  imageMimeType: z.enum(["image/jpeg", "image/png", "image/webp"]).default("image/jpeg"),
  locale: z.enum(["fa", "en"]).default("fa"),
});

app.get("/", (c) =>
  c.json({
    service: "StarrIQ Tactical Gateway",
    version: "1.2.0",
    engine: "StarrIQ Tactical Core",
    endpoints: [
      "/api/v1/health",
      "/api/v1/player/:tag",
      "/api/v1/player/:tag/battlelog",
      "/api/v1/brawlers",
      "/api/v1/events/active",
      "/api/v1/season/current",
      "/api/v1/news",
      "/api/v1/analytics/deep",
      "/api/v1/ai/chat",
      "/api/v1/ai/vision-sync",
    ],
  })
);

app.get("/api/v1/health", (c) =>
  c.json({
    status: "ok",
    version: "1.2.0",
    engine: "StarrIQ Tactical Core",
    timestamp: new Date().toISOString(),
    ready: {
      tacticalCore: Boolean(c.env.GEMINI_API_KEY?.trim()),
      gameApi: Boolean(c.env.BRAWL_STARS_API_TOKEN?.trim()),
      liveFeeds: true,
    },
  })
);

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

app.get("/api/v1/player/:tag/battlelog", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const tag = sanitizePlayerTag(c.req.param("tag"));
  if (!tag) {
    return c.json({ error: "Invalid Brawl Stars player tag." }, 400);
  }
  try {
    const items = await fetchPlayerBattleLog(tag, c.env, c.executionCtx);
    return c.json({ tag: `#${tag}`, count: items.length, items });
  } catch (error) {
    const code = error instanceof Error ? error.message : "BATTLELOG_ERROR";
    if (code === "MISSING_BRAWL_STARS_API_TOKEN") {
      return c.json({ error: "Game API credentials are not configured." }, 503);
    }
    return c.json({ error: "Failed to fetch battle log.", code }, 502);
  }
});

const DeepAnalyticsBodySchema = z.object({
  player: z.object({
    tag: z.string(),
    name: z.string(),
    trophies: z.number().int().min(0),
    highestTrophies: z.number().int().min(0).default(0),
    threeVsThreeVictories: z.number().int().min(0).default(0),
    soloVictories: z.number().int().min(0).default(0),
    duoVictories: z.number().int().min(0).default(0),
    rankedElo: z.number().int().min(0).default(0),
    totalBrawlersInGame: z.number().int().min(1).default(110),
    brawlers: z.array(
      z.object({
        id: z.number(),
        name: z.string(),
        power: z.number(),
        rank: z.number().optional(),
        trophies: z.number(),
        highestTrophies: z.number().optional(),
        hasHypercharge: z.boolean().optional(),
        className: z.string().optional(),
        metaWinRate: z.number().optional(),
      })
    ),
  }),
  battleLog: z
    .array(
      z.object({
        battleTime: z.string().default(""),
        mode: z.string(),
        mapName: z.string().default("Unknown"),
        battleType: z.string().default("ranked"),
        result: z.enum(["victory", "defeat", "draw"]),
        rank: z.number().nullable().optional(),
        trophyChange: z.number().default(0),
        durationSeconds: z.number().default(120),
        starPlayerTag: z.string().nullable().optional(),
        userBrawlerId: z.number().default(0),
        userBrawlerName: z.string().default(""),
        enemyBrawlers: z
          .array(
            z.object({
              tag: z.string().default(""),
              name: z.string().default(""),
              brawlerId: z.number(),
              brawlerName: z.string().default(""),
              brawlerPower: z.number().default(11),
              brawlerTrophies: z.number().default(0),
            })
          )
          .default([]),
        teammateBrawlers: z
          .array(
            z.object({
              tag: z.string().default(""),
              name: z.string().default(""),
              brawlerId: z.number(),
              brawlerName: z.string().default(""),
              brawlerPower: z.number().default(11),
              brawlerTrophies: z.number().default(0),
            })
          )
          .default([]),
      })
    )
    .default([]),
  resources: z
    .object({
      gems: z.number().int().min(0).default(0),
      coins: z.number().int().min(0).default(0),
      powerPoints: z.number().int().min(0).default(0),
      bling: z.number().int().min(0).default(0),
    })
    .default({ gems: 0, coins: 0, powerPoints: 0, bling: 0 }),
  targetTrophies: z.number().int().min(100).optional(),
});

app.post("/api/v1/analytics/deep", async (c) => {
  const rawBody = await c.req.json().catch(() => null);
  const parsed = DeepAnalyticsBodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: "Invalid analytics payload.", issues: parsed.error.issues }, 400);
  }
  const intelligence = await runDeepAnalyticsWithFallback(parsed.data, c.env, c.executionCtx);
  return c.json(intelligence);
});

app.get("/api/v1/player/:tag", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded. Please try again in a minute." }, 429);
  }
  const tag = sanitizePlayerTag(c.req.param("tag"));
  if (!tag) {
    return c.json({ error: "Invalid Brawl Stars player tag." }, 400);
  }
  try {
    const profile = await fetchEnrichedPlayer(tag, c.env, c.executionCtx);
    return c.json(profile);
  } catch (error) {
    const code = error instanceof Error ? error.message : "UNKNOWN_ERROR";
    if (code === "PLAYER_NOT_FOUND") {
      return c.json({ error: "Player tag not found." }, 404);
    }
    if (code === "MISSING_BRAWL_STARS_API_TOKEN") {
      return c.json({ error: "Game API credentials are not configured." }, 503);
    }
    return c.json({ error: "Failed to fetch live player profile.", code }, 502);
  }
});

app.get("/api/v1/brawlers", async (c) => {
  try {
    const list = await fetchBrawlersCatalog(c.env, c.executionCtx);
    return c.json({ count: list.length, list });
  } catch (error) {
    console.error(JSON.stringify({ message: "brawlers_fetch_failed", error: String(error) }));
    return c.json({ error: "Failed to fetch brawlers catalog." }, 502);
  }
});

app.get("/api/v1/events/active", async (c) => {
  try {
    const events = await fetchActiveEvents(c.env, c.executionCtx);
    return c.json({ count: events.length, events });
  } catch (error) {
    console.error(JSON.stringify({ message: "events_fetch_failed", error: String(error) }));
    return c.json({ error: "Failed to fetch active events." }, 502);
  }
});

app.get("/api/v1/season/current", async (c) => {
  const season = await getCurrentSeason(c.env);
  return c.json(season);
});

app.post("/api/v1/ai/chat", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded. Please wait before sending another prompt." }, 429);
  }
  const rawBody = await c.req.json().catch(() => null);
  const parsed = AiChatBodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: "Invalid chat payload.", issues: parsed.error.issues }, 400);
  }
  try {
    const response = await runGeminiCoachChat(
      parsed.data as AiChatRequest,
      c.env,
      c.executionCtx
    );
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

app.post("/api/v1/ai/vision-sync", async (c) => {
  const limit = Number(c.env.RATE_LIMIT_PER_MIN || "45");
  if (!(await checkRateLimit(c.req.raw, limit, c.executionCtx))) {
    return c.json({ error: "Rate limit exceeded." }, 429);
  }
  const rawBody = await c.req.json().catch(() => null);
  const parsed = VisionSyncBodySchema.safeParse(rawBody);
  if (!parsed.success) {
    return c.json({ error: "Invalid vision-sync payload.", issues: parsed.error.issues }, 400);
  }
  try {
    const result = await runVisionSync(parsed.data as VisionSyncRequest, c.env);
    return c.json(result);
  } catch (error) {
    const code = error instanceof Error ? error.message : "VISION_ERROR";
    if (code === "MISSING_AI_KEY") {
      return c.json({ error: "StarrIQ Tactical Core credentials are not configured." }, 503);
    }
    console.error(JSON.stringify({ message: "vision_sync_failed", error: code }));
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
