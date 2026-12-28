use crate::models::{PlayerSnapshot, PowerIndexReport};

fn clamp_score(value: f32) -> f32 {
    if !value.is_finite() {
        return 0.0;
    }
    value.clamp(0.0, 100.0)
}

fn round_one(value: f32) -> f32 {
    (clamp_score(value) * 10.0).round() / 10.0
}

fn grade_for_score(score: f32) -> &'static str {
    if score >= 92.0 {
        "S+"
    } else if score >= 84.0 {
        "S"
    } else if score >= 75.0 {
        "A+"
    } else if score >= 65.0 {
        "A"
    } else if score >= 52.0 {
        "B"
    } else if score >= 38.0 {
        "C"
    } else {
        "D"
    }
}

/// Computes an objective 0.0 - 100.0 Account Power Index broken down into 4 weighted pillars:
/// - `maxed_depth` (35%): Power 11 share + Hypercharge coverage + gadget/star power readiness
/// - `trophy_efficiency` (25%): trophies earned relative to each brawler's power ceiling
/// - `competitive_mastery` (25%): 3v3 vs Showdown win mix + Ranked ELO curve
/// - `collection_completeness` (15%): owned brawlers relative to full live game roster
pub fn calculate_account_power_index(player: &PlayerSnapshot) -> PowerIndexReport {
    let owned = player.brawlers.len() as f32;
    let total_roster = player.total_brawlers_in_game.max(1) as f32;

    if player.brawlers.is_empty() {
        return PowerIndexReport {
            overall_score: 0.0,
            maxed_depth: 0.0,
            trophy_efficiency: 0.0,
            competitive_mastery: 0.0,
            collection_completeness: 0.0,
            power11_count: 0,
            hypercharge_count: 0,
            grade: "D".to_string(),
        };
    }

    let power11_count = player.brawlers.iter().filter(|b| b.power >= 11).count() as u32;
    let hypercharge_count = player.brawlers.iter().filter(|b| b.has_hypercharge).count() as u32;

    // 1. Maxed depth (0-100)
    let p11_ratio = (power11_count as f32) / owned;
    let hc_ratio = (hypercharge_count as f32) / owned;
    let gear_sp_readiness: f32 = player
        .brawlers
        .iter()
        .map(|b| {
            let sp = (b.star_powers_owned.min(2) as f32) / 2.0;
            let gd = (b.gadgets_owned.min(2) as f32) / 2.0;
            let gr = (b.gears_owned.min(2) as f32) / 2.0;
            (sp * 0.4) + (gd * 0.35) + (gr * 0.25)
        })
        .sum::<f32>()
        / owned;

    let maxed_depth = round_one(
        (p11_ratio * 55.0) + (hc_ratio * 25.0) + (gear_sp_readiness * 20.0),
    );

    // 2. Trophy efficiency (0-100)
    // Expected healthy trophy baseline scales smoothly with brawler power level.
    let efficiency_sum: f32 = player
        .brawlers
        .iter()
        .map(|b| {
            let expected = match b.power {
                11 => 950.0,
                10 => 780.0,
                9 => 650.0,
                8 => 520.0,
                7 => 400.0,
                _ => 220.0,
            };
            (b.trophies as f32 / expected).clamp(0.0, 1.25) / 1.25
        })
        .sum();
    let trophy_efficiency = round_one((efficiency_sum / owned) * 100.0);

    // 3. Competitive mastery (0-100)
    let total_wins = (player.three_vs_three_victories as f64)
        + (player.solo_victories as f64)
        + (player.duo_victories as f64);
    let mode_ratio_score = if total_wins > 0.0 {
        let ratio_3v3 = (player.three_vs_three_victories as f64 / total_wins) as f32;
        // High-level competitive players typically hold 55%+ of wins in 3v3
        (ratio_3v3 / 0.72).clamp(0.0, 1.0) * 100.0
    } else {
        0.0
    };
    let volume_score = ((total_wins as f32) / 18_000.0).clamp(0.0, 1.0) * 100.0;
    let elo_score = ((player.ranked_elo as f32) / 9_000.0).clamp(0.0, 1.0) * 100.0;
    let competitive_mastery = round_one(
        (mode_ratio_score * 0.35) + (volume_score * 0.25) + (elo_score * 0.40),
    );

    // 4. Collection completeness (0-100)
    let collection_completeness = round_one((owned / total_roster) * 100.0);

    // Weighted overall score
    let overall_score = round_one(
        (maxed_depth * 0.35)
            + (trophy_efficiency * 0.25)
            + (competitive_mastery * 0.25)
            + (collection_completeness * 0.15),
    );

    PowerIndexReport {
        overall_score,
        maxed_depth,
        trophy_efficiency,
        competitive_mastery,
        collection_completeness,
        power11_count,
        hypercharge_count,
        grade: grade_for_score(overall_score).to_string(),
    }
}
