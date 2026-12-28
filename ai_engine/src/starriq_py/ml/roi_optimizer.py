"""Multi-objective Coins, Power Points, Gems, and Hypercharge ROI optimizer."""

from __future__ import annotations

import numpy as np

from starriq_py.schemas.analytics import EconomyRoiItem, PlayerPayload, ResourcesSnapshot

# Cumulative upgrade costs from Power 1 to Power 11
_COINS_TABLE = [0, 0, 20, 55, 130, 270, 560, 1040, 1840, 3090, 4965, 7765]
_PP_TABLE = [0, 0, 20, 50, 100, 180, 310, 520, 860, 1410, 2300, 3740]


def optimize_economy_roi(
    player: PlayerPayload,
    resources: ResourcesSnapshot,
) -> list[EconomyRoiItem]:
    """Compute value-per-coin and value-per-gem ROI curves for current account state."""
    items: list[EconomyRoiItem] = []

    # 1. Best Power 9/10 -> 11 brawler upgrade candidate
    non_max = [b for b in player.brawlers if b.power < 11]
    if non_max:

        def _utility(b) -> float:
            lvl = max(1, min(11, b.power))
            cost_c = max(1, _COINS_TABLE[11] - _COINS_TABLE[lvl])
            hc_boost = 26.0 if b.has_hypercharge else 0.0
            meta_boost = (b.meta_win_rate - 48.0) * 6.5
            # Utility points per 1,000 coins
            return (hc_boost + meta_boost + (b.power * 3.0)) / (cost_c / 1000.0)

        best = max(non_max, key=_utility)
        lvl = max(1, min(11, best.power))
        coins_needed = _COINS_TABLE[11] - _COINS_TABLE[lvl]
        pp_needed = _PP_TABLE[11] - _PP_TABLE[lvl]
        affordable = coins_needed <= resources.coins and pp_needed <= resources.power_points
        value_per_coin = round(float(np.clip(_utility(best) / 10.0, 0.5, 15.0)), 2)

        items.append(
            EconomyRoiItem(
                actionId=f"upgrade_{best.id}",
                category="upgrade",
                title=f"Max {best.name} (P{best.power} -> P11)",
                costLabel=f"{coins_needed:,} Coins • {pp_needed:,} PP",
                valuePerCoin=value_per_coin,
                valuePerGem=0.0,
                roiScore=94.0 if (best.has_hypercharge and affordable) else 86.0,
                recommendation=(
                    "Ready now — unlocks immediate Hypercharge & Ranked value."
                    if (best.has_hypercharge and affordable)
                    else "Top Coin/PP efficiency target toward Power 11 Ranked depth."
                ),
            )
        )

    # 2. 79-Gem Hypercharge Release Offer (historically highest coin-equivalent gem ratio: ~63.3 Coins/Gem)
    hc_vpg = round(5000.0 / 79.0, 1)
    items.append(
        EconomyRoiItem(
            actionId="offer_hc_79",
            category="hypercharge_offer",
            title="79-Gem Hypercharge Offer",
            costLabel="79 Gems (eq. 5,000 Coins)",
            valuePerCoin=1.0,
            valuePerGem=hc_vpg,
            roiScore=96.0 if resources.gems >= 79 else 72.0,
            recommendation=(
                f"Best Gem sink ({hc_vpg} Coins/Gem). Reserve gems for S/A-tier Hypercharges."
            ),
        )
    )

    # 3. Seasonal Progression / Level-Up Pack benchmark
    items.append(
        EconomyRoiItem(
            actionId="seasonal_pass_value",
            category="brawl_pass",
            title="Seasonal Credits & Coin Track",
            costLabel="Event / Pass Progression",
            valuePerCoin=1.4,
            valuePerGem=42.5,
            roiScore=89.0,
            recommendation="Prioritize unlocking meta Power 11 brawlers before buying cosmetics.",
        )
    )

    # 4. Standard Shop Coin-for-Gem Pack Warning (~10 Coins/Gem trap)
    items.append(
        EconomyRoiItem(
            actionId="avoid_raw_coins",
            category="gem_trap",
            title="Avoid Direct Gems -> Coins Packs",
            costLabel="100+ Gems (low ratio)",
            valuePerCoin=0.16,
            valuePerGem=10.5,
            roiScore=14.0,
            recommendation="Poor ratio (~10.5 Coins/Gem vs 63.3 Coins/Gem on HC offers). Avoid!",
        )
    )

    items.sort(key=lambda i: i.roi_score, reverse=True)
    return items
