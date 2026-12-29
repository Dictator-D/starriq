// Canonical December 2026 Brawl Stars constants, formulas, costs, and ROI baselines.

export interface FameLevelDef {
  levelIndex: number; // 0..23
  tierName: string; // e.g. "Global Fame"
  subLevel: 1 | 2 | 3;
  labelEn: string; // e.g. "Solar Fame III"
  labelFa: string;
  minPoints: number;
  nextPoints: number;
  rewardEn: "Battle Card Background" | "Player Icon" | "Pin";
  rewardFa: string;
  accentHex: string;
  iconIndex: number; // 1..12 verified records/fame badges
}

const FAME_TIERS: Array<{
  en: string;
  fa: string;
  thresholds: [number, number, number, number]; // I, II, III, next tier start
  color: string;
  iconIndex: number;
}> = [
  { en: "Global Fame", fa: "فیم گلوبال", thresholds: [0, 2000, 4000, 6000], color: "#60A5FA", iconIndex: 1 },
  { en: "Lunar Fame", fa: "فیم لونار", thresholds: [6000, 9200, 12400, 15600], color: "#818CF8", iconIndex: 2 },
  { en: "Martian Fame", fa: "فیم مارشین", thresholds: [15600, 20400, 25200, 30000], color: "#FB7185", iconIndex: 4 },
  { en: "Saturnian Fame", fa: "فیم ساتورنین", thresholds: [30000, 35000, 45100, 52000], color: "#F59E0B", iconIndex: 6 },
  { en: "Solar Fame", fa: "فیم سولار", thresholds: [52000, 64000, 76000, 89100], color: "#EAB949", iconIndex: 11 },
  { en: "Meteoric Fame", fa: "فیم متئوریک", thresholds: [89100, 109100, 129100, 149100], color: "#F97316", iconIndex: 9 },
  { en: "Alien Fame", fa: "فیم الین", thresholds: [149100, 199100, 249100, 299100], color: "#10B981", iconIndex: 10 },
  { en: "Starr Force Fame", fa: "فیم استار فورس", thresholds: [299100, 374100, 449100, 524100], color: "#A855F7", iconIndex: 12 },
];

const ROMAN = ["I", "II", "III"] as const;

export const FAME_LEVELS_2026: FameLevelDef[] = FAME_TIERS.flatMap((tier, tIdx) =>
  ([0, 1, 2] as const).map((sIdx) => ({
    levelIndex: tIdx * 3 + sIdx,
    tierName: tier.en,
    subLevel: (sIdx + 1) as 1 | 2 | 3,
    labelEn: `${tier.en} ${ROMAN[sIdx]}`,
    labelFa: `${tier.fa} ${ROMAN[sIdx]}`,
    minPoints: tier.thresholds[sIdx],
    nextPoints: tier.thresholds[sIdx + 1],
    rewardEn: sIdx === 0 ? "Battle Card Background" : sIdx === 1 ? "Player Icon" : "Pin",
    rewardFa: sIdx === 0 ? "پس‌زمینه بتل‌کارت" : sIdx === 1 ? "آیکون پروفایل" : "پین اختصاصی",
    accentHex: tier.color,
    iconIndex: tier.iconIndex,
  }))
);

export function resolveFameLevel(tierLabel: string | null | undefined, points: number): FameLevelDef {
  const clean = (tierLabel ?? "").trim().toLowerCase();
  if (clean) {
    const byName = FAME_LEVELS_2026.find((l) => l.labelEn.toLowerCase() === clean);
    if (byName) return byName;
  }
  for (let i = FAME_LEVELS_2026.length - 1; i >= 0; i--) {
    if (points >= FAME_LEVELS_2026[i].minPoints) return FAME_LEVELS_2026[i];
  }
  return FAME_LEVELS_2026[0];
}

// Brawler Blast (replaced Starr Road in Sept 2026) Credit Costs
export const BRAWLER_BLAST_CREDITS: Record<string, number> = {
  rare: 160,
  "super rare": 430,
  epic: 925,
  mythic: 1900,
  legendary: 3800,
  ultra: 5500,
  "ultra legendary": 5500,
};

// Path to Prestige 2026 badge rule (verified against Brawlify CDN README):
// 0=Wood, 1=Bronze, 2=Silver, 3=Gold mastery shields — real Prestige starts at 4!
// Tier 1 (1,000-1,999): Silver-Sapphire (#60A5FA) -> prestiges/regular/4.png (exact P1: tiered/4.png)
// Tier 2 (2,000-2,999): Imperial Crimson (#F43F5E) -> prestiges/regular/5.png (exact P2: tiered/5.png)
// Tier 3+ (3,000+): Radiant Gold (#EAB949) -> prestiges/regular/6.png (exact P3..P10: tiered/6..13.png)
export function classifyPrestigeTier(prestigeLevel: number, trophies: number): 0 | 1 | 2 | 3 {
  const effective = Math.max(prestigeLevel, Math.floor(trophies / 1000));
  if (effective >= 3) return 3;
  if (effective === 2) return 2;
  if (effective === 1) return 1;
  return 0;
}

export interface PrestigeSummary {
  totalPrestigeCount: number;
  tier1Count: number;
  tier2Count: number;
  tier3PlusCount: number;
}

export function computePrestigeSummary(
  brawlers: Array<{ trophies: number; prestigeLevel?: number }>,
  apiTotalPrestige?: number | null
): PrestigeSummary {
  let tier1Count = 0;
  let tier2Count = 0;
  let tier3PlusCount = 0;
  let summedLevels = 0;
  for (const b of brawlers) {
    const level = Math.max(b.prestigeLevel ?? 0, Math.floor(b.trophies / 1000));
    summedLevels += level;
    if (level >= 3) tier3PlusCount += 1;
    else if (level === 2) tier2Count += 1;
    else if (level === 1) tier1Count += 1;
  }
  return {
    totalPrestigeCount: apiTotalPrestige && apiTotalPrestige > 0 ? apiTotalPrestige : summedLevels,
    tier1Count,
    tier2Count,
    tier3PlusCount,
  };
}

// Exact 2026 Brawler Upgrade Cost Matrix (P1->P11 = 7,765 Coins + 3,740 PP)
export const UPGRADE_STEP_COINS: Record<number, number> = {
  1: 20,
  2: 35,
  3: 75,
  4: 140,
  5: 290,
  6: 480,
  7: 800,
  8: 1250,
  9: 1875,
  10: 2800,
};

export const UPGRADE_STEP_PP: Record<number, number> = {
  1: 20,
  2: 30,
  3: 50,
  4: 80,
  5: 130,
  6: 210,
  7: 340,
  8: 550,
  9: 890,
  10: 1440,
};

export const ABILITY_COSTS_2026 = {
  gadgetCoins: 1000,
  superRareGearCoins: 1000,
  epicGearCoins: 1500,
  mythicGearCoins: 2000,
  starPowerCoins: 2000,
  hyperchargeCoins: 5000,
  buffieCoins: 1000,
  buffiePp: 2000,
} as const;

export interface UpgradeCostBreakdown {
  coins: number;
  powerPoints: number;
  gemEquivalent: number;
  breakdown: string[];
}

export function calculateUpgradeCost(
  fromPower: number,
  toPower: number,
  options: {
    gadgets?: number;
    starPowers?: number;
    gears?: number;
    epicGears?: number;
    mythicGears?: number;
    hypercharge?: boolean;
    buffies?: number;
  } = {}
): UpgradeCostBreakdown {
  const start = Math.max(1, Math.min(11, Math.floor(fromPower)));
  const end = Math.max(start, Math.min(11, Math.floor(toPower)));
  let coins = 0;
  let pp = 0;
  const breakdown: string[] = [];

  for (let p = start; p < end; p++) {
    coins += UPGRADE_STEP_COINS[p] ?? 0;
    pp += UPGRADE_STEP_PP[p] ?? 0;
  }
  if (end > start) {
    breakdown.push(`P${start}->P${end}: ${coins}C + ${pp}PP`);
  }

  const gadgets = options.gadgets ?? 0;
  if (gadgets > 0) {
    coins += gadgets * ABILITY_COSTS_2026.gadgetCoins;
    breakdown.push(`Gadget x${gadgets}: ${gadgets * ABILITY_COSTS_2026.gadgetCoins}C`);
  }
  const starPowers = options.starPowers ?? 0;
  if (starPowers > 0) {
    coins += starPowers * ABILITY_COSTS_2026.starPowerCoins;
    breakdown.push(`Star Power x${starPowers}: ${starPowers * ABILITY_COSTS_2026.starPowerCoins}C`);
  }
  const gears = options.gears ?? 0;
  if (gears > 0) {
    coins += gears * ABILITY_COSTS_2026.superRareGearCoins;
    breakdown.push(`Gear x${gears}: ${gears * ABILITY_COSTS_2026.superRareGearCoins}C`);
  }
  const epicGears = options.epicGears ?? 0;
  if (epicGears > 0) {
    coins += epicGears * ABILITY_COSTS_2026.epicGearCoins;
    breakdown.push(`Epic Gear x${epicGears}: ${epicGears * ABILITY_COSTS_2026.epicGearCoins}C`);
  }
  const mythicGears = options.mythicGears ?? 0;
  if (mythicGears > 0) {
    coins += mythicGears * ABILITY_COSTS_2026.mythicGearCoins;
    breakdown.push(`Mythic Gear x${mythicGears}: ${mythicGears * ABILITY_COSTS_2026.mythicGearCoins}C`);
  }
  if (options.hypercharge) {
    coins += ABILITY_COSTS_2026.hyperchargeCoins;
    breakdown.push(`Hypercharge: ${ABILITY_COSTS_2026.hyperchargeCoins}C`);
  }
  const buffies = Math.max(0, Math.min(3, options.buffies ?? 0));
  if (buffies > 0) {
    coins += buffies * ABILITY_COSTS_2026.buffieCoins;
    pp += buffies * ABILITY_COSTS_2026.buffiePp;
    breakdown.push(`Buffie x${buffies}: ${buffies * 1000}C + ${buffies * 2000}PP`);
  }

  return {
    coins,
    powerPoints: pp,
    gemEquivalent: Number((coins / 10 + pp / 10).toFixed(1)),
    breakdown,
  };
}

// Exact 2026 Shop Gem ROI Baseline
export const SHOP_GEM_VALUE_2026 = {
  coinsPerGem: 10,
  ppPerGem: 10,
  blingPerGem: 33,
  creditsPerGem: 5.5,
  starrDropGems: 12,
  mythicDropGems: 35,
  legendaryDropGems: 75,
  chaosDropGems: 63.7,
  hyperchargeGems: 500,
  buffiePullGems: 300,
  skins: {
    rare: 29,
    super_rare: 79,
    epic: 149,
    mythic: 199,
    legendary: 299,
    hypercharge: 499,
  },
} as const;

export interface ShopOfferEvaluation {
  totalGemValue: number;
  effectivePriceGems: number;
  valueMultiplier: number;
  verdictCode: "GREAT_VALUE" | "FAIR_VALUE" | "TRAP_SKIP";
  verdictFa: string;
  verdictEn: string;
  itemsSummary: string[];
}

export function evaluateShopOffer(
  items: {
    coins?: number;
    powerPoints?: number;
    bling?: number;
    credits?: number;
    starrDrops?: number;
    mythicDrops?: number;
    legendaryDrops?: number;
    chaosDrops?: number;
    hypercharges?: number;
    buffies?: number;
    rareSkins?: number;
    superRareSkins?: number;
    epicSkins?: number;
    mythicSkins?: number;
    legendarySkins?: number;
    hyperchargeSkins?: number;
  },
  priceGems: number
): ShopOfferEvaluation {
  let gemVal = 0;
  const itemsSummary: string[] = [];
  const add = (amount: number | undefined, unitGems: number, label: string) => {
    const n = amount ?? 0;
    if (n <= 0) return;
    const v = n * unitGems;
    gemVal += v;
    itemsSummary.push(`${label} x${n} (~${v.toFixed(1)}G)`);
  };

  add(items.coins, 1 / SHOP_GEM_VALUE_2026.coinsPerGem, "Coins");
  add(items.powerPoints, 1 / SHOP_GEM_VALUE_2026.ppPerGem, "PP");
  add(items.bling, 1 / SHOP_GEM_VALUE_2026.blingPerGem, "Bling");
  add(items.credits, 1 / SHOP_GEM_VALUE_2026.creditsPerGem, "Credits");
  add(items.starrDrops, SHOP_GEM_VALUE_2026.starrDropGems, "Starr Drop");
  add(items.mythicDrops, SHOP_GEM_VALUE_2026.mythicDropGems, "Mythic Drop");
  add(items.legendaryDrops, SHOP_GEM_VALUE_2026.legendaryDropGems, "Legendary Drop");
  add(items.chaosDrops, SHOP_GEM_VALUE_2026.chaosDropGems, "Chaos Drop");
  add(items.hypercharges, SHOP_GEM_VALUE_2026.hyperchargeGems, "Hypercharge");
  add(items.buffies, SHOP_GEM_VALUE_2026.buffiePullGems, "Buffie");
  add(items.rareSkins, SHOP_GEM_VALUE_2026.skins.rare, "Rare Skin");
  add(items.superRareSkins, SHOP_GEM_VALUE_2026.skins.super_rare, "SR Skin");
  add(items.epicSkins, SHOP_GEM_VALUE_2026.skins.epic, "Epic Skin");
  add(items.mythicSkins, SHOP_GEM_VALUE_2026.skins.mythic, "Mythic Skin");
  add(items.legendarySkins, SHOP_GEM_VALUE_2026.skins.legendary, "Leg Skin");
  add(items.hyperchargeSkins, SHOP_GEM_VALUE_2026.skins.hypercharge, "HC Skin");

  const safePrice = Math.max(1, priceGems);
  const multiplier = Number((gemVal / safePrice).toFixed(2));
  const verdictCode: ShopOfferEvaluation["verdictCode"] =
    multiplier >= 2.5 ? "GREAT_VALUE" : multiplier >= 1.3 ? "FAIR_VALUE" : "TRAP_SKIP";

  return {
    totalGemValue: Number(gemVal.toFixed(1)),
    effectivePriceGems: safePrice,
    valueMultiplier: multiplier,
    verdictCode,
    verdictFa:
      verdictCode === "GREAT_VALUE"
        ? "ارزش خرید عالی"
        : verdictCode === "FAIR_VALUE"
        ? "ارزش منطقی / معمولی"
        : "تله / نگیر!",
    verdictEn:
      verdictCode === "GREAT_VALUE"
        ? "High Value Buy"
        : verdictCode === "FAIR_VALUE"
        ? "Fair / Average Value"
        : "Trap — Skip!",
    itemsSummary,
  };
}
