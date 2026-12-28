"""Deep Battle Log behavioral psychology, mode mastery, and Nemesis detection engine."""

from __future__ import annotations

from collections import defaultdict
from typing import Literal

import numpy as np

from starriq_py.ml.bayesian_meta import wilson_lower_bound
from starriq_py.ml.synergy_matrix import recommend_counters_from_roster
from starriq_py.schemas.analytics import (
    BattleLogEntry,
    BattlePsychology,
    BrawlerSnapshot,
    ModeMasteryItem,
    NemesisItem,
)

# Fallback class map for common enemy brawlers if not present in the player's roster.
_FALLBACK_CLASS_BY_ID: dict[int, str] = {
    16000085: "Assassin",
    16000102: "Controller",
    16000079: "Marksman",
    16000080: "Tank",
    16000087: "Artillery",
    16000078: "Assassin",
    16000011: "Assassin",
    16000015: "Marksman",
    16000038: "Damage Dealer",
    16000009: "Artillery",
    16000110: "Damage Dealer",
    16000109: "Controller",
    16000107: "Assassin",
    16000012: "Assassin",
    16000023: "Assassin",
}


def _tilt_status(score: float) -> Literal["LOCKED_IN", "STABLE", "TILT_WARNING", "HIGH_TILT"]:
    if score < 22.0:
        return "LOCKED_IN"
    if score < 48.0:
        return "STABLE"
    if score < 72.0:
        return "TILT_WARNING"
    return "HIGH_TILT"


def analyze_battle_psychology(
    battles: list[BattleLogEntry],
    player_tag: str,
) -> BattlePsychology:
    """Compute streak momentum, recency-weighted Tilt Risk Score (0-100), and Star Player ratio."""
    if not battles:
        return BattlePsychology(
            matchesAnalyzed=0,
            recentWinRate=0.0,
            currentStreak=0,
            tiltRiskScore=0.0,
            tiltStatus="STABLE",
            starPlayerRate=0.0,
            clutchWinRate=0.0,
            netTrophiesRecent=0,
        )

    ordered = battles[:25]  # Most recent first
    n = len(ordered)
    wins = sum(1 for m in ordered if m.result == "victory")
    recent_wr = round((wins / n) * 100.0, 1)

    # Current streak (positive = win streak, negative = loss streak)
    streak = 0
    first_res = ordered[0].result
    if first_res in ("victory", "defeat"):
        step = 1 if first_res == "victory" else -1
        for m in ordered:
            if m.result == first_res:
                streak += step
            else:
                break

    clean_tag = player_tag.upper().lstrip("#")
    star_players = sum(
        1
        for m in ordered
        if m.star_player_tag and m.star_player_tag.upper().lstrip("#") == clean_tag
    )
    star_rate = round((star_players / n) * 100.0, 1)

    # Clutch wins: victories lasting >= 115s or high rank in showdown
    clutch_wins = sum(
        1
        for m in ordered
        if m.result == "victory"
        and (m.duration_seconds >= 115 or (m.rank is not None and m.rank == 1))
    )
    clutch_rate = round((clutch_wins / max(wins, 1)) * 100.0, 1) if wins > 0 else 0.0
    net_trophies = sum(m.trophy_change for m in ordered)

    # Recency-weighted loss pressure (exponential decay favoring latest matches)
    decay_weights = np.exp(-0.18 * np.arange(n, dtype=np.float64))
    loss_indicators = np.array(
        [1.0 if m.result == "defeat" else 0.0 for m in ordered],
        dtype=np.float64,
    )
    recent_loss_pressure = float(np.sum(decay_weights * loss_indicators) / np.sum(decay_weights))

    # Component tilt scoring:
    loss_streak_penalty = min(abs(min(streak, 0)) * 12.5, 48.0)
    win_streak_relief = min(max(streak, 0) * 6.5, 22.0)
    trophy_bleed = min(max(-net_trophies, 0) * 0.75, 28.0)
    short_losses = sum(1 for m in ordered[:8] if m.result == "defeat" and m.duration_seconds < 70)
    stomp_penalty = min(short_losses * 5.5, 16.0)

    raw_tilt = (
        (recent_loss_pressure * 42.0)
        + loss_streak_penalty
        + trophy_bleed
        + stomp_penalty
        - win_streak_relief
    )
    tilt_score = round(float(np.clip(raw_tilt, 0.0, 100.0)), 1)

    return BattlePsychology(
        matchesAnalyzed=n,
        recentWinRate=recent_wr,
        currentStreak=streak,
        tiltRiskScore=tilt_score,
        tiltStatus=_tilt_status(tilt_score),
        starPlayerRate=star_rate,
        clutchWinRate=clutch_rate,
        netTrophiesRecent=net_trophies,
    )


def analyze_mode_mastery(battles: list[BattleLogEntry]) -> list[ModeMasteryItem]:
    """Aggregate game mode mastery with 95% Wilson confidence bounds and top brawler per mode."""
    by_mode: dict[str, list[BattleLogEntry]] = defaultdict(list)
    for b in battles:
        by_mode[b.mode].append(b)

    items: list[ModeMasteryItem] = []
    for mode, matches in by_mode.items():
        total = len(matches)
        wins = sum(1 for m in matches if m.result == "victory")
        wr = round((wins / total) * 100.0, 1)
        ci_low, ci_high = wilson_lower_bound(wins, total)

        brawler_stats: dict[str, list[int]] = defaultdict(lambda: [0, 0])
        for m in matches:
            name = m.user_brawler_name or "Unknown"
            brawler_stats[name][1] += 1
            if m.result == "victory":
                brawler_stats[name][0] += 1

        strongest = max(
            brawler_stats.items(),
            key=lambda kv: (kv[1][0] / max(kv[1][1], 1), kv[1][1]),
        )[0]

        # Mastery score balances conservative Wilson lower bound with match familiarity
        volume_bonus = min(total * 2.0, 18.0)
        mastery_score = round(float(np.clip((ci_low * 0.85) + volume_bonus, 0.0, 100.0)), 1)

        items.append(
            ModeMasteryItem(
                mode=mode,
                matches=total,
                wins=wins,
                winRate=wr,
                ciLow=ci_low,
                ciHigh=ci_high,
                strongestBrawler=strongest,
                masteryScore=mastery_score,
            )
        )

    items.sort(key=lambda i: (i.mastery_score, i.matches), reverse=True)
    return items


def analyze_nemesis_brawlers(
    battles: list[BattleLogEntry],
    user_roster: list[BrawlerSnapshot],
    cdn_base: str = "https://cdn.brawlify.com",
    top_k: int = 5,
) -> list[NemesisItem]:
    """Identify the top enemy brawlers defeating the user most often + Power 11 counters."""
    cdn = cdn_base.rstrip("/")
    roster_class = {b.id: b.class_name for b in user_roster}
    stats: dict[int, dict[str, object]] = {}

    for battle in battles:
        seen_in_match: set[int] = set()
        for enemy in battle.enemy_brawlers:
            eid = enemy.brawler_id
            if eid <= 0 or eid in seen_in_match:
                continue
            seen_in_match.add(eid)
            entry = stats.setdefault(
                eid,
                {"name": enemy.brawler_name or f"Brawler {eid}", "losses": 0, "encounters": 0},
            )
            entry["encounters"] = int(entry["encounters"]) + 1
            if battle.result == "defeat":
                entry["losses"] = int(entry["losses"]) + 1

    ranked: list[NemesisItem] = []
    for eid, info in stats.items():
        losses = int(info["losses"])
        encounters = int(info["encounters"])
        if losses == 0:
            continue
        loss_rate = round((losses / max(encounters, 1)) * 100.0, 1)
        enemy_name = str(info["name"])
        enemy_class = roster_class.get(eid) or _FALLBACK_CLASS_BY_ID.get(eid, "Damage Dealer")
        counters = recommend_counters_from_roster(
            enemy_class=enemy_class,
            enemy_name=enemy_name,
            roster=user_roster,
            cdn_base=cdn,
            top_k=3,
        )
        ranked.append(
            NemesisItem(
                brawlerId=eid,
                name=enemy_name,
                lossesAgainst=losses,
                encounters=encounters,
                lossRate=loss_rate,
                portraitUrl=f"{cdn}/brawlers/borderless/{eid}.png",
                recommendedCounters=counters,
            )
        )

    ranked.sort(key=lambda r: (r.losses_against, r.loss_rate, r.encounters), reverse=True)
    return ranked[:top_k]
