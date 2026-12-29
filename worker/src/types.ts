export type AppLocale = "fa" | "en";

export interface BrawlerCatalogItem {
  id: number;
  avatarId: number;
  name: string;
  hash: string;
  released: boolean;
  classId: number;
  className: string;
  rarityId: number;
  rarityName: string;
  rarityColor: string;
  description: string;
  portraitUrl: string;
  borderedUrl: string;
  pinUrl: string;
  modelUrl: string;
  landscapeUrl: string;
  starPowers: Array<{
    id: number;
    name: string;
    description: string;
    imageUrl: string;
    released: boolean;
  }>;
  gadgets: Array<{
    id: number;
    name: string;
    description: string;
    imageUrl: string;
    released: boolean;
  }>;
  metaWinRate: number;
  metaScore: number;
}

export interface PlayerBrawlerEnriched {
  id: number;
  name: string;
  power: number;
  rank: number;
  trophies: number;
  highestTrophies: number;
  hasHypercharge: boolean;
  className: string;
  rarityName: string;
  rarityColor: string;
  portraitUrl: string;
  borderedUrl: string;
  pinUrl: string;
  starPowers: Array<{
    id: number;
    name: string;
    imageUrl: string;
    owned: boolean;
  }>;
  gadgets: Array<{
    id: number;
    name: string;
    imageUrl: string;
    owned: boolean;
  }>;
  gears: Array<{
    id: number;
    name: string;
    level: number;
    imageUrl: string;
  }>;
  metaWinRate: number;
  prestigeLevel?: number;
  currentWinStreak?: number;
  maxWinStreak?: number;
}

export interface ProgressAlertEvent {
  kind: "prestige_up" | "new_prestige_total" | "ranked_up" | "fame_up" | "new_l11" | "trophy_milestone";
  titleFa: string;
  titleEn: string;
  bodyFa: string;
  bodyEn: string;
  brawlerId?: number;
  brawlerName?: string;
  newLevel?: number;
  route: string;
  detectedAt: string;
}

export interface EnrichedPlayerProfile {
  tag: string;
  name: string;
  nameColor: string;
  iconId: number;
  iconUrl: string;
  trophies: number;
  highestTrophies: number;
  expLevel: number;
  expPoints: number;
  isQualifiedFromChampionshipChallenge: boolean;
  threeVsThreeVictories: number;
  soloVictories: number;
  duoVictories: number;
  club: {
    tag: string;
    name: string;
    badgeId: number;
    badgeUrl: string;
  } | null;
  ranked: {
    currentTier: string;
    currentElo: number;
    currentRankId?: number | null;
    highestTier: string;
    highestElo: number;
    highestRankId?: number | null;
    currentEmblemUrl: string;
    highestEmblemUrl: string;
  } | null;
  fame: {
    tier: string;
    points: number;
    emblemUrl: string;
  } | null;
  prestige: {
    count: number;
    emblemUrl: string;
  } | null;
  battleCard: {
    favoriteBrawlerId: number;
    favoriteBrawlerName: string;
    favoriteBrawlerUrl: string;
    iconSlot1Url: string;
    iconSlot2Url: string;
    pinUrl: string;
    title: string;
  };
  totalBrawlersInGame: number;
  ownedBrawlersCount: number;
  power11Count: number;
  hyperchargeCount: number;
  maxWinStreak?: number;
  brawlers: PlayerBrawlerEnriched[];
  progressEvents?: ProgressAlertEvent[];
  fetchedAt: string;
  source: "live_api" | "edge_cache" | "kv_cache";
}

export interface ActiveEventItem {
  slotId: number;
  eventId: number;
  modeId: number;
  modeName: string;
  modeColor: string;
  modeIconUrl: string;
  mapId: number;
  mapName: string;
  mapImageUrl: string;
  startTime: string;
  endTime: string;
  modifiers: string[];
  topMetaBrawlers: Array<{
    id: number;
    name: string;
    portraitUrl: string;
    winRate: number;
  }>;
  source: "official_api" | "catalog_rotation";
}

export interface SeasonRewardHighlight {
  id: string;
  titleFa: string;
  titleEn: string;
  amount: string;
  iconUrl: string;
  accentHex: string;
}

export interface SeasonBrawlerShowcase {
  id: number;
  name: string;
  rarityName: string;
  rarityColor: string;
  className: string;
  status: "new" | "upcoming" | "early_access";
  releaseLabelFa: string;
  releaseLabelEn: string;
  summaryFa: string;
  summaryEn: string;
  portraitUrl: string;
  modelUrl: string;
  creditCost?: number;
  boxImageUrl?: string;
}

export interface SeasonPayload {
  seasonNumber: number;
  themeNameEn: string;
  themeNameFa: string;
  bannerUrl: string;
  startsAtUtc: string;
  endsAtUtc: string;
  autoCollectNoteFa: string;
  autoCollectNoteEn: string;
  highlightsFa: string[];
  highlightsEn: string[];
  rewards: SeasonRewardHighlight[];
  brawlersShowcase: SeasonBrawlerShowcase[];
  updatedAt: string;
  source: "kv_override" | "default_season_57";
}

export type NewsCategory = "official" | "balance" | "early_access" | "rumor";

export interface NewsArticleItem {
  id: string;
  externalId?: string;
  sourceHash?: string;
  title: string;
  titleFa: string;
  summary: string;
  summaryFa: string;
  category: NewsCategory;
  badgeFa: string;
  badgeEn: string;
  sourceName: string;
  url: string;
  imageUrl: string;
  publishedAt: string;
}

export interface NewsResponse {
  count: number;
  updatedAt: string;
  items: NewsArticleItem[];
  source: "live_aggregated" | "kv_cache" | "supabase_cache" | "unavailable";
}

export interface TrackedResources {
  gems: number;
  coins: number;
  powerPoints: number;
  bling: number;
  updatedAt?: string;
}

export interface PersonalMemoryContext {
  pushGoal?: string;
  preferredModes?: string[];
  favoriteBrawlers?: string[];
  dislikedBrawlers?: string[];
  notes?: string;
  aiTone?: "bro" | "balanced" | "concise";
}

export interface CosmeticsVaultContext {
  rareSkins?: number;
  superRareSkins?: number;
  epicSkins?: number;
  mythicSkins?: number;
  legendarySkins?: number;
  hyperchargeSkins?: number;
  sprays?: number;
  pins?: number;
  profileIcons?: number;
  accountCreationYear?: number | null;
}

export interface PowerIndexSnapshot {
  overallScore: number;
  maxedDepth: number;
  trophyEfficiency: number;
  competitiveMastery: number;
  collectionCompleteness: number;
  grade: string;
}

export interface UpgradeCandidateSnapshot {
  id: number;
  name: string;
  power: number;
  trophies: number;
  priorityScore: number;
  coinsNeeded: number;
  ppNeeded: number;
  reasonCode: string;
}

export interface BattleLogSummaryContext {
  matchesAnalyzed: number;
  recentResults: Array<"W" | "L" | "D">;
  winRate: number;
  currentStreak: number;
  tiltStatus: "LOCKED_IN" | "STABLE" | "TILT_WARNING" | "HIGH_TILT";
  netTrophyDelta: number;
  nemesisName?: string | null;
  nemesisBrawlerId?: number | null;
  nemesisLosses?: number | null;
}

export interface AccountContextSnapshot {
  tag: string;
  name: string;
  trophies: number;
  highestTrophies: number;
  threeVsThreeVictories: number;
  soloVictories: number;
  duoVictories: number;
  clubTag?: string | null;
  clubName?: string | null;
  rankedCurrent?: string | null;
  rankedElo?: number | null;
  rankedHighest?: string | null;
  fameTier?: string | null;
  famePoints?: number | null;
  prestigeCount?: number | null;
  ownedBrawlers: number;
  totalBrawlers: number;
  power11Count: number;
  hyperchargeCount: number;
  resources?: TrackedResources | null;
  cosmetics?: CosmeticsVaultContext | null;
  personalMemory?: PersonalMemoryContext | null;
  timezoneOffsetMinutes?: number;
  trophyRoadNext?: { target: number; remaining: number; rewardLabel: string } | null;
  powerIndex?: PowerIndexSnapshot;
  topUpgradeCandidates?: UpgradeCandidateSnapshot[];
  easyPushBrawlers?: Array<{ id: number; name: string; power: number; trophies: number; gainPotential: number }>;
  seasonEndsAtUtc?: string;
  battleLogSummary?: BattleLogSummaryContext | null;
  focusedBrawler?: {
    id: number;
    name: string;
    power: number;
    trophies: number;
    highestTrophies: number;
    rarityName: string;
    className: string;
    hasHypercharge: boolean;
    ownedStarPowers: string[];
    missingStarPowers: string[];
    ownedGadgets: string[];
    missingGadgets: string[];
  };
  brawlerRosterCompact?: Array<{
    id: number;
    name: string;
    power: number;
    trophies: number;
    hc: boolean;
    highest?: number;
    streak?: number;
    prestigeLevel?: number;
  }>;
}

export interface ChatHistoryItem {
  role: "user" | "assistant";
  content: string;
}

export interface AiChatRequest {
  message: string;
  locale: AppLocale;
  accountContext: AccountContextSnapshot;
  history?: ChatHistoryItem[];
  imageBase64?: string;
  imageMimeType?: "image/jpeg" | "image/png" | "image/webp";
}

export interface ToolEventRecord {
  tool: string;
  status: "completed" | "skipped" | "error";
  labelFa: string;
  labelEn: string;
  summary: string;
}

export interface ClientAction {
  type: "sync_resources" | "navigate" | "refresh_player" | "state_mutation";
  payload: Record<string, string | number | boolean | null>;
}

export interface BrawlerInlineRef {
  id: number;
  name: string;
  power: number;
  trophies?: number;
  portraitUrl: string;
}

export interface BrawlerCardWidgetPayload {
  type: "brawler_card";
  brawlerId: number;
  name: string;
  portraitUrl: string;
  power: number;
  trophies: number;
  highestTrophies: number;
  priorityBadge: string;
  recommendedBuild: {
    starPower: string;
    gadget: string;
    gears: string[];
  };
  reason: string;
}

export interface BrawlerCompareSide {
  brawlerId: number;
  name: string;
  portraitUrl: string;
  power: number;
  trophies: number;
  metaTier: string;
}

export interface BrawlerCompareWidgetPayload {
  type: "brawler_compare";
  left: BrawlerCompareSide;
  right: BrawlerCompareSide;
  winnerName: string;
  recommendation: string;
}

export interface MapDraftBrawlerItem {
  brawlerId: number;
  name: string;
  portraitUrl: string;
  ownedP11: boolean;
  userPower: number;
}

export interface MapDraftWidgetPayload {
  type: "map_draft_card";
  mapName: string;
  mapImageUrl: string;
  modeName: string;
  modeIconUrl: string;
  recommendedTeam: MapDraftBrawlerItem[];
  tacticalCallout: string;
}

export interface BattleStatsWidgetPayload {
  type: "battle_stats_card";
  matchesAnalyzed: number;
  recentResults: Array<"W" | "L" | "D">;
  winRate: number;
  currentStreak: number;
  tiltStatus: "LOCKED_IN" | "STABLE" | "TILT_WARNING" | "HIGH_TILT";
  netTrophyDelta: number;
  nemesisName?: string | null;
  nemesisPortraitUrl?: string | null;
}

export interface RoadmapStepPayload {
  title: string;
  target: string;
  detail: string;
}

export interface RoadmapWidgetPayload {
  type: "roadmap_card";
  headline: string;
  steps: RoadmapStepPayload[];
}

export interface DraftWidgetPayload {
  type: "draft_card";
  mapName: string;
  enemies: string[];
  counters: Array<{
    brawlerId: number;
    name: string;
    portraitUrl: string;
    power: number;
    hasHypercharge: boolean;
    reason: string;
  }>;
  trapWarning: {
    name: string;
    reason: string;
  };
}

export interface DailyGrindWidgetPayload {
  type: "daily_grind_card";
  primaryTarget: { name: string; brawlerId: number; portraitUrl: string; winsNeeded: number; note: string };
  bestLiveMap: { mapName: string; modeName: string; reason: string };
  avoidMode: { modeName: string; reason: string };
}

export interface DailyRecapWidgetPayload {
  type: "daily_recap_card";
  trophyDelta24h: number;
  matches24h: number;
  wins24h: number;
  losses24h: number;
  winRate24h: number;
  starPlayerCount: number;
  bestMap: string;
  peakHourLabel: string;
  verdict: string;
}

export interface ShopVerdictWidgetPayload {
  type: "shop_verdict_card";
  priceGems: number;
  estimatedGemValue: number;
  multiplier: number;
  verdictCode: "GREAT_VALUE" | "FAIR_VALUE" | "TRAP_SKIP";
  verdictLabel: string;
  itemsSummary: string[];
}

export interface BattlelogRoastWidgetPayload {
  type: "battlelog_roast_card";
  winRate: number;
  streak: number;
  avgPowerDiff: number;
  avgTrophyDiff: number;
  starPlayerRate: number;
  peakWindow: string;
  bleedingMode: string;
  roastLine: string;
}

export interface StateMutationItem {
  domain: "resources" | "cosmetics" | "profile" | "export_toggle" | "memory" | "settings";
  key: string;
  value: string | number | boolean;
  label: string;
}

export interface StateMutationWidgetPayload {
  type: "state_mutation_card";
  title: string;
  mutations: StateMutationItem[];
}

export type ChatWidgetPayload =
  | BrawlerCardWidgetPayload
  | BrawlerCompareWidgetPayload
  | MapDraftWidgetPayload
  | BattleStatsWidgetPayload
  | RoadmapWidgetPayload
  | DraftWidgetPayload
  | DailyGrindWidgetPayload
  | DailyRecapWidgetPayload
  | ShopVerdictWidgetPayload
  | BattlelogRoastWidgetPayload
  | StateMutationWidgetPayload;

export interface AiChatResponse {
  reply: string;
  thinkingSteps: string[];
  widgets: ChatWidgetPayload[];
  engine: string;
  mode: "qa_analysis" | "agentic_tools";
  toolEvents: ToolEventRecord[];
  clientActions: ClientAction[];
  brawlerRefs: BrawlerInlineRef[];
  interactionId?: string;
}

export interface VisionSyncRequest {
  imageBase64: string;
  imageMimeType: "image/jpeg" | "image/png" | "image/webp";
  locale: AppLocale;
}

export interface VisionSyncResult {
  gems: number | null;
  coins: number | null;
  powerPoints: number | null;
  bling: number | null;
  rankedTier: string | null;
  fameTier: string | null;
  prestigeCount: number | null;
  battleCardTitle: string | null;
  confidence: number;
  notes: string;
  engine: string;
}

export interface BattlePlayerEntry {
  tag: string;
  name: string;
  brawlerId: number;
  brawlerName: string;
  brawlerPower: number;
  brawlerTrophies: number;
}

export interface BattleLogEntry {
  battleTime: string;
  mode: string;
  mapName: string;
  battleType: string;
  result: "victory" | "defeat" | "draw";
  rank?: number | null;
  trophyChange: number;
  durationSeconds: number;
  starPlayerTag?: string | null;
  userBrawlerId: number;
  userBrawlerName: string;
  enemyBrawlers: BattlePlayerEntry[];
  teammateBrawlers: BattlePlayerEntry[];
}

export interface MetaMlSnapshot {
  generatedAt: string;
  totalBrawlers: number;
  tiers: Record<string, string[]>;
  brawlers?: Array<{
    brawlerId: number;
    name: string;
    bayesianWinRate: number;
    tier: string;
    score: number;
  }>;
}

export interface DeepAccountIntelligence {
  engineSource: "python_live" | "python_kv_pipeline" | "worker_fallback";
  playerTag: string;
  battlePsychology: {
    matchesAnalyzed: number;
    recentWinRate: number;
    currentStreak: number;
    tiltRiskScore: number;
    tiltStatus: "LOCKED_IN" | "STABLE" | "TILT_WARNING" | "HIGH_TILT";
    starPlayerRate: number;
    clutchWinRate: number;
    netTrophiesRecent: number;
  };
  modeMastery: Array<{
    mode: string;
    matches: number;
    wins: number;
    winRate: number;
    ciLow: number;
    ciHigh: number;
    strongestBrawler: string;
    masteryScore: number;
  }>;
  nemesisReport: Array<{
    brawlerId: number;
    name: string;
    lossesAgainst: number;
    encounters: number;
    lossRate: number;
    portraitUrl: string;
    recommendedCounters: Array<{
      id: number;
      name: string;
      power: number;
      trophies: number;
      counterScore: number;
      portraitUrl: string;
    }>;
  }>;
  economyRoi: Array<{
    actionId: string;
    category: "upgrade" | "hypercharge_offer" | "brawl_pass" | "gem_trap";
    title: string;
    costLabel: string;
    valuePerCoin: number;
    valuePerGem: number;
    roiScore: number;
    recommendation: string;
  }>;
  pushForecast: {
    currentTrophies: number;
    targetTrophies: number;
    trophiesRemaining: number;
    iterations: number;
    p25Matches: number;
    p50Matches: number;
    p75Matches: number;
    estimatedHoursP50: number;
    effectiveWinRate: number;
    runtimeMs: number;
    topVelocityBrawlers: Array<{
      id: number;
      name: string;
      power: number;
      trophies: number;
      expectedGainPerMatch: number;
      velocityScore: number;
      portraitUrl: string;
    }>;
  } | null;
  generatedAt: string;
}

export interface WaitUntilContext {
  waitUntil(promise: Promise<unknown>): void;
}

export type WorkerBindings = Env & {
  GEMINI_API_KEY?: string;
  BRAWL_STARS_API_TOKEN?: string;
  STARRIQ_APP_SECRET?: string;
  PYTHON_ENGINE_SECRET?: string;
  ONESIGNAL_APP_ID?: string;
  ONESIGNAL_REST_API_KEY?: string;
  SUPABASE_URL?: string;
  SUPABASE_SECRET_KEY?: string;
};
