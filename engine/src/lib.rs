pub mod milestone_math;
pub mod models;
pub mod power_index;
pub mod upgrade_optimizer;

use crate::milestone_math::project_trophy_milestones;
use crate::models::{FullAnalysisReport, FullAnalysisRequest};
use crate::power_index::calculate_account_power_index;
use crate::upgrade_optimizer::rank_upgrade_priorities;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

/// Shared zero-panic analysis pipeline executed by Rust unit tests, C-FFI (Android), and WASM (Workers).
pub fn analyze_full_json(input_json: &str) -> Result<String, String> {
    let req: FullAnalysisRequest = serde_json::from_str(input_json)
        .map_err(|e| format!("Invalid analysis JSON payload: {e}"))?;

    let power_index = calculate_account_power_index(&req.player);
    let upgrade_priorities = rank_upgrade_priorities(
        &req.player.brawlers,
        &req.meta_scores,
        req.budget_coins,
        req.budget_pp,
    );
    let milestones = project_trophy_milestones(&req.player);

    let report = FullAnalysisReport {
        power_index,
        upgrade_priorities,
        milestones,
    };

    serde_json::to_string(&report).map_err(|e| format!("Serialization failed: {e}"))
}

/// C-FFI entrypoint for Flutter `dart:ffi` / Android `.so` library.
/// Caller must release the returned pointer using `starriq_free_string`.
#[no_mangle]
pub unsafe extern "C" fn starriq_analyze_account(input_ptr: *const c_char) -> *mut c_char {
    if input_ptr.is_null() {
        return CString::new("{\"error\":\"null_input\"}")
            .map(CString::into_raw)
            .unwrap_or(std::ptr::null_mut());
    }
    let input = match CStr::from_ptr(input_ptr).to_str() {
        Ok(s) => s,
        Err(_) => {
            return CString::new("{\"error\":\"invalid_utf8\"}")
                .map(CString::into_raw)
                .unwrap_or(std::ptr::null_mut());
        }
    };

    let output = match analyze_full_json(input) {
        Ok(json) => json,
        Err(err) => serde_json::json!({ "error": err }).to_string(),
    };

    CString::new(output)
        .map(CString::into_raw)
        .unwrap_or(std::ptr::null_mut())
}

/// Frees strings allocated by `starriq_analyze_account`.
#[no_mangle]
pub unsafe extern "C" fn starriq_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        drop(CString::from_raw(ptr));
    }
}

#[cfg(feature = "wasm")]
use wasm_bindgen::prelude::*;

#[cfg(feature = "wasm")]
#[wasm_bindgen]
pub fn analyze_account_wasm(input_json: &str) -> String {
    analyze_full_json(input_json).unwrap_or_else(|e| serde_json::json!({ "error": e }).to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::models::{BrawlerStat, PlayerSnapshot};
    use std::collections::HashMap;

    fn sample_player() -> PlayerSnapshot {
        PlayerSnapshot {
            tag: "#STARRIQ82".to_string(),
            name: "Hossein".to_string(),
            trophies: 82_334,
            highest_trophies: 84_110,
            three_vs_three_victories: 14_200,
            solo_victories: 1_950,
            duo_victories: 2_400,
            ranked_elo: 8_120,
            total_brawlers_in_game: 109,
            brawlers: vec![
                BrawlerStat {
                    id: 16000085,
                    name: "Kenji".to_string(),
                    power: 11,
                    rank: 50,
                    trophies: 1_042,
                    highest_trophies: 1_105,
                    has_hypercharge: true,
                    star_powers_owned: 2,
                    gadgets_owned: 2,
                    gears_owned: 2,
                    meta_win_rate: 53.8,
                    class_name: "Assassin".to_string(),
                },
                BrawlerStat {
                    id: 16000080,
                    name: "Draco".to_string(),
                    power: 10,
                    rank: 38,
                    trophies: 710,
                    highest_trophies: 740,
                    has_hypercharge: true,
                    star_powers_owned: 1,
                    gadgets_owned: 2,
                    gears_owned: 1,
                    meta_win_rate: 54.0,
                    class_name: "Tank".to_string(),
                },
                BrawlerStat {
                    id: 16000079,
                    name: "Angelo".to_string(),
                    power: 9,
                    rank: 32,
                    trophies: 540,
                    highest_trophies: 580,
                    has_hypercharge: false,
                    star_powers_owned: 1,
                    gadgets_owned: 1,
                    gears_owned: 0,
                    meta_win_rate: 53.9,
                    class_name: "Marksman".to_string(),
                },
                BrawlerStat {
                    id: 16000014,
                    name: "Bo".to_string(),
                    power: 11,
                    rank: 35,
                    trophies: 640,
                    highest_trophies: 810,
                    has_hypercharge: false,
                    star_powers_owned: 2,
                    gadgets_owned: 2,
                    gears_owned: 2,
                    meta_win_rate: 54.5,
                    class_name: "Controller".to_string(),
                },
            ],
        }
    }

    #[test]
    fn power_index_is_bounded_and_weighted() {
        let report = calculate_account_power_index(&sample_player());
        assert!(report.overall_score > 0.0 && report.overall_score <= 100.0);
        assert_eq!(report.power11_count, 2);
        assert_eq!(report.hypercharge_count, 2);
        assert!(report.competitive_mastery > 70.0);
    }

    #[test]
    fn upgrade_priorities_put_hypercharge_power10_first() {
        let player = sample_player();
        let mut meta = HashMap::new();
        meta.insert(16000080, 54.5);
        meta.insert(16000079, 53.9);

        let ranked = rank_upgrade_priorities(&player.brawlers, &meta, 5_000, 2_000);
        assert_eq!(ranked.len(), 2);
        assert_eq!(ranked[0].name, "Draco");
        assert_eq!(ranked[0].reason_code, "HC_READY_ONE_STEP");
        assert!(ranked[0].affordable_now);
        assert_eq!(ranked[0].coins_needed, 2800);
        assert_eq!(ranked[0].pp_needed, 1440);
    }

    #[test]
    fn upgrade_priorities_prefer_level10_main_over_level7_meta() {
        let brawlers = vec![
            BrawlerStat {
                id: 1,
                name: "MetaLow".to_string(),
                power: 7,
                rank: 15,
                trophies: 210,
                highest_trophies: 210,
                has_hypercharge: false,
                star_powers_owned: 0,
                gadgets_owned: 1,
                gears_owned: 0,
                meta_win_rate: 58.0,
                class_name: "Marksman".to_string(),
            },
            BrawlerStat {
                id: 2,
                name: "MainAlmostMax".to_string(),
                power: 10,
                rank: 42,
                trophies: 880,
                highest_trophies: 910,
                has_hypercharge: false,
                star_powers_owned: 2,
                gadgets_owned: 2,
                gears_owned: 2,
                meta_win_rate: 50.5,
                class_name: "Tank".to_string(),
            },
        ];
        let ranked = rank_upgrade_priorities(&brawlers, &HashMap::new(), 10_000, 5_000);
        assert_eq!(ranked[0].name, "MainAlmostMax");
        assert!(ranked[0].priority_score > ranked[1].priority_score);
    }

    #[test]
    fn milestone_projection_detects_easy_push_and_100k() {
        let proj = project_trophy_milestones(&sample_player());
        assert_eq!(proj.next_reward_tier.target_trophies, 85_000);
        assert_eq!(proj.next_reward_tier.remaining, 2_666);
        assert!(proj.major_landmarks.iter().any(|g| g.target_trophies == 100_000));
        assert!(!proj.easy_push_brawlers.is_empty());
        assert_eq!(proj.easy_push_brawlers[0].name, "Bo");
    }

    #[test]
    fn full_json_roundtrip_works_without_panic() {
        let req = FullAnalysisRequest {
            player: sample_player(),
            meta_scores: HashMap::new(),
            budget_coins: 6_000,
            budget_pp: 3_000,
        };
        let input = serde_json::to_string(&req).unwrap();
        let out = analyze_full_json(&input).unwrap();
        let parsed: FullAnalysisReport = serde_json::from_str(&out).unwrap();
        assert_eq!(parsed.milestones.next_reward_tier.remaining, 2_666);
    }
}
