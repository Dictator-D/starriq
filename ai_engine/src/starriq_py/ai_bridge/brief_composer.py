"""Compresses raw Player + BattleLog + ML outputs into a token-capped ExecutiveAIBrief (<900 tokens)."""

from __future__ import annotations

from starriq_py.schemas.analytics import (
    DeepAccountIntelligence,
    ExecutiveAIBrief,
    PlayerPayload,
    ResourcesSnapshot,
    TrophyPushForecast,
)

MAX_BRIEF_CHARS = 3000  # ~750-850 tokens across English/Persian mixes


def estimate_tokens(text: str) -> int:
    # Conservative approximation covering Latin and Persian/Arabic script tokens.
    return max(1, int(round(len(text) / 3.4)))


def compose_executive_ai_brief(
    player: PlayerPayload,
    resources: ResourcesSnapshot,
    deep: DeepAccountIntelligence,
    forecast: TrophyPushForecast | None = None,
) -> ExecutiveAIBrief:
    """Produce a hyper-dense, zero-hallucination structured summary for Gemini 3.1 Flash-Lite."""
    psych = deep.battle_psychology
    modes = deep.mode_mastery
    best_mode = (
        f"{modes[0].mode} ({modes[0].win_rate}% WR, {modes[0].strongest_brawler})"
        if modes
        else "N/A"
    )
    worst_mode = f"{modes[-1].mode} ({modes[-1].win_rate}% WR)" if len(modes) > 1 else "N/A"

    top_nemesis = [
        f"{n.name} ({n.losses_against}L/{n.encounters}G, {n.loss_rate}%)"
        for n in deep.nemesis_report[:3]
    ]
    top_counters = []
    for n in deep.nemesis_report[:2]:
        if n.recommended_counters:
            best_c = n.recommended_counters[0]
            top_counters.append(f"{best_c.name} P{best_c.power} vs {n.name}")

    top_roi = [f"{r.title} [ROI {r.roi_score}, {r.cost_label}]" for r in deep.economy_roi[:3]]

    push_obj = forecast or deep.push_forecast
    if push_obj:
        vel_names = ", ".join(b.name for b in push_obj.top_velocity_brawlers[:3])
        push_summary = (
            f"Target {push_obj.target_trophies:,} (+{push_obj.trophies_remaining:,}): "
            f"p25={push_obj.p25_matches} / p50={push_obj.p50_matches} / p75={push_obj.p75_matches} matches "
            f"(~{push_obj.estimated_hours_p50}h at {push_obj.effective_win_rate}% WR). "
            f"Fastest: {vel_names or 'N/A'}"
        )
    else:
        push_summary = "No forecast generated."

    vault_line = (
        f"Gems={resources.gems:,}, Coins={resources.coins:,}, "
        f"PP={resources.power_points:,}, Bling={resources.bling:,}"
    )

    lines = [
        f"ACCOUNT: {player.name} ({player.tag}) | Trophies={player.trophies:,} (Peak {player.highest_trophies:,}) | 3v3={player.three_vs_three_victories:,}",
        f"PSYCHOLOGY ({psych.matches_analyzed}G): WR={psych.recent_win_rate}%, Streak={psych.current_streak:+d}, Tilt={psych.tilt_risk_score}/100 ({psych.tilt_status}), StarPlayer={psych.star_player_rate}%, Net={psych.net_trophies_recent:+d}",
        f"MODES: Best={best_mode} | Weakest={worst_mode}",
        f"NEMESIS: {', '.join(top_nemesis) if top_nemesis else 'None'}",
        f"COUNTERS_FROM_ROSTER: {', '.join(top_counters) if top_counters else 'None'}",
        f"VAULT: {vault_line}",
        f"ROI_TOP: {' | '.join(top_roi)}",
        f"MONTE_CARLO: {push_summary}",
    ]
    brief_text = "\n".join(lines)[:MAX_BRIEF_CHARS]

    return ExecutiveAIBrief(
        playerTag=player.tag,
        trophies=player.trophies,
        highestTrophies=player.highest_trophies,
        tiltStatus=psych.tilt_status,
        tiltScore=psych.tilt_risk_score,
        recentWinRate=psych.recent_win_rate,
        streak=psych.current_streak,
        bestMode=best_mode,
        worstMode=worst_mode,
        topNemesis=top_nemesis,
        topCounters=top_counters,
        topRoiActions=top_roi,
        pushSummary=push_summary,
        vaultLine=vault_line,
        estimatedTokens=min(899, estimate_tokens(brief_text)),
        briefText=brief_text,
    )
