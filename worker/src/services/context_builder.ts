import type {
  AccountContextSnapshot,
  ActiveEventItem,
  BattleLogEntry,
  EnrichedPlayerProfile,
  NewsArticleItem,
} from "../types.js";

function computeRemainingLabel(endsAtUtc?: string): string {
  if (!endsAtUtc) return "unknown";
  const diffMs = Date.parse(endsAtUtc) - Date.now();
  if (!Number.isFinite(diffMs) || diffMs <= 0) return "ended";
  const totalHours = Math.floor(diffMs / 3600000);
  const days = Math.floor(totalHours / 24);
  const hours = totalHours % 24;
  return `${days}d ${hours}h`;
}

export interface ProximityCandidate {
  id: number;
  name: string;
  power: number;
  trophies: number;
  highest: number;
  hc: boolean;
  gapTo1000: number;
  streak: number;
  recentWr: number | null;
  activeMapMatch: string | null;
  score: number;
}

export function computeNearestToPrestige1(
  roster: Array<{
    id: number;
    name: string;
    power: number;
    trophies: number;
    highest?: number;
    hc: boolean;
    streak?: number;
    prestigeLevel?: number;
  }>,
  activeEvents: ActiveEventItem[],
  battleLog: BattleLogEntry[]
): { nearest: ProximityCandidate[]; alreadyPrestige1Count: number } {
  const mapHitsByBrawler = new Map<number, string>();
  for (const ev of activeEvents) {
    for (const meta of ev.topMetaBrawlers) {
      if (!mapHitsByBrawler.has(meta.id)) {
        mapHitsByBrawler.set(meta.id, `${ev.mapName} (${ev.modeName})`);
      }
    }
  }

  const logStats = new Map<number, { wins: number; total: number }>();
  for (const b of battleLog) {
    if (!b.userBrawlerId) continue;
    const curr = logStats.get(b.userBrawlerId) ?? { wins: 0, total: 0 };
    curr.total += 1;
    if (b.result === "victory") curr.wins += 1;
    logStats.set(b.userBrawlerId, curr);
  }

  const alreadyPrestige1Count = roster.filter(
    (b) => (b.prestigeLevel ?? 0) >= 1 || b.trophies >= 1000
  ).length;

  const candidates: ProximityCandidate[] = roster
    .filter((b) => b.trophies < 1000)
    .map((b) => {
      const gap = Math.max(0, 1000 - b.trophies);
      const stat = logStats.get(b.id);
      const recentWr = stat && stat.total >= 2 ? Math.round((stat.wins / stat.total) * 100) : null;
      const mapMatch = mapHitsByBrawler.get(b.id) ?? null;
      const streak = b.streak ?? 0;

      // Primary driver is goal proximity (trophies remaining to 1,000),
      // adjusted by readiness (Power 11 / Hypercharge), personal streak/WR, and active map fit.
      const proximityScore = Math.max(0, 1000 - gap);
      const powerBonus = b.power >= 11 ? 110 : b.power === 10 ? 45 : b.power === 9 ? 15 : -80;
      const hcBonus = b.hc ? 55 : 0;
      const mapBonus = mapMatch ? 45 : 0;
      const streakBonus = Math.min(35, streak * 6);
      const wrBonus = recentWr !== null ? Math.round((recentWr - 50) * 1.2) : 0;

      return {
        id: b.id,
        name: b.name,
        power: b.power,
        trophies: b.trophies,
        highest: b.highest ?? b.trophies,
        hc: b.hc,
        gapTo1000: gap,
        streak,
        recentWr,
        activeMapMatch: mapMatch,
        score: proximityScore + powerBonus + hcBonus + mapBonus + streakBonus + wrBonus,
      };
    });

  // Sort strictly so brawlers closest to 1,000 with real readiness lead the list
  candidates.sort((a, b) => a.gapTo1000 - b.gapTo1000 || b.score - a.score);
  return {
    nearest: candidates.slice(0, 12),
    alreadyPrestige1Count,
  };
}

export function buildCompressedAccountContext(
  ctx: AccountContextSnapshot,
  liveProfile: EnrichedPlayerProfile | null,
  activeEvents: ActiveEventItem[],
  battleLog: BattleLogEntry[],
  newsItems: NewsArticleItem[]
): {
  contextJson: string;
  nearestToPrestige1: ProximityCandidate[];
  alreadyPrestige1Count: number;
  ownedCount: number;
  totalInGame: number;
  power11Count: number;
  hyperchargeCount: number;
} {
  const fullRoster = liveProfile
    ? liveProfile.brawlers.map((b) => ({
        id: b.id,
        name: b.name,
        power: b.power,
        trophies: b.trophies,
        highest: b.highestTrophies,
        hc: b.hasHypercharge,
        streak: b.currentWinStreak ?? 0,
        prestigeLevel: b.prestigeLevel ?? 0,
      }))
    : (ctx.brawlerRosterCompact ?? []).map((b) => ({
        id: b.id,
        name: b.name,
        power: b.power,
        trophies: b.trophies,
        highest: b.highest ?? b.trophies,
        hc: b.hc,
        streak: b.streak ?? 0,
        prestigeLevel: 0,
      }));

  const ownedCount = liveProfile?.ownedBrawlersCount ?? ctx.ownedBrawlers;
  const totalInGame = Math.max(liveProfile?.totalBrawlersInGame ?? ctx.totalBrawlers, ownedCount);
  const power11Count = liveProfile?.power11Count ?? ctx.power11Count;
  const hyperchargeCount = liveProfile?.hyperchargeCount ?? ctx.hyperchargeCount;

  const { nearest, alreadyPrestige1Count } = computeNearestToPrestige1(
    fullRoster,
    activeEvents,
    battleLog
  );

  // Compact representation of ALL owned brawlers (never truncate at 50!)
  const rosterLines = fullRoster
    .slice()
    .sort((a, b) => b.trophies - a.trophies)
    .map(
      (b) =>
        `${b.name}|P${b.power}|${b.trophies}T${b.hc ? "|HC" : ""}${b.streak > 1 ? `|S${b.streak}` : ""}`
    );

  const playerSummary: Record<string, unknown> = {
    tag: ctx.tag,
    name: liveProfile?.name ?? ctx.name,
    trophies: liveProfile?.trophies ?? ctx.trophies,
    highestTrophies: liveProfile?.highestTrophies ?? ctx.highestTrophies,
    wins3v3: liveProfile?.threeVsThreeVictories ?? ctx.threeVsThreeVictories,
    winsSolo: liveProfile?.soloVictories ?? ctx.soloVictories,
    winsDuo: liveProfile?.duoVictories ?? ctx.duoVictories,
    ownedBrawlers: ownedCount,
    totalBrawlers: totalInGame,
    power11Count,
    notPower11Count: Math.max(0, ownedCount - power11Count),
    hyperchargeCount,
    alreadyAtOrAbove1000Count: alreadyPrestige1Count,
  };

  if (liveProfile?.club?.name ?? ctx.clubName) {
    playerSummary.club = liveProfile?.club?.name ?? ctx.clubName;
  }
  if (liveProfile?.ranked?.currentTier ?? ctx.rankedCurrent) {
    const tier = liveProfile?.ranked?.currentTier ?? ctx.rankedCurrent;
    const elo = liveProfile?.ranked?.currentElo ?? ctx.rankedElo;
    playerSummary.ranked = elo != null ? `${tier} (${elo} ELO)` : tier;
  }
  if (liveProfile?.ranked?.highestTier ?? ctx.rankedHighest) {
    playerSummary.rankedPeak = liveProfile?.ranked?.highestTier ?? ctx.rankedHighest;
  }
  if (liveProfile?.fame?.tier ?? ctx.fameTier) {
    playerSummary.fame = liveProfile?.fame?.tier ?? ctx.fameTier;
    if ((liveProfile?.fame?.points ?? ctx.famePoints) != null) {
      playerSummary.famePoints = liveProfile?.fame?.points ?? ctx.famePoints;
    }
  }
  if ((liveProfile?.prestige?.count ?? ctx.prestigeCount) != null) {
    playerSummary.totalPrestigeLevel = liveProfile?.prestige?.count ?? ctx.prestigeCount;
  }
  if (ctx.trophyRoadNext) {
    playerSummary.trophyRoadNext = ctx.trophyRoadNext;
  }

  // Only include resources if user genuinely recorded them on-device
  const hasRecordedResources =
    ctx.resources &&
    (ctx.resources.coins > 0 ||
      ctx.resources.gems > 0 ||
      ctx.resources.powerPoints > 0 ||
      ctx.resources.bling > 0 ||
      Boolean(ctx.resources.updatedAt));

  const payload: Record<string, unknown> = {
    player: playerSummary,
    ...(hasRecordedResources ? { savedResources: ctx.resources } : { savedResources: null }),
    ...(ctx.personalMemory ? { userMemory: ctx.personalMemory } : {}),
    nearestToPrestige1: nearest.slice(0, 8).map((c) => ({
      id: c.id,
      name: c.name,
      power: c.power,
      trophies: c.trophies,
      gapTo1000: c.gapTo1000,
      hc: c.hc,
      streak: c.streak,
      recentWr: c.recentWr,
      activeMap: c.activeMapMatch,
    })),
    topUpgradeCandidates: (ctx.topUpgradeCandidates ?? []).slice(0, 6),
    easyPush: (ctx.easyPushBrawlers ?? []).slice(0, 6),
    seasonRemaining: computeRemainingLabel(ctx.seasonEndsAtUtc),
    focusedBrawler: ctx.focusedBrawler ?? null,
    recentBattles: ctx.battleLogSummary ?? null,
    activeMaps: activeEvents.slice(0, 6).map((e) => ({
      map: e.mapName,
      mode: e.modeName,
      top: e.topMetaBrawlers.slice(0, 3).map((b) => b.name),
    })),
    latestNews: newsItems.slice(0, 4).map((n) => ({
      category: n.category,
      title: n.title,
    })),
    fullOwnedRoster: rosterLines,
  };

  return {
    contextJson: JSON.stringify(payload),
    nearestToPrestige1: nearest,
    alreadyPrestige1Count,
    ownedCount,
    totalInGame,
    power11Count,
    hyperchargeCount,
  };
}
