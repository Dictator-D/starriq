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
/// to hit Power 11, and weights proximity to Level 11 (heavily favoring L9/L10),
/// player trophy/comfort history, Ranked roster class-coverage gaps, Hypercharge
/// readiness, and moderate meta strength (never blindly recommending L7 meta picks).
pub fn rank_upgrade_priorities(
    brawlers: &[BrawlerStat],
    meta_scores: &HashMap<u32, f32>,
    budget_coins: u32,
    budget_pp: u32,
) -> Vec<UpgradeRecommendation> {
    // Track how many Level 11 brawlers already exist per class/role for Ranked coverage.
    let mut l11_by_class: HashMap<String, usize> = HashMap::new();
    for b in brawlers.iter().filter(|b| b.power >= 11) {
        *l11_by_class.entry(b.class_name.to_lowercase()).or_insert(0) += 1;
    }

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

            // 1. Proximity to Level 11 (dominant driver: max 36 pts)
            let proximity_pts = match b.power {
                10 => 36.0,
                9 => 27.0,
                8 => 16.0,
                7 => 7.0,
                6 => 4.0,
                _ => 2.0,
            };
            // 2. Player investment / comfort / trophies (max 24 pts)
            let trophy_signal = (b.trophies as f32 / 1000.0).clamp(0.05, 1.15);
            let peak_signal = (b.highest_trophies as f32 / 1000.0).clamp(0.05, 1.15);
            let history_pts = ((trophy_signal * 0.65) + (peak_signal * 0.35)).clamp(0.05, 1.0) * 24.0;
            // 3. Moderate meta strength (max 18 pts — no longer overwhelms Level 7 vs Level 10!)
            let meta_norm = ((meta_win_rate - 45.0) / 13.0).clamp(0.1, 1.0);
            let meta_pts = meta_norm * 18.0;
            // 4. Ranked roster role coverage deficit (max 10 pts)
            let role_l11 = l11_by_class
                .get(&b.class_name.to_lowercase())
                .copied()
                .unwrap_or(0);
            let coverage_pts = match role_l11 {
                0 => 10.0,
                1 => 7.0,
                2 => 4.0,
                _ => 1.5,
            };
            // 5. Ready-to-activate Hypercharge & Star Power bonuses
            let hc_bonus = if b.has_hypercharge {
                if b.power >= 9 { 12.0 } else { 7.0 }
            } else {
                0.0
            };
            let sp_bonus = if b.star_powers_owned > 0 && b.power >= 9 { 5.0 } else { 0.0 };

            let raw_score = proximity_pts + history_pts + meta_pts + coverage_pts + hc_bonus + sp_bonus;
            let priority_score = (raw_score.clamp(0.0, 100.0) * 10.0).round() / 10.0;

            let affordable_now = coins_needed <= budget_coins && pp_needed <= budget_pp;

            let reason_code = if b.has_hypercharge && b.power == 10 {
                "HC_READY_ONE_STEP"
            } else if b.power == 10 && b.trophies >= 550 {
                "LOW_COST_FINISHER"
            } else if role_l11 <= 1 && b.power >= 9 {
                "RANKED_COVERAGE_GAP"
            } else if b.has_hypercharge && b.power >= 9 {
                "HYPERCHARGE_VALUE"
            } else if meta_win_rate >= 53.5 && b.power >= 9 {
                "META_RANKED_PRIORITY"
            } else if b.trophies >= 700 {
                "HIGH_COMFORT_MAIN"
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
