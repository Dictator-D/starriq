"""NumPy/SciPy archetype synergy, map-control affinity, and counter-pick scoring matrix."""

from __future__ import annotations

import numpy as np
from scipy.spatial.distance import cosine

from starriq_py.schemas.analytics import BrawlerSnapshot, CounterPick

# Ordered Brawl Stars archetypes
ARCHETYPES: list[str] = [
    "Damage Dealer",
    "Tank",
    "Marksman",
    "Artillery",
    "Controller",
    "Assassin",
    "Support",
]

_IDX = {name.lower(): i for i, name in enumerate(ARCHETYPES)}

# Feature vectors: [burst, sustain, range, wall_control, mobility, zone_denial]
ARCHETYPE_FEATURES = np.array(
    [
        [0.85, 0.55, 0.65, 0.35, 0.55, 0.50],  # Damage Dealer
        [0.60, 0.98, 0.25, 0.45, 0.65, 0.72],  # Tank
        [0.88, 0.28, 0.98, 0.20, 0.40, 0.45],  # Marksman
        [0.72, 0.30, 0.85, 0.98, 0.25, 0.92],  # Artillery
        [0.58, 0.55, 0.76, 0.62, 0.48, 0.98],  # Controller
        [0.95, 0.48, 0.35, 0.42, 0.98, 0.35],  # Assassin
        [0.38, 0.88, 0.68, 0.40, 0.60, 0.76],  # Support
    ],
    dtype=np.float64,
)

# Directional advantage matrix M[attacker_class, defender_class] in [-1.0, +1.0]
COUNTER_MATRIX = np.array(
    [
        # DD     Tank   Marks  Art    Ctrl   Assn   Supp
        [0.00, 0.45, -0.15, 0.05, -0.10, 0.25, 0.15],  # Damage Dealer
        [-0.45, 0.00, -0.35, 0.40, -0.25, 0.35, -0.15],  # Tank
        [0.15, 0.35, 0.00, -0.30, 0.20, -0.50, 0.30],  # Marksman
        [-0.05, -0.40, 0.30, 0.00, 0.28, -0.65, 0.15],  # Artillery
        [0.10, 0.25, -0.20, -0.28, 0.00, 0.18, 0.20],  # Controller
        [-0.25, -0.35, 0.50, 0.65, -0.18, 0.00, 0.30],  # Assassin
        [-0.15, 0.15, -0.30, -0.15, -0.20, -0.30, 0.00],  # Support
    ],
    dtype=np.float64,
)

# Mode affinity vectors aligned with ARCHETYPE_FEATURES
MODE_AFFINITIES: dict[str, np.ndarray] = {
    "gem grab": np.array([0.6, 0.5, 0.6, 0.5, 0.6, 0.95]),
    "brawl ball": np.array([0.75, 0.85, 0.35, 0.6, 0.95, 0.7]),
    "knockout": np.array([0.85, 0.35, 0.95, 0.8, 0.55, 0.5]),
    "bounty": np.array([0.8, 0.2, 0.98, 0.75, 0.5, 0.4]),
    "heist": np.array([0.98, 0.5, 0.6, 0.75, 0.75, 0.7]),
    "hot zone": np.array([0.6, 0.75, 0.45, 0.85, 0.45, 0.99]),
    "solo showdown": np.array([0.9, 0.5, 0.5, 0.3, 0.95, 0.4]),
    "duo showdown": np.array([0.7, 0.65, 0.65, 0.5, 0.8, 0.65]),
}


def _class_index(class_name: str) -> int:
    key = class_name.strip().lower()
    if key in _IDX:
        return _IDX[key]
    for name, idx in _IDX.items():
        if name in key or key in name:
            return idx
    return 0


def counter_advantage(attacker_class: str, defender_class: str) -> float:
    """Return directional advantage score scaled roughly to [-100, +100]."""
    ai = _class_index(attacker_class)
    di = _class_index(defender_class)
    return round(float(COUNTER_MATRIX[ai, di] * 100.0), 1)


def mode_fit_score(class_name: str, mode_name: str) -> float:
    """Compute cosine-similarity fit between a brawler archetype and a game mode (0..100)."""
    feat = ARCHETYPE_FEATURES[_class_index(class_name)]
    target = MODE_AFFINITIES.get(mode_name.strip().lower())
    if target is None:
        return 68.0
    sim = 1.0 - float(cosine(feat, target))
    return round(float(np.clip(sim * 100.0, 0.0, 100.0)), 1)


def recommend_counters_from_roster(
    enemy_class: str,
    enemy_name: str,
    roster: list[BrawlerSnapshot],
    cdn_base: str = "https://cdn.brawlify.com",
    top_k: int = 3,
) -> list[CounterPick]:
    """Recommend best counter-picks strictly from the user's OWN Power 11 (or highest) roster."""
    cdn = cdn_base.rstrip("/")
    pool = [b for b in roster if b.power >= 11]
    if len(pool) < top_k:
        pool = [b for b in roster if b.power >= 9] or list(roster)

    scored: list[CounterPick] = []
    for b in pool:
        if b.name.lower() == enemy_name.lower():
            continue
        adv = counter_advantage(b.class_name, enemy_class)  # -65 .. +65
        # Combine counter matchup, power readiness, hypercharge bonus, and meta baseline
        hc_bonus = 10.0 if b.has_hypercharge else 0.0
        power_bonus = (b.power - 8) * 4.5
        meta_bonus = (b.meta_win_rate - 50.0) * 2.2
        raw = 50.0 + (adv * 0.62) + hc_bonus + power_bonus + meta_bonus
        counter_score = round(float(np.clip(raw, 10.0, 99.0)), 1)
        scored.append(
            CounterPick(
                id=b.id,
                name=b.name,
                power=b.power,
                trophies=b.trophies,
                counterScore=counter_score,
                portraitUrl=f"{cdn}/brawlers/borderless/{b.id}.png",
            )
        )

    scored.sort(key=lambda c: c.counter_score, reverse=True)
    return scored[:top_k]


def build_synergy_index() -> dict:
    """Serialize normalized class synergy and counter lookup tables for Cloudflare KV."""
    n = len(ARCHETYPES)
    synergy_pairs: dict[str, dict[str, float]] = {}
    counter_pairs: dict[str, dict[str, float]] = {}
    for i, a in enumerate(ARCHETYPES):
        syn_row: dict[str, float] = {}
        cnt_row: dict[str, float] = {}
        for j, b in enumerate(ARCHETYPES):
            # Complementary archetypes with moderate vector diversity score highest
            cos_sim = 1.0 - float(cosine(ARCHETYPE_FEATURES[i], ARCHETYPE_FEATURES[j]))
            complement = float(np.clip(1.0 - abs(cos_sim - 0.65) * 1.4, 0.2, 1.0))
            syn_row[b] = round(complement * 100.0, 1)
            cnt_row[b] = round(float(COUNTER_MATRIX[i, j] * 100.0), 1)
        synergy_pairs[a] = syn_row
        counter_pairs[a] = cnt_row

    return {
        "archetypes": ARCHETYPES,
        "count": n,
        "synergyMatrix": synergy_pairs,
        "counterMatrix": counter_pairs,
        "modeAffinities": {k: [round(float(x), 2) for x in v] for k, v in MODE_AFFINITIES.items()},
    }
