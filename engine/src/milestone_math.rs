use crate::models::{EasyPushCandidate, LandmarkGoal, MilestoneProjection, PlayerSnapshot};

const TROPHY_ROAD_STEP: u32 = 5_000;

fn reward_hint_for_tier(target: u32) -> String {
    match target {
        100_000 => "Prestige Legendary Starr Drop".to_string(),
        90_000 | 80_000 | 70_000 => "Hypercharge / Legendary Drop".to_string(),
        t if t % 10_000 == 0 => "Mythic / Legendary Starr Drop".to_string(),
        _ => "Credits & Upgrade Coins".to_string(),
    }
}

fn build_landmark(current: u32, target: u32) -> LandmarkGoal {
    let remaining = target.saturating_sub(current);
    let progress_percent = if target == 0 {
        100.0
    } else {
        (((current as f32 / target as f32) * 100.0).clamp(0.0, 100.0) * 10.0).round() / 10.0
    };
    LandmarkGoal {
        target_trophies: target,
        remaining,
        progress_percent,
        reward_hint: reward_hint_for_tier(target),
    }
}

/// Projects next Trophy Road milestone, major landmarks (e.g., 85k, 90k, 100k),
/// and identifies the top 8 "Easy Push" brawlers with high Power Level (>= 9)
/// sitting significantly below the account average trophy count.
pub fn project_trophy_milestones(player: &PlayerSnapshot) -> MilestoneProjection {
    let current = player.trophies;
    let next_step_target = ((current / TROPHY_ROAD_STEP) + 1) * TROPHY_ROAD_STEP;
    let prev_step_floor = (current / TROPHY_ROAD_STEP) * TROPHY_ROAD_STEP;
    let step_span = (next_step_target.saturating_sub(prev_step_floor)).max(1);
    let step_progress =
        (((current.saturating_sub(prev_step_floor) as f32 / step_span as f32) * 100.0)
            .clamp(0.0, 100.0)
            * 10.0)
            .round()
            / 10.0;

    let next_reward_tier = LandmarkGoal {
        target_trophies: next_step_target,
        remaining: next_step_target.saturating_sub(current),
        progress_percent: step_progress,
        reward_hint: reward_hint_for_tier(next_step_target),
    };

    let candidate_landmarks: [u32; 7] = [25_000, 50_000, 75_000, 85_000, 90_000, 100_000, 110_000];
    let mut major_landmarks: Vec<LandmarkGoal> = candidate_landmarks
        .iter()
        .copied()
        .filter(|target| *target > current)
        .take(3)
        .map(|target| build_landmark(current, target))
        .collect();

    if major_landmarks.is_empty() {
        let extended = ((current / 10_000) + 1) * 10_000;
        major_landmarks.push(build_landmark(current, extended));
    }

    let avg_trophies = if player.brawlers.is_empty() {
        0
    } else {
        let sum: u64 = player.brawlers.iter().map(|b| b.trophies as u64).sum();
        (sum / player.brawlers.len() as u64) as u32
    };

    let mut easy_push_brawlers: Vec<EasyPushCandidate> = player
        .brawlers
        .iter()
        .filter(|b| b.power >= 9 && b.trophies < 1_000)
        .filter_map(|b| {
            // Aim for the higher of account average or power-level comfort target (capped at 1000).
            let power_floor = match b.power {
                11 => 950,
                10 => 820,
                _ => 700,
            };
            let target = avg_trophies.max(power_floor).min(1_000);
            if target <= b.trophies {
                return None;
            }
            let raw_gap = target - b.trophies;
            let hc_multiplier = if b.has_hypercharge { 1.15 } else { 1.0 };
            let adjusted_gain = ((raw_gap as f32) * hc_multiplier).round() as u32;
            let difficulty_label = if b.power >= 11 && b.trophies < 750 {
                "TRIVIAL"
            } else if b.power >= 10 && b.trophies < 800 {
                "EASY"
            } else {
                "MODERATE"
            };
            Some(EasyPushCandidate {
                id: b.id,
                name: b.name.clone(),
                power: b.power,
                trophies: b.trophies,
                account_average_trophies: avg_trophies,
                gain_potential: adjusted_gain.min(600),
                difficulty_label: difficulty_label.to_string(),
            })
        })
        .collect();

    easy_push_brawlers.sort_by(|a, b| {
        b.power
            .cmp(&a.power)
            .then_with(|| b.gain_potential.cmp(&a.gain_potential))
            .then_with(|| a.trophies.cmp(&b.trophies))
    });
    easy_push_brawlers.truncate(8);

    MilestoneProjection {
        current_trophies: current,
        highest_trophies: player.highest_trophies,
        next_reward_tier,
        major_landmarks,
        easy_push_brawlers,
    }
}
