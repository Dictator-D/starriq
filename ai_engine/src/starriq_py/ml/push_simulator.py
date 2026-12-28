"""Fast vectorized NumPy Monte Carlo Trophy Push simulator (<25ms for 1,000 runs)."""

from __future__ import annotations

import time

import numpy as np

from starriq_py.schemas.analytics import (
    HighVelocityBrawler,
    PlayerPayload,
    TrophyPushForecast,
)

AVERAGE_MATCH_MINUTES = 2.75


def _bracket_trophy_deltas(avg_trophies: float) -> tuple[int, int]:
    """Return typical (win_gain, loss_penalty) for a brawler trophy bracket."""
    if avg_trophies < 300:
        return 8, 3
    if avg_trophies < 500:
        return 8, 5
    if avg_trophies < 750:
        return 8, 6
    if avg_trophies < 950:
        return 8, 7
    if avg_trophies < 1050:
        return 7, 8
    return 6, 10


def _pick_default_target(current: int) -> int:
    for landmark in (25_000, 50_000, 75_000, 85_000, 90_000, 100_000, 110_000):
        if landmark > current:
            return landmark
    return ((current // 5_000) + 1) * 5_000


def _rank_high_velocity_brawlers(
    player: PlayerPayload,
    cdn_base: str = "https://cdn.brawlify.com",
) -> list[HighVelocityBrawler]:
    cdn = cdn_base.rstrip("/")
    candidates: list[HighVelocityBrawler] = []
    for b in player.brawlers:
        if b.power < 8 or b.trophies >= 1050:
            continue
        gain, loss = _bracket_trophy_deltas(float(b.trophies))
        power_bonus = (b.power - 8) * 0.032
        hc_bonus = 0.035 if b.has_hypercharge else 0.0
        meta_adj = (b.meta_win_rate - 50.0) * 0.009
        p_win = float(np.clip(0.54 + power_bonus + hc_bonus + meta_adj, 0.42, 0.82))
        expected_gain = (p_win * gain) - ((1.0 - p_win) * loss) + (0.65 if p_win > 0.58 else 0.15)
        bracket_room = float(np.clip((1000 - b.trophies) / 500.0, 0.1, 1.0))
        velocity = float(np.clip((expected_gain * 14.0) + (bracket_room * 22.0), 5.0, 99.5))
        candidates.append(
            HighVelocityBrawler(
                id=b.id,
                name=b.name,
                power=b.power,
                trophies=b.trophies,
                expectedGainPerMatch=round(float(expected_gain), 2),
                velocityScore=round(velocity, 1),
                portraitUrl=f"{cdn}/brawlers/borderless/{b.id}.png",
            )
        )

    candidates.sort(key=lambda c: c.velocity_score, reverse=True)
    return candidates[:6]


def simulate_trophy_push(
    player: PlayerPayload,
    target_trophies: int | None = None,
    recent_win_rate_pct: float | None = None,
    iterations: int = 1000,
    seed: int = 42,
    cdn_base: str = "https://cdn.brawlify.com",
) -> TrophyPushForecast:
    """Run vectorized NumPy Monte Carlo simulation modeling win streaks & bracket deltas."""
    started = time.perf_counter()
    current = player.trophies
    target = (
        target_trophies
        if (target_trophies and target_trophies > current)
        else _pick_default_target(current)
    )
    remaining = max(0, target - current)

    velocity_list = _rank_high_velocity_brawlers(player, cdn_base=cdn_base)
    if velocity_list:
        avg_push_bracket = float(np.mean([b.trophies for b in velocity_list[:4]]))
        p11_ratio = sum(1 for b in velocity_list[:4] if b.power >= 11) / min(len(velocity_list), 4)
    else:
        avg_push_bracket = 750.0
        p11_ratio = 0.5

    win_gain, loss_penalty = _bracket_trophy_deltas(avg_push_bracket)

    # Blend player's recent Battle Log WR with bracket-expected WR (Bayesian shrinkage).
    base_p = 0.56 + (p11_ratio * 0.08)
    if recent_win_rate_pct is not None and recent_win_rate_pct > 0:
        p_win = float(np.clip((recent_win_rate_pct / 100.0) * 0.45 + base_p * 0.55, 0.44, 0.80))
    else:
        p_win = float(np.clip(base_p, 0.48, 0.78))

    if remaining == 0:
        return TrophyPushForecast(
            currentTrophies=current,
            targetTrophies=target,
            trophiesRemaining=0,
            iterations=iterations,
            p25Matches=0,
            p50Matches=0,
            p75Matches=0,
            estimatedHoursP50=0.0,
            effectiveWinRate=round(p_win * 100.0, 1),
            runtimeMs=round((time.perf_counter() - started) * 1000.0, 2),
            topVelocityBrawlers=velocity_list,
        )

    rng = np.random.default_rng(seed)
    # Vectorized step simulation across all `iterations` simultaneously
    trophies_acc = np.zeros(iterations, dtype=np.int32)
    streaks = np.zeros(iterations, dtype=np.int16)
    matches_needed = np.full(iterations, -1, dtype=np.int32)
    max_matches = max(1200, int(remaining * 2.2))

    # Pre-generate random draws in chunks to stay fast & memory-light
    chunk = 64
    played = 0
    while played < max_matches and np.any(matches_needed < 0):
        steps = min(chunk, max_matches - played)
        outcomes = rng.random((steps, iterations)) < p_win
        for s in range(steps):
            played += 1
            active = matches_needed < 0
            if not np.any(active):
                break
            won = outcomes[s] & active
            lost = (~outcomes[s]) & active

            # Win streak bonus (+1 after 2 consecutive wins, capped at +5)
            streaks = np.where(won, np.minimum(streaks + 1, 6), np.where(lost, 0, streaks))
            bonus = np.where(won & (streaks >= 2), np.minimum(streaks - 1, 5), 0)

            trophies_acc = np.where(won, trophies_acc + win_gain + bonus, trophies_acc)
            trophies_acc = np.where(lost, trophies_acc - loss_penalty, trophies_acc)

            just_finished = active & (trophies_acc >= remaining)
            matches_needed = np.where(just_finished, played, matches_needed)

    matches_needed = np.where(matches_needed < 0, max_matches, matches_needed)
    p25, p50, p75 = np.percentile(matches_needed, [25, 50, 75])
    elapsed_ms = (time.perf_counter() - started) * 1000.0

    return TrophyPushForecast(
        currentTrophies=current,
        targetTrophies=target,
        trophiesRemaining=remaining,
        iterations=iterations,
        p25Matches=int(round(float(p25))),
        p50Matches=int(round(float(p50))),
        p75Matches=int(round(float(p75))),
        estimatedHoursP50=round((float(p50) * AVERAGE_MATCH_MINUTES) / 60.0, 1),
        effectiveWinRate=round(p_win * 100.0, 1),
        runtimeMs=round(elapsed_ms, 2),
        topVelocityBrawlers=velocity_list,
    )
