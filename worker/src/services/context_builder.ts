import type { AccountContextSnapshot } from "../types.js";

function computeRemainingLabel(endsAtUtc?: string): string {
  if (!endsAtUtc) return "unknown";
  const diffMs = Date.parse(endsAtUtc) - Date.now();
  if (!Number.isFinite(diffMs) || diffMs <= 0) return "ended";
  const totalHours = Math.floor(diffMs / 3600000);
  const days = Math.floor(totalHours / 24);
  const hours = totalHours % 24;
  return `${days}d ${hours}h`;
}

export function buildCompressedAccountContext(ctx: AccountContextSnapshot): string {
  const player: Record<string, unknown> = {
    tag: ctx.tag,
    name: ctx.name,
    trophies: ctx.trophies,
    highest: ctx.highestTrophies,
    wins3v3: ctx.threeVsThreeVictories,
    winsSolo: ctx.soloVictories,
    winsDuo: ctx.duoVictories,
    roster: `${ctx.ownedBrawlers}/${ctx.totalBrawlers}`,
    power11: ctx.power11Count,
    hypercharges: ctx.hyperchargeCount,
  };

  if (ctx.clubName) player.club = ctx.clubName;
  if (ctx.rankedCurrent) {
    player.ranked = ctx.rankedElo != null
      ? `${ctx.rankedCurrent} (${ctx.rankedElo} ELO)`
      : ctx.rankedCurrent;
  }
  if (ctx.rankedHighest) player.rankedPeak = ctx.rankedHighest;
  if (ctx.fameTier) player.fame = ctx.fameTier;
  if (typeof ctx.prestigeCount === "number") player.prestige = ctx.prestigeCount;

  const payload: Record<string, unknown> = {
    player,
    topUpgrades: (ctx.topUpgradeCandidates ?? []).slice(0, 6),
    easyPush: (ctx.easyPushBrawlers ?? []).slice(0, 6),
    seasonRemaining: computeRemainingLabel(ctx.seasonEndsAtUtc),
    focusedBrawler: ctx.focusedBrawler ?? null,
    rosterSample: (ctx.brawlerRosterCompact ?? []).slice(0, 50),
  };

  if (ctx.battleLogSummary) {
    payload.recentBattles = ctx.battleLogSummary;
  }

  return JSON.stringify(payload);
}
