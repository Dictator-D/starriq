use crate::models::{BrawlerStat, UpgradeRecommendation};
use std::collections::HashMap;

// Cumulative Coins & Power Points required to reach each power level from Power 1.
const COINS_TABLE: [u32; 12] = [
    0, 0, 20, 55, 130, 270, 560, 1040, 1840, 3090, 4965, 7765,
];
const PP_TABLE: [u32; 12] = [
    0, 0, 20, 50, 100, 180, 310, 520, 860, 1410, 2300, 3740,
];

pub fn cost_to_power_11(current_power: u8) -> (u32, u32) {
    let clamped = (current_power as usize).clamp(1, 11);
    let coins = COINS_TABLE[11].saturating_sub(COINS_TABLE[clamped]);
    let pp = PP_TABLE[11].saturating_sub(PP_TABLE[clamped]);
    (coins, pp)
}

/// Filters non-Power-11 brawlers, calculates exact Coins & Power Points required
/// to hit Power 11, weights by meta win rate, hypercharge availability, trophy
/// investment, and proximity to Power 11, and returns the top 10 upgrade targets.
pub fn rank_upgrade_priorities(
    brawlers: &[BrawlerStat],
    meta_scores: &HashMap<u32, f32>,
    budget_coins: u32,
    budget_pp: u32,
) -> Vec<UpgradeRecommendation> {
    let mut ranked: Vec<UpgradeRecommendation> = brawlers
        .iter()
        .filter(|b| b.power < 11)
        .map(|b| {
            let (coins_needed, pp_needed) = cost_to_power_11(b.power);
            let meta_win_rate = meta_scores
                .get(&b.id)
                .copied()
                .filter(|v| v.is_finite() && *v > 0.0)
                .unwrap_or_else(|| {
                    if b.meta_win_rate.is_finite() && b.meta_win_rate > 0.0 {
                        b.meta_win_rate
                    } else {
                        50.5
                    }
                });

            // Normalize meta strength roughly from 44% -> 58% win rate into 0..1
            let meta_norm = ((meta_win_rate - 44.0) / 14.0).clamp(0.15, 1.0);
            // Closer to Power 11 means lower marginal cost and faster Ranked readiness
            let proximity = 1.0 - (coins_needed as f32 / COINS_TABLE[11] as f32).clamp(0.0, 1.0);
            // High trophy usage indicates player comfort/main status
            let trophy_signal = (b.trophies as f32 / 1000.0).clamp(0.05, 1.0);
            // Bonus for owning a Hypercharge waiting to be unlocked at Power 11
            let hc_bonus = if b.has_hypercharge { 18.0 } else { 0.0 };
            let sp_bonus = if b.star_powers_owned > 0 && b.power >= 9 { 6.0 } else { 0.0 };

            let raw_score = (meta_norm * 42.0)
                + (proximity * 24.0)
                + (trophy_signal * 18.0)
                + hc_bonus
                + sp_bonus;
            let priority_score = (raw_score.clamp(0.0, 100.0) * 10.0).round() / 10.0;

            let affordable_now = coins_needed <= budget_coins && pp_needed <= budget_pp;

            let reason_code = if b.has_hypercharge && b.power == 10 {
                "HC_READY_ONE_STEP"
            } else if b.has_hypercharge {
                "HYPERCHARGE_VALUE"
            } else if meta_win_rate >= 53.5 && b.power >= 9 {
                "META_RANKED_PRIORITY"
            } else if b.power == 10 {
                "LOW_COST_FINISHER"
            } else if b.trophies >= 700 {
                "HIGH_COMFORT_MAIN"
            } else if meta_win_rate >= 52.5 {
                "STRONG_META_PICK"
            } else {
                "ROSTER_DEPTH"
            };

            UpgradeRecommendation {
                id: b.id,
                name: b.name.clone(),
                current_power: b.power,
                trophies: b.trophies,
                coins_needed,
                pp_needed,
                meta_weight: (meta_win_rate * 10.0).round() / 10.0,
                priority_score,
                affordable_now,
                reason_code: reason_code.to_string(),
            }
        })
        .collect();

    ranked.sort_by(|a, b| {
        b.priority_score
            .partial_cmp(&a.priority_score)
            .unwrap_or(std::cmp::Ordering::Equal)
            .then_with(|| a.coins_needed.cmp(&b.coins_needed))
    });
    ranked.truncate(10);
    ranked
}
