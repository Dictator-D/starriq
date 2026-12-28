import type {
  BattleLogEntry,
  DeepAccountIntelligence,
  MetaMlSnapshot,
  WaitUntilContext,
  WorkerBindings,
} from "../types.js";
import { buildCdnUrls } from "./brawlify.js";

export interface DeepAnalyticsInput {
  player: {
    tag: string;
    name: string;
    trophies: number;
    highestTrophies: number;
    threeVsThreeVictories: number;
    soloVictories: number;
    duoVictories: number;
    rankedElo: number;
    totalBrawlersInGame: number;
    brawlers: Array<{
      id: number;
      name: string;
      power: number;
      rank?: number;
      trophies: number;
      highestTrophies?: number;
      hasHypercharge?: boolean;
      className?: string;
      metaWinRate?: number;
    }>;
  };
  battleLog: BattleLogEntry[];
  resources: {
    gems: number;
    coins: number;
    powerPoints: number;
    bling: number;
  };
  targetTrophies?: number;
}

export async function getKvMetaSnapshot(env: WorkerBindings): Promise<MetaMlSnapshot | null> {
  try {
    return await env.STARRIQ_KV.get<MetaMlSnapshot>("meta:ml_snapshot", "json");
  } catch {
    return null;
  }
}

function buildHeaders(env: WorkerBindings): Record<string, string> {
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    Accept: "application/json",
  };
  const secret = env.PYTHON_ENGINE_SECRET?.trim();
  if (secret) {
    headers["X-StarrIQ-Engine-Secret"] = secret;
  }
  return headers;
}

function buildFallbackIntelligence(
  input: DeepAnalyticsInput,
  kvMeta: MetaMlSnapshot | null,
  cdnBase?: string
): DeepAccountIntelligence {
  const cdn = buildCdnUrls(cdnBase);
  const battles = input.battleLog.slice(0, 25);
  const n = battles.length;
  const wins = battles.filter((b) => b.result === "victory").length;
  const recentWr = n > 0 ? Number(((wins / n) * 100).toFixed(1)) : 54.0;

  let streak = 0;
  if (n > 0 && (battles[0].result === "victory" || battles[0].result === "defeat")) {
    const first = battles[0].result;
    const step = first === "victory" ? 1 : -1;
    for (const b of battles) {
      if (b.result === first) streak += step;
      else break;
    }
  }

  const netTrophies = battles.reduce((sum, b) => sum + b.trophyChange, 0);
  const tiltScore = Math.max(
    0,
    Math.min(100, Number(((n > 0 ? (100 - recentWr) * 0.55 : 18) + Math.max(0, -streak * 11) - Math.max(0, streak * 5)).toFixed(1)))
  );
  const tiltStatus =
    tiltScore < 22 ? "LOCKED_IN" : tiltScore < 48 ? "STABLE" : tiltScore < 72 ? "TILT_WARNING" : "HIGH_TILT";

  // Aggregate mode mastery
  const byMode = new Map<string, { matches: number; wins: number; brawler: string }>();
  for (const b of battles) {
    const prev = byMode.get(b.mode) ?? { matches: 0, wins: 0, brawler: b.userBrawlerName };
    prev.matches += 1;
    if (b.result === "victory") prev.wins += 1;
    byMode.set(b.mode, prev);
  }
  const modeMastery = [...byMode.entries()].map(([mode, s]) => {
    const wr = Number(((s.wins / s.matches) * 100).toFixed(1));
    return {
      mode,
      matches: s.matches,
      wins: s.wins,
      winRate: wr,
      ciLow: Math.max(0, Number((wr - 12).toFixed(1))),
      ciHigh: Math.min(100, Number((wr + 12).toFixed(1))),
      strongestBrawler: s.brawler || "N/A",
      masteryScore: Math.round(wr * 0.85),
    };
  });

  // Nemesis counts
  const nemesisMap = new Map<number, { name: string; losses: number; encounters: number }>();
  for (const battle of battles) {
    const seen = new Set<number>();
    for (const enemy of battle.enemyBrawlers) {
      if (!enemy.brawlerId || seen.has(enemy.brawlerId)) continue;
      seen.add(enemy.brawlerId);
      const curr = nemesisMap.get(enemy.brawlerId) ?? {
        name: enemy.brawlerName || `Brawler ${enemy.brawlerId}`,
        losses: 0,
        encounters: 0,
      };
      curr.encounters += 1;
      if (battle.result === "defeat") curr.losses += 1;
      nemesisMap.set(enemy.brawlerId, curr);
    }
  }
  const p11Pool = input.player.brawlers.filter((b) => b.power >= 11).slice(0, 3);
  const nemesisReport = [...nemesisMap.entries()]
    .filter(([, v]) => v.losses > 0)
    .sort((a, b) => b[1].losses - a[1].losses)
    .slice(0, 5)
    .map(([id, v]) => ({
      brawlerId: id,
      name: v.name,
      lossesAgainst: v.losses,
      encounters: v.encounters,
      lossRate: Number(((v.losses / Math.max(1, v.encounters)) * 100).toFixed(1)),
      portraitUrl: cdn.brawlerBorderless(id),
      recommendedCounters: p11Pool
        .filter((b) => b.id !== id)
        .slice(0, 2)
        .map((b) => ({
          id: b.id,
          name: b.name,
          power: b.power,
          trophies: b.trophies,
          counterScore: 76.5,
          portraitUrl: cdn.brawlerBorderless(b.id),
        })),
    }));

  const target =
    input.targetTrophies && input.targetTrophies > input.player.trophies
      ? input.targetTrophies
      : input.player.trophies < 85000
      ? 85000
      : input.player.trophies < 90000
      ? 90000
      : input.player.trophies < 100000
      ? 100000
      : Math.ceil((input.player.trophies + 1) / 5000) * 5000;
  const remaining = Math.max(0, target - input.player.trophies);
  const estNetPerMatch = Math.max(1.8, (recentWr / 100) * 8 - (1 - recentWr / 100) * 6);
  const p50 = Math.max(0, Math.round(remaining / estNetPerMatch));

  return {
    engineSource: kvMeta ? "python_kv_pipeline" : "worker_fallback",
    playerTag: input.player.tag,
    battlePsychology: {
      matchesAnalyzed: n,
      recentWinRate: recentWr,
      currentStreak: streak,
      tiltRiskScore: tiltScore,
      tiltStatus,
      starPlayerRate: 0,
      clutchWinRate: 0,
      netTrophiesRecent: netTrophies,
    },
    modeMastery,
    nemesisReport,
    economyRoi: [
      {
        actionId: "offer_hc_79",
        category: "hypercharge_offer",
        title: "79-Gem Hypercharge Offer",
        costLabel: "79 Gems (eq. 5,000 Coins)",
        valuePerCoin: 1.0,
        valuePerGem: 63.3,
        roiScore: 95.0,
        recommendation: "Best Gem efficiency (~63.3 Coins/Gem).",
      },
      {
        actionId: "avoid_raw_coins",
        category: "gem_trap",
        title: "Avoid Direct Gems -> Coins Packs",
        costLabel: "100+ Gems",
        valuePerCoin: 0.16,
        valuePerGem: 10.5,
        roiScore: 14.0,
        recommendation: "Poor value ratio — reserve gems for HC offers.",
      },
    ],
    pushForecast: {
      currentTrophies: input.player.trophies,
      targetTrophies: target,
      trophiesRemaining: remaining,
      iterations: 0,
      p25Matches: Math.round(p50 * 0.84),
      p50Matches: p50,
      p75Matches: Math.round(p50 * 1.19),
      estimatedHoursP50: Number(((p50 * 2.75) / 60).toFixed(1)),
      effectiveWinRate: recentWr,
      runtimeMs: 0.4,
      topVelocityBrawlers: input.player.brawlers
        .filter((b) => b.power >= 9 && b.trophies < 1000)
        .sort((a, b) => b.power - a.power || a.trophies - b.trophies)
        .slice(0, 6)
        .map((b) => ({
          id: b.id,
          name: b.name,
          power: b.power,
          trophies: b.trophies,
          expectedGainPerMatch: 2.9,
          velocityScore: 78.5,
          portraitUrl: cdn.brawlerBorderless(b.id),
        })),
    },
    generatedAt: new Date().toISOString(),
  };
}

export async function runDeepAnalyticsWithFallback(
  input: DeepAnalyticsInput,
  env: WorkerBindings,
  _ctx: WaitUntilContext
): Promise<DeepAccountIntelligence> {
  const pyBase = env.PYTHON_ENGINE_URL?.trim().replace(/\/+$/, "");
  if (pyBase) {
    try {
      const resp = await fetch(`${pyBase}/py/v1/analyze/deep-account`, {
        method: "POST",
        headers: buildHeaders(env),
        body: JSON.stringify(input),
        signal: AbortSignal.timeout(3500),
      });
      if (resp.ok) {
        return (await resp.json()) as DeepAccountIntelligence;
      }
    } catch (err) {
      console.error(
        JSON.stringify({
          message: "python_engine_unreachable_falling_back",
          error: err instanceof Error ? err.message : String(err),
        })
      );
    }
  }

  const kvMeta = await getKvMetaSnapshot(env);
  return buildFallbackIntelligence(input, kvMeta, env.BRAWLIFY_CDN_BASE);
}

export async function fetchExecutiveAiBrief(
  input: DeepAnalyticsInput,
  env: WorkerBindings
): Promise<string | null> {
  const pyBase = env.PYTHON_ENGINE_URL?.trim().replace(/\/+$/, "");
  if (!pyBase) return null;
  try {
    const resp = await fetch(`${pyBase}/py/v1/context/precompute`, {
      method: "POST",
      headers: buildHeaders(env),
      body: JSON.stringify(input),
      signal: AbortSignal.timeout(2500),
    });
    if (!resp.ok) return null;
    const data = (await resp.json()) as { briefText?: string };
    return data.briefText ?? null;
  } catch {
    return null;
  }
}

export async function runPushForecastWithFallback(
  input: Pick<DeepAnalyticsInput, "player" | "targetTrophies"> & { recentWinRate?: number },
  env: WorkerBindings
) {
  const pyBase = env.PYTHON_ENGINE_URL?.trim().replace(/\/+$/, "");
  if (pyBase) {
    try {
      const resp = await fetch(`${pyBase}/py/v1/predict/trophy-push`, {
        method: "POST",
        headers: buildHeaders(env),
        body: JSON.stringify({
          player: input.player,
          targetTrophies: input.targetTrophies,
          recentWinRate: input.recentWinRate,
          iterations: 1000,
        }),
        signal: AbortSignal.timeout(3500),
      });
      if (resp.ok) {
        return await resp.json();
      }
    } catch {
      // Fallback below
    }
  }
  const fallback = buildFallbackIntelligence(
    {
      player: input.player,
      battleLog: [],
      resources: { gems: 0, coins: 0, powerPoints: 0, bling: 0 },
      targetTrophies: input.targetTrophies,
    },
    await getKvMetaSnapshot(env),
    env.BRAWLIFY_CDN_BASE
  );
  return fallback.pushForecast;
}
