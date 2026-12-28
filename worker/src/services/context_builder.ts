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
  const payload = {
    player: {
      tag: ctx.tag,
      name: ctx.name,
      trophies: ctx.trophies,
      highest: ctx.highestTrophies,
      wins3v3: ctx.threeVsThreeVictories,
      winsSolo: ctx.soloVictories,
      winsDuo: ctx.duoVictories,
      ranked: `${ctx.rankedCurrent} (${ctx.rankedElo} ELO) | Peak: ${ctx.rankedHighest}`,
      fame: ctx.fameTier,
      prestige: ctx.prestigeCount,
      roster: `${ctx.ownedBrawlers}/${ctx.totalBrawlers}`,
      power11: ctx.power11Count,
      hypercharges: ctx.hyperchargeCount,
    },
    vault: {
      gems: ctx.resources.gems,
      coins: ctx.resources.coins,
      powerPoints: ctx.resources.powerPoints,
      bling: ctx.resources.bling,
    },
    powerIndex: ctx.powerIndex ?? null,
    topUpgrades: (ctx.topUpgradeCandidates ?? []).slice(0, 5),
    easyPush: (ctx.easyPushBrawlers ?? []).slice(0, 5),
    seasonRemaining: computeRemainingLabel(ctx.seasonEndsAtUtc),
    focusedBrawler: ctx.focusedBrawler ?? null,
    rosterSample: (ctx.brawlerRosterCompact ?? []).slice(0, 40),
  };

  return JSON.stringify(payload);
}
