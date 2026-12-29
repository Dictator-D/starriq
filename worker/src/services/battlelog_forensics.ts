import type { BattleLogEntry } from "../types.js";

export interface TimeWindowStat {
  bucket: "morning" | "midday" | "afternoon" | "evening" | "late_night";
  labelFa: string;
  labelEn: string;
  matches: number;
  wins: number;
  winRate: number;
}

export interface TeammateChemistryItem {
  tag: string;
  name: string;
  matches: number;
  wins: number;
  winRate: number;
}

export interface EnemyCounterPattern {
  brawlerId: number;
  name: string;
  lossesAgainst: number;
  encounters: number;
  lossRate: number;
}

export interface BattleLogForensics {
  matchesAnalyzed: number;
  wins: number;
  losses: number;
  draws: number;
  winRate: number;
  netTrophyDelta: number;
  currentStreak: number;
  maxLossStreak: number;
  starPlayerCount: number;
  starPlayerRate: number;
  topStarPlayerBrawler: string | null;
  avgPowerDiff: number; // teammate/user avg power minus enemy avg power (negative = disadvantaged)
  avgTrophyDiff: number; // enemy avg trophies minus user team avg trophies (positive = harder lobby)
  unfairMatchCount: number;
  peakWindow: TimeWindowStat | null;
  tiltWindow: TimeWindowStat | null;
  timeWindows: TimeWindowStat[];
  bestTeammate: TeammateChemistryItem | null;
  premadeWinRate: number | null;
  soloWinRate: number | null;
  enemyCounters: EnemyCounterPattern[];
  bleedingMode: string | null;
  bleedingBrawler: string | null;
  tiltRisk: "LOCKED_IN" | "STABLE" | "TILT_WARNING" | "HIGH_TILT";
  recentResults: Array<"W" | "L" | "D">;
  last24h: {
    matches: number;
    wins: number;
    losses: number;
    trophyDelta: number;
    starPlayers: number;
    bestMap: string | null;
  };
  summaryLineFa: string;
  summaryLineEn: string;
}

function getBucket(hour: number): {
  bucket: TimeWindowStat["bucket"];
  labelFa: string;
  labelEn: string;
} {
  if (hour >= 5 && hour < 11) return { bucket: "morning", labelFa: "صبح", labelEn: "Morning" };
  if (hour >= 11 && hour < 15) return { bucket: "midday", labelFa: "ظهر", labelEn: "Midday" };
  if (hour >= 15 && hour < 19) return { bucket: "afternoon", labelFa: "عصر", labelEn: "Afternoon" };
  if (hour >= 19 && hour < 24) return { bucket: "evening", labelFa: "شب", labelEn: "Evening" };
  return { bucket: "late_night", labelFa: "نیمه‌شب", labelEn: "Late Night" };
}

export function analyzeBattleLogForensics(
  playerTag: string,
  battles: BattleLogEntry[],
  timezoneOffsetMinutes = 210 // Default Asia/Tehran (+03:30)
): BattleLogForensics {
  const cleanTag = playerTag.replace(/^#/, "").toUpperCase();
  const recent = battles.slice(0, 25);

  let wins = 0;
  let losses = 0;
  let draws = 0;
  let netTrophyDelta = 0;
  let starPlayerCount = 0;
  let maxLossStreak = 0;
  let runningLoss = 0;
  let powerDiffSum = 0;
  let powerDiffSamples = 0;
  let trophyDiffSum = 0;
  let trophyDiffSamples = 0;
  let unfairMatchCount = 0;

  const starByBrawler = new Map<string, number>();
  const windowMap = new Map<TimeWindowStat["bucket"], TimeWindowStat>();
  const mateMap = new Map<string, TeammateChemistryItem>();
  const enemyMap = new Map<number, EnemyCounterPattern>();
  const modeLosses = new Map<string, number>();
  const brawlerLosses = new Map<string, number>();

  const nowMs = Date.now();
  const dayAgoMs = nowMs - 24 * 3600 * 1000;
  let dayMatches = 0;
  let dayWins = 0;
  let dayLosses = 0;
  let dayDelta = 0;
  let dayStars = 0;
  const dayMapWins = new Map<string, number>();

  for (const b of recent) {
    const isWin = b.result === "victory";
    const isLoss = b.result === "defeat";
    if (isWin) {
      wins += 1;
      runningLoss = 0;
    } else if (isLoss) {
      losses += 1;
      runningLoss += 1;
      if (runningLoss > maxLossStreak) maxLossStreak = runningLoss;
      modeLosses.set(b.mode, (modeLosses.get(b.mode) ?? 0) + 1);
      if (b.userBrawlerName) {
        brawlerLosses.set(b.userBrawlerName, (brawlerLosses.get(b.userBrawlerName) ?? 0) + 1);
      }
    } else {
      draws += 1;
      runningLoss = 0;
    }

    netTrophyDelta += b.trophyChange ?? 0;

    const isStar =
      Boolean(b.starPlayerTag) &&
      (b.starPlayerTag ?? "").replace(/^#/, "").toUpperCase() === cleanTag;
    if (isStar) {
      starPlayerCount += 1;
      if (b.userBrawlerName) {
        starByBrawler.set(b.userBrawlerName, (starByBrawler.get(b.userBrawlerName) ?? 0) + 1);
      }
    }

    // Time-of-day audit in user timezone
    const parsedMs = Date.parse(b.battleTime);
    if (Number.isFinite(parsedMs)) {
      const localDate = new Date(parsedMs + timezoneOffsetMinutes * 60000);
      const bucketInfo = getBucket(localDate.getUTCHours());
      const cur = windowMap.get(bucketInfo.bucket) ?? {
        ...bucketInfo,
        matches: 0,
        wins: 0,
        winRate: 0,
      };
      cur.matches += 1;
      if (isWin) cur.wins += 1;
      windowMap.set(bucketInfo.bucket, cur);

      if (parsedMs >= dayAgoMs) {
        dayMatches += 1;
        dayDelta += b.trophyChange ?? 0;
        if (isWin) {
          dayWins += 1;
          dayMapWins.set(b.mapName, (dayMapWins.get(b.mapName) ?? 0) + 1);
        } else if (isLoss) {
          dayLosses += 1;
        }
        if (isStar) dayStars += 1;
      }
    }

    // Opponent vs Teammate differential (3v3 / Duo)
    if (b.enemyBrawlers.length > 0 && b.teammateBrawlers.length > 0) {
      const eAvgP =
        b.enemyBrawlers.reduce((s, e) => s + (e.brawlerPower || 11), 0) / b.enemyBrawlers.length;
      const tAvgP =
        b.teammateBrawlers.reduce((s, t) => s + (t.brawlerPower || 11), 0) / b.teammateBrawlers.length;
      const pDiff = tAvgP - eAvgP;
      powerDiffSum += pDiff;
      powerDiffSamples += 1;

      const eAvgT =
        b.enemyBrawlers.reduce((s, e) => s + (e.brawlerTrophies || 0), 0) / b.enemyBrawlers.length;
      const tAvgT =
        b.teammateBrawlers.reduce((s, t) => s + (t.brawlerTrophies || 0), 0) / b.teammateBrawlers.length;
      trophyDiffSum += eAvgT - tAvgT;
      trophyDiffSamples += 1;

      if (pDiff <= -1.2 || eAvgT - tAvgT >= 180) unfairMatchCount += 1;
    }

    // Teammate Chemistry
    for (const mate of b.teammateBrawlers) {
      const mt = mate.tag.replace(/^#/, "").toUpperCase();
      if (!mt) continue;
      const cur = mateMap.get(mt) ?? {
        tag: `#${mt}`,
        name: mate.name || mt,
        matches: 0,
        wins: 0,
        winRate: 0,
      };
      cur.matches += 1;
      if (isWin) cur.wins += 1;
      mateMap.set(mt, cur);
    }

    // Enemy Counter-Patterns
    const seenEnemy = new Set<number>();
    for (const e of b.enemyBrawlers) {
      if (!e.brawlerId || seenEnemy.has(e.brawlerId)) continue;
      seenEnemy.add(e.brawlerId);
      const cur = enemyMap.get(e.brawlerId) ?? {
        brawlerId: e.brawlerId,
        name: e.brawlerName || `Brawler ${e.brawlerId}`,
        lossesAgainst: 0,
        encounters: 0,
        lossRate: 0,
      };
      cur.encounters += 1;
      if (isLoss) cur.lossesAgainst += 1;
      enemyMap.set(e.brawlerId, cur);
    }
  }

  let currentStreak = 0;
  if (recent.length > 0 && (recent[0].result === "victory" || recent[0].result === "defeat")) {
    const first = recent[0].result;
    const step = first === "victory" ? 1 : -1;
    for (const b of recent) {
      if (b.result === first) currentStreak += step;
      else break;
    }
  }

  const timeWindows = [...windowMap.values()].map((w) => ({
    ...w,
    winRate: Number(((w.wins / Math.max(1, w.matches)) * 100).toFixed(1)),
  }));
  const meaningfulWindows = timeWindows.filter((w) => w.matches >= 2);
  const peakWindow =
    meaningfulWindows.length > 0
      ? meaningfulWindows.slice().sort((a, b) => b.winRate - a.winRate || b.matches - a.matches)[0]
      : null;
  const tiltWindow =
    meaningfulWindows.length >= 2
      ? meaningfulWindows.slice().sort((a, b) => a.winRate - b.winRate || b.matches - a.matches)[0]
      : null;

  const premadeTags = new Set(
    [...mateMap.values()].filter((m) => m.matches >= 2).map((m) => m.tag.replace(/^#/, ""))
  );
  const matesRanked = [...mateMap.values()]
    .filter((m) => m.matches >= 2)
    .map((m) => ({
      ...m,
      winRate: Number(((m.wins / m.matches) * 100).toFixed(1)),
    }))
    .sort((a, b) => b.winRate - a.winRate || b.matches - a.matches);

  let premadeW = 0;
  let premadeN = 0;
  let soloW = 0;
  let soloN = 0;
  for (const b of recent) {
    if (b.teammateBrawlers.length === 0) continue;
    const isPremade = b.teammateBrawlers.some((t) =>
      premadeTags.has(t.tag.replace(/^#/, "").toUpperCase())
    );
    if (isPremade) {
      premadeN += 1;
      if (b.result === "victory") premadeW += 1;
    } else {
      soloN += 1;
      if (b.result === "victory") soloW += 1;
    }
  }

  const enemyCounters = [...enemyMap.values()]
    .filter((e) => e.lossesAgainst > 0)
    .map((e) => ({
      ...e,
      lossRate: Number(((e.lossesAgainst / Math.max(1, e.encounters)) * 100).toFixed(1)),
    }))
    .sort((a, b) => b.lossesAgainst - a.lossesAgainst || b.lossRate - a.lossRate)
    .slice(0, 5);

  const decided = Math.max(1, wins + losses);
  const winRate = Number(((wins / decided) * 100).toFixed(1));
  const starPlayerRate = Number(((starPlayerCount / Math.max(1, recent.length)) * 100).toFixed(1));
  const topStarPlayerBrawler =
    [...starByBrawler.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;
  const bleedingMode =
    [...modeLosses.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;
  const bleedingBrawler =
    [...brawlerLosses.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;

  const tiltScore = Math.max(
    0,
    Math.min(100, (100 - winRate) * 0.55 + Math.max(0, -currentStreak * 13) - Math.max(0, currentStreak * 4))
  );
  const tiltRisk: BattleLogForensics["tiltRisk"] =
    currentStreak <= -4 || tiltScore >= 72
      ? "HIGH_TILT"
      : currentStreak <= -3 || tiltScore >= 48
      ? "TILT_WARNING"
      : tiltScore < 26
      ? "LOCKED_IN"
      : "STABLE";

  const bestDayMap = [...dayMapWins.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;

  const summaryLineFa =
    recent.length === 0
      ? "بتل‌لاگی پیدا نشد."
      : `${recent.length} بازی اخیر: وین‌ریت ${winRate}%، تغییر کاپ ${netTrophyDelta >= 0 ? "+" : ""}${netTrophyDelta}، استار پلیر ${starPlayerCount} بار${enemyCounters[0] ? `، بدترین کابوس: ${enemyCounters[0].name} (${enemyCounters[0].lossesAgainst} باخت)` : ""}`;

  const summaryLineEn =
    recent.length === 0
      ? "No recent battles found."
      : `${recent.length} matches: ${winRate}% WR, ${netTrophyDelta >= 0 ? "+" : ""}${netTrophyDelta}T, ${starPlayerCount} Star Player${enemyCounters[0] ? `, top threat: ${enemyCounters[0].name} (${enemyCounters[0].lossesAgainst}L)` : ""}`;

  return {
    matchesAnalyzed: recent.length,
    wins,
    losses,
    draws,
    winRate,
    netTrophyDelta,
    currentStreak,
    maxLossStreak,
    starPlayerCount,
    starPlayerRate,
    topStarPlayerBrawler,
    avgPowerDiff: powerDiffSamples > 0 ? Number((powerDiffSum / powerDiffSamples).toFixed(2)) : 0,
    avgTrophyDiff: trophyDiffSamples > 0 ? Math.round(trophyDiffSum / trophyDiffSamples) : 0,
    unfairMatchCount,
    peakWindow,
    tiltWindow,
    timeWindows,
    bestTeammate: matesRanked[0] ?? null,
    premadeWinRate: premadeN >= 2 ? Number(((premadeW / premadeN) * 100).toFixed(1)) : null,
    soloWinRate: soloN >= 2 ? Number(((soloW / soloN) * 100).toFixed(1)) : null,
    enemyCounters,
    bleedingMode,
    bleedingBrawler,
    tiltRisk,
    recentResults: recent.slice(0, 12).map((b) => (b.result === "victory" ? "W" : b.result === "draw" ? "D" : "L")),
    last24h: {
      matches: dayMatches,
      wins: dayWins,
      losses: dayLosses,
      trophyDelta: dayDelta,
      starPlayers: dayStars,
      bestMap: bestDayMap,
    },
    summaryLineFa,
    summaryLineEn,
  };
}
