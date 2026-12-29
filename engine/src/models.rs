use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct BrawlerStat {
    pub id: u32,
    pub name: String,
    pub power: u8,
    pub rank: u16,
    pub trophies: u32,
    pub highest_trophies: u32,
    pub has_hypercharge: bool,
    pub star_powers_owned: u8,
    pub gadgets_owned: u8,
    pub gears_owned: u8,
    #[serde(default)]
    pub meta_win_rate: f32,
    #[serde(default)]
    pub class_name: String,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PlayerSnapshot {
    pub tag: String,
    pub name: String,
    pub trophies: u32,
    pub highest_trophies: u32,
    pub three_vs_three_victories: u32,
    pub solo_victories: u32,
    pub duo_victories: u32,
    #[serde(default)]
    pub ranked_elo: u32,
    #[serde(default = "default_total_brawlers")]
    pub total_brawlers_in_game: u32,
    pub brawlers: Vec<BrawlerStat>,
}

fn default_total_brawlers() -> u32 {
    109
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct PowerIndexReport {
    pub overall_score: f32,
    pub maxed_depth: f32,
    pub trophy_efficiency: f32,
    pub competitive_mastery: f32,
    pub collection_completeness: f32,
    pub power11_count: u32,
    pub hypercharge_count: u32,
    pub grade: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UpgradeRecommendation {
    pub id: u32,
    pub name: String,
    pub current_power: u8,
    pub trophies: u32,
    pub coins_needed: u32,
    pub pp_needed: u32,
    pub meta_weight: f32,
    pub priority_score: f32,
    pub affordable_now: bool,
    pub reason_code: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct EasyPushCandidate {
    pub id: u32,
    pub name: String,
    pub power: u8,
    pub trophies: u32,
    pub account_average_trophies: u32,
    pub gain_potential: u32,
    pub difficulty_label: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LandmarkGoal {
    pub target_trophies: u32,
    pub remaining: u32,
    pub progress_percent: f32,
    pub reward_hint: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct MilestoneProjection {
    pub current_trophies: u32,
    pub highest_trophies: u32,
    pub next_reward_tier: LandmarkGoal,
    pub major_landmarks: Vec<LandmarkGoal>,
    pub easy_push_brawlers: Vec<EasyPushCandidate>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct FullAnalysisRequest {
    pub player: PlayerSnapshot,
    #[serde(default)]
    pub meta_scores: HashMap<u32, f32>,
    #[serde(default)]
    pub budget_coins: u32,
    #[serde(default)]
    pub budget_pp: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FullAnalysisReport {
    pub power_index: PowerIndexReport,
    pub upgrade_priorities: Vec<UpgradeRecommendation>,
    pub milestones: MilestoneProjection,
}
