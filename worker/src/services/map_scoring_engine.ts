import type { ActiveEventItem, BattleLogEntry, PlayerBrawlerEnriched } from "../types.js";

export type MapArchetype =
  | "open_sniper"
  | "bushy_control"
  | "walled_thrower"
  | "close_aggro"
  | "lane_midrange"
  | "heist_dps";

export interface SmartMapPick {
  brawlerId: number;
  name: string;
  portraitUrl: string;
  compositeScore: number;
  power: number;
  hasHypercharge: boolean;
  trophies: number;
  owned: boolean;
  reasonFa: string;
  reasonEn: string;
}

export interface SmartMapAnalysis {
  mapId: number;
  mapName: string;
  modeName: string;
  archetype: MapArchetype;
  archetypeLabelFa: string;
  archetypeLabelEn: string;
  rosterHash: string;
  picks: SmartMapPick[];
  avoidTipFa: string;
  avoidTipEn: string;
}

const ARCHETYPE_KEYWORDS: Record<MapArchetype, string[]> = {
  open_sniper: ["shooting star", "hideout", "out in the open", "flaring phoenix", "belles rock", "belle's rock", "bridge too far", "backyard bowl", "deep end", "new horizons", "dry season", "open zone"],
  bushy_control: ["snake prairie", "cavern churn", "double swoosh", "island invasion", "hard rock", "gem fort", "feast or famine", "canal grande", "undermine", "center stage"],
  walled_thrower: ["layer cake", "hot potato", "pinhole punt", "dueling beetles", "parallel plays", "goldarm gulch", "triple dribble"],
  close_aggro: ["brawl arena", "super beach", "sneaky fields", "skull creek", "rockwall brawl", "pit stop"],
  heist_dps: ["safe zone", "kaboom canyon", "hot potato", "bridge too far", "pit stop"],
  lane_midrange: ["ring of fire", "rustic arcade", "crystal arcade", "retropolis", "beach ball", "last stop"],
};

const CLASS_FIT: Record<MapArchetype, Record<string, number>> = {
  open_sniper: { Marksman: 100, Controller: 72, Artillery: 66, "Damage Dealer": 62, Support: 58, Assassin: 42, Tank: 24 },
  bushy_control: { Tank: 94, Assassin: 90, Controller: 86, "Damage Dealer": 82, Support: 66, Artillery: 48, Marksman: 44 },
  walled_thrower: { Artillery: 100, Controller: 86, Tank: 74, Assassin: 78, "Damage Dealer": 68, Support: 64, Marksman: 36 },
  close_aggro: { Tank: 96, Assassin: 92, "Damage Dealer": 84, Controller: 72, Support: 68, Artillery: 50, Marksman: 38 },
  heist_dps: { "Damage Dealer": 98, Marksman: 84, Artillery: 82, Tank: 76, Assassin: 78, Controller: 66, Support: 52 },
  lane_midrange: { Controller: 94, "Damage Dealer": 90, Marksman: 82, Support: 78, Artillery: 70, Assassin: 66, Tank: 62 },
};

const SHORT_RANGE_TANKS = new Set(["BULL", "EL PRIMO", "JACKY", "ROSA", "DOUG", "FRANK", "ASH", "EDGAR", "BUZZ", "SHADE"]);
const SNIPER_MARKS = new Set(["PIPER", "MANDY", "BELLE", "ANGELO", "NANI", "BYRON", "BROCK", "BEA", "RT", "R-T", "MAISIE"]);

export function classifyMapArchetype(mapName: string, modeName: string): MapArchetype {
  const m = mapName.toLowerCase();
  const mode = modeName.toLowerCase();
  if (mode.includes("heist")) {
    if (m.includes("bridge too far")) return "open_sniper";
    return "heist_dps";
  }
  for (const [arch, words] of Object.entries(ARCHETYPE_KEYWORDS) as Array<[MapArchetype, string[]]>) {
    if (words.some((w) => m.includes(w))) return arch;
  }
  if (mode.includes("bounty") || mode.includes("knockout")) return "open_sniper";
  if (mode.includes("showdown")) return "bushy_control";
  if (mode.includes("brawl ball")) return "close_aggro";
  if (mode.includes("hot zone")) return "lane_midrange";
  return "lane_midrange";
}

function archetypeLabels(arch: MapArchetype): { fa: string; en: string; avoidFa: string; avoidEn: string } {
  switch (arch) {
    case "open_sniper":
      return {
        fa: "مپ باز / تک‌تیرانداز",
        en: "Open Sniper Lane",
        avoidFa: "تانک‌های کوتاه‌برد مثل Bull یا El Primo اینجا طعمه رایگان میشن!",
        avoidEn: "Avoid short-range tanks like Bull or El Primo on open lanes.",
      };
    case "bushy_control":
      return {
        fa: "پُرچمن و کنترل فضا",
        en: "Bushy Control",
        avoidFa: "تک‌تیراندازهای بدون ویژن توی چمن راحت گیر میفتن.",
        avoidEn: "Long-range snipers without bush check/Vision struggle here.",
      };
    case "walled_thrower":
      return {
        fa: "دیواردار / مناسب آرتیلری",
        en: "Wall-Heavy Thrower",
        avoidFa: "براولرهایی که دیوارشکن ندارن جلوی پرتابگرها گیر می‌کنن.",
        avoidEn: "Avoid single-line shooters without wallbreak against throwers.",
      };
    case "close_aggro":
      return {
        fa: "درگیری نزدیک و تهاجمی",
        en: "Close Aggro",
        avoidFa: "پیک‌های خیلی نرم و کم‌جان زیر فشار نزدیک دووم نمیارن.",
        avoidEn: "Fragile low-HP picks fold quickly under close pressure.",
      };
    case "heist_dps":
      return {
        fa: "تخریب سریع گاوصندوق",
        en: "Heist Safe Burn",
        avoidFa: "ساپورت‌های کم‌دمیج توی هایست عقب میفتن؛ DPS بالا بردار.",
        avoidEn: "Low-DPS supports fall behind on safe race maps.",
      };
    default:
      return {
        fa: "لاین میانی متعادل",
        en: "Midrange Lane Control",
        avoidFa: "تیم‌چینی بدون کنترل لاین مرکزی بازی رو از دست می‌ده.",
        avoidEn: "Avoid drafts with zero mid-lane control.",
      };
  }
}

export function computeRosterHash(roster: Array<{ id: number; power: number; hasHypercharge: boolean }>): string {
  const key = roster
    .map((b) => `${b.id}:${b.power}:${b.hasHypercharge ? 1 : 0}`)
    .sort()
    .join("|");
  let hash = 2166136261;
  for (let i = 0; i < key.length; i++) {
    hash ^= key.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return (hash >>> 0).toString(16);
}

/**
 * Anti-meta-fixation composite map scorer:
 *   45% Map Archetype & Brawler Range/Class fit
 *   35% Player's Real Owned Readiness (adapts gracefully if player has few/zero P11s)
 *   15% Current Meta Tier / Win Rate
 *    5% Player's Personal Battlelog Win Rate (plus dislike memory penalty)
 */
export function scoreMapForRoster(
  event: ActiveEventItem,
  roster: PlayerBrawlerEnriched[],
  battleLog: BattleLogEntry[],
  dislikedNames: string[] = []
): SmartMapAnalysis {
  const arch = classifyMapArchetype(event.mapName, event.modeName);
  const labels = archetypeLabels(arch);
  const disliked = new Set(dislikedNames.map((n) => n.trim().toUpperCase()));
  const metaMap = new Map(event.topMetaBrawlers.map((m) => [m.id, m.winRate]));

  const histByBrawler = new Map<number, { wins: number; total: number }>();
  for (const b of battleLog) {
    if (!b.userBrawlerId) continue;
    const cur = histByBrawler.get(b.userBrawlerId) ?? { wins: 0, total: 0 };
    cur.total += 1;
    if (b.result === "victory") cur.wins += 1;
    histByBrawler.set(b.userBrawlerId, cur);
  }

  const maxOwnedPower = roster.reduce((m, b) => Math.max(m, b.power), 1);

  const scored: SmartMapPick[] = roster.map((b) => {
    const upper = b.name.toUpperCase();
    let fit = CLASS_FIT[arch][b.className] ?? 65;
    if (arch === "open_sniper" && SHORT_RANGE_TANKS.has(upper)) fit = 18;
    if (arch === "open_sniper" && SNIPER_MARKS.has(upper)) fit = Math.min(100, fit + 10);
    if (arch === "bushy_control" && SNIPER_MARKS.has(upper)) fit = Math.max(25, fit - 18);

    // Owned readiness adapts cleanly even if account has 0 P11s
    let readiness = 40;
    if (b.power >= 11 && b.hasHypercharge) readiness = 100;
    else if (b.power >= 11) readiness = 88;
    else if (b.power === 10) readiness = maxOwnedPower < 11 ? 92 : 66;
    else if (b.power === 9) readiness = maxOwnedPower < 10 ? 84 : 50;
    else if (b.power === 8) readiness = maxOwnedPower < 9 ? 76 : 36;
    else readiness = Math.max(15, b.power * 5);

    const rawMeta = metaMap.get(b.id) ?? b.metaWinRate ?? 51;
    const metaNorm = Math.max(0, Math.min(100, (rawMeta - 44) * 8));

    const hist = histByBrawler.get(b.id);
    const personalNorm = hist && hist.total >= 2 ? (hist.wins / hist.total) * 100 : 52;

    let composite = fit * 0.45 + readiness * 0.35 + metaNorm * 0.15 + personalNorm * 0.05;
    if (disliked.has(upper)) composite -= 35;

    const faDigits = ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"];
    const toFa = (n: number) => String(n).replace(/\d/g, (d) => faDigits[Number(d)] ?? d);
    const reasonFa =
      b.power >= 11
        ? `${b.hasHypercharge ? "لول ۱۱ + هایپرشارژ" : "لول ۱۱"} • مچ دقیق با ${labels.fa}`
        : `لول ${toFa(b.power)} • مناسب‌تر از پیک‌های نامرتبط روی ${event.mapName}`;
    const reasonEn =
      b.power >= 11
        ? `${b.hasHypercharge ? "P11 + HC" : "P11"} • strong ${labels.en} fit`
        : `P${b.power} • strong owned fit for ${event.mapName}`;

    return {
      brawlerId: b.id,
      name: b.name,
      portraitUrl: b.portraitUrl,
      compositeScore: Number(Math.max(0, Math.min(100, composite)).toFixed(1)),
      power: b.power,
      hasHypercharge: b.hasHypercharge,
      trophies: b.trophies,
      owned: true,
      reasonFa,
      reasonEn,
    };
  });

  scored.sort((a, b) => b.compositeScore - a.compositeScore);
  return {
    mapId: event.mapId || event.slotId,
    mapName: event.mapName,
    modeName: event.modeName,
    archetype: arch,
    archetypeLabelFa: labels.fa,
    archetypeLabelEn: labels.en,
    rosterHash: computeRosterHash(roster),
    picks: scored.slice(0, 6),
    avoidTipFa: labels.avoidFa,
    avoidTipEn: labels.avoidEn,
  };
}
