from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class CamelModel(BaseModel):
    """Base schema exposing camelCase JSON to align seamlessly with Dart & TypeScript."""

    model_config = ConfigDict(populate_by_name=True)


class BrawlerSnapshot(CamelModel):
    id: int = Field(ge=16_000_000)
    name: str
    power: int = Field(ge=1, le=11)
    rank: int = Field(default=1, ge=1)
    trophies: int = Field(ge=0)
    highest_trophies: int = Field(default=0, ge=0, alias="highestTrophies")
    has_hypercharge: bool = Field(default=False, alias="hasHypercharge")
    class_name: str = Field(default="Damage Dealer", alias="className")
    rarity_name: str = Field(default="Epic", alias="rarityName")
    star_powers_owned: int = Field(default=0, ge=0, alias="starPowersOwned")
    gadgets_owned: int = Field(default=0, ge=0, alias="gadgetsOwned")
    gears_owned: int = Field(default=0, ge=0, alias="gearsOwned")
    meta_win_rate: float = Field(default=50.5, alias="metaWinRate")


class ResourcesSnapshot(CamelModel):
    gems: int = Field(default=0, ge=0)
    coins: int = Field(default=0, ge=0)
    power_points: int = Field(default=0, ge=0, alias="powerPoints")
    bling: int = Field(default=0, ge=0)


class PlayerPayload(CamelModel):
    tag: str
    name: str
    trophies: int = Field(ge=0)
    highest_trophies: int = Field(default=0, ge=0, alias="highestTrophies")
    three_vs_three_victories: int = Field(default=0, ge=0, alias="threeVsThreeVictories")
    solo_victories: int = Field(default=0, ge=0, alias="soloVictories")
    duo_victories: int = Field(default=0, ge=0, alias="duoVictories")
    ranked_elo: int = Field(default=0, ge=0, alias="rankedElo")
    total_brawlers_in_game: int = Field(default=109, ge=1, alias="totalBrawlersInGame")
    brawlers: list[BrawlerSnapshot] = Field(default_factory=list)


class BattlePlayerEntry(CamelModel):
    tag: str = ""
    name: str = ""
    brawler_id: int = Field(default=0, alias="brawlerId")
    brawler_name: str = Field(default="", alias="brawlerName")
    brawler_power: int = Field(default=11, alias="brawlerPower")
    brawler_trophies: int = Field(default=0, alias="brawlerTrophies")


class BattleLogEntry(CamelModel):
    battle_time: str = Field(default="", alias="battleTime")
    mode: str = "Gem Grab"
    map_name: str = Field(default="Unknown Map", alias="mapName")
    battle_type: str = Field(default="ranked", alias="battleType")
    result: Literal["victory", "defeat", "draw"] = "victory"
    rank: int | None = None
    trophy_change: int = Field(default=0, alias="trophyChange")
    duration_seconds: int = Field(default=120, ge=0, alias="durationSeconds")
    star_player_tag: str | None = Field(default=None, alias="starPlayerTag")
    user_brawler_id: int = Field(default=0, alias="userBrawlerId")
    user_brawler_name: str = Field(default="", alias="userBrawlerName")
    enemy_brawlers: list[BattlePlayerEntry] = Field(default_factory=list, alias="enemyBrawlers")
    teammate_brawlers: list[BattlePlayerEntry] = Field(
        default_factory=list,
        alias="teammateBrawlers",
    )


class MetaEntry(CamelModel):
    brawler_id: int = Field(alias="brawlerId")
    name: str
    class_name: str = Field(default="Damage Dealer", alias="className")
    rarity_name: str = Field(default="Epic", alias="rarityName")
    raw_win_rate: float = Field(alias="rawWinRate")
    sample_size: int = Field(default=1000, ge=0, alias="sampleSize")
    pick_rate: float = Field(default=1.0, ge=0.0, alias="pickRate")
    bayesian_win_rate: float = Field(alias="bayesianWinRate")
    tier: Literal["S+", "S", "A", "B", "C"]
    score: float
    portrait_url: str = Field(alias="portraitUrl")


class MapMetaSummary(CamelModel):
    map_id: int = Field(alias="mapId")
    map_name: str = Field(alias="mapName")
    mode_name: str = Field(alias="modeName")
    top_brawlers: list[dict[str, str | int | float]] = Field(alias="topBrawlers")


class MetaMatrix(CamelModel):
    generated_at: str = Field(alias="generatedAt")
    prior_win_rate: float = Field(alias="priorWinRate")
    prior_strength: float = Field(alias="priorStrength")
    total_brawlers: int = Field(alias="totalBrawlers")
    tiers: dict[str, list[str]]
    brawlers: list[MetaEntry]
    map_meta: list[MapMetaSummary] = Field(default_factory=list, alias="mapMeta")


class BattlePsychology(CamelModel):
    matches_analyzed: int = Field(alias="matchesAnalyzed")
    recent_win_rate: float = Field(alias="recentWinRate")
    current_streak: int = Field(
        description="Positive for win streak, negative for loss streak",
        alias="currentStreak",
    )
    tilt_risk_score: float = Field(ge=0.0, le=100.0, alias="tiltRiskScore")
    tilt_status: Literal["LOCKED_IN", "STABLE", "TILT_WARNING", "HIGH_TILT"] = Field(
        alias="tiltStatus"
    )
    star_player_rate: float = Field(alias="starPlayerRate")
    clutch_win_rate: float = Field(alias="clutchWinRate")
    net_trophies_recent: int = Field(alias="netTrophiesRecent")


class ModeMasteryItem(CamelModel):
    mode: str
    matches: int
    wins: int
    win_rate: float = Field(alias="winRate")
    ci_low: float = Field(alias="ciLow")
    ci_high: float = Field(alias="ciHigh")
    strongest_brawler: str = Field(alias="strongestBrawler")
    mastery_score: float = Field(alias="masteryScore")


class CounterPick(CamelModel):
    id: int
    name: str
    power: int
    trophies: int
    counter_score: float = Field(alias="counterScore")
    portrait_url: str = Field(alias="portraitUrl")


class NemesisItem(CamelModel):
    brawler_id: int = Field(alias="brawlerId")
    name: str
    losses_against: int = Field(alias="lossesAgainst")
    encounters: int
    loss_rate: float = Field(alias="lossRate")
    portrait_url: str = Field(alias="portraitUrl")
    recommended_counters: list[CounterPick] = Field(alias="recommendedCounters")


class EconomyRoiItem(CamelModel):
    action_id: str = Field(alias="actionId")
    category: Literal["upgrade", "hypercharge_offer", "brawl_pass", "gem_trap"]
    title: str
    cost_label: str = Field(alias="costLabel")
    value_per_coin: float = Field(alias="valuePerCoin")
    value_per_gem: float = Field(alias="valuePerGem")
    roi_score: float = Field(ge=0.0, le=100.0, alias="roiScore")
    recommendation: str


class HighVelocityBrawler(CamelModel):
    id: int
    name: str
    power: int
    trophies: int
    expected_gain_per_match: float = Field(alias="expectedGainPerMatch")
    velocity_score: float = Field(alias="velocityScore")
    portrait_url: str = Field(alias="portraitUrl")


class TrophyPushForecast(CamelModel):
    current_trophies: int = Field(alias="currentTrophies")
    target_trophies: int = Field(alias="targetTrophies")
    trophies_remaining: int = Field(alias="trophiesRemaining")
    iterations: int
    p25_matches: int = Field(alias="p25Matches")
    p50_matches: int = Field(alias="p50Matches")
    p75_matches: int = Field(alias="p75Matches")
    estimated_hours_p50: float = Field(alias="estimatedHoursP50")
    effective_win_rate: float = Field(alias="effectiveWinRate")
    runtime_ms: float = Field(alias="runtimeMs")
    top_velocity_brawlers: list[HighVelocityBrawler] = Field(alias="topVelocityBrawlers")


class DeepAccountIntelligence(CamelModel):
    engine_source: Literal["python_live", "python_kv_pipeline", "worker_fallback"] = Field(
        default="python_live",
        alias="engineSource",
    )
    player_tag: str = Field(alias="playerTag")
    battle_psychology: BattlePsychology = Field(alias="battlePsychology")
    mode_mastery: list[ModeMasteryItem] = Field(alias="modeMastery")
    nemesis_report: list[NemesisItem] = Field(alias="nemesisReport")
    economy_roi: list[EconomyRoiItem] = Field(alias="economyRoi")
    push_forecast: TrophyPushForecast | None = Field(default=None, alias="pushForecast")
    generated_at: str = Field(alias="generatedAt")


class DeepAnalyzeRequest(CamelModel):
    player: PlayerPayload
    battle_log: list[BattleLogEntry] = Field(default_factory=list, alias="battleLog")
    resources: ResourcesSnapshot = Field(default_factory=ResourcesSnapshot)
    meta_scores: dict[int, float] = Field(default_factory=dict, alias="metaScores")
    target_trophies: int | None = Field(default=None, ge=100, alias="targetTrophies")


class PushPredictRequest(CamelModel):
    player: PlayerPayload
    target_trophies: int | None = Field(default=None, ge=100, alias="targetTrophies")
    recent_win_rate: float | None = Field(default=None, ge=0.0, le=100.0, alias="recentWinRate")
    iterations: int = Field(default=1000, ge=200, le=5000)


class ExecutiveAIBrief(CamelModel):
    """Hyper-dense, verified numerical brief strictly capped under ~900 tokens."""

    player_tag: str = Field(alias="playerTag")
    trophies: int
    highest_trophies: int = Field(alias="highestTrophies")
    tilt_status: str = Field(alias="tiltStatus")
    tilt_score: float = Field(alias="tiltScore")
    recent_win_rate: float = Field(alias="recentWinRate")
    streak: int
    best_mode: str = Field(alias="bestMode")
    worst_mode: str = Field(alias="worstMode")
    top_nemesis: list[str] = Field(alias="topNemesis")
    top_counters: list[str] = Field(alias="topCounters")
    top_roi_actions: list[str] = Field(alias="topRoiActions")
    push_summary: str = Field(alias="pushSummary")
    vault_line: str = Field(alias="vaultLine")
    estimated_tokens: int = Field(alias="estimatedTokens")
    brief_text: str = Field(alias="briefText")
