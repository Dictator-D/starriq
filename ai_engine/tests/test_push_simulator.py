from starriq_py.ml.push_simulator import simulate_trophy_push
from starriq_py.schemas.analytics import BrawlerSnapshot, PlayerPayload


def _sample_player() -> PlayerPayload:
    return PlayerPayload(
        tag="#STARRIQ",
        name="Hossein",
        trophies=82_334,
        highestTrophies=84_110,
        threeVsThreeVictories=14_820,
        brawlers=[
            BrawlerSnapshot(
                id=16000014,
                name="Bo",
                power=11,
                trophies=642,
                hasHypercharge=False,
                className="Controller",
                metaWinRate=54.5,
            ),
            BrawlerSnapshot(
                id=16000080,
                name="Draco",
                power=10,
                trophies=734,
                hasHypercharge=True,
                className="Tank",
                metaWinRate=54.0,
            ),
            BrawlerSnapshot(
                id=16000085,
                name="Kenji",
                power=11,
                trophies=990,
                hasHypercharge=True,
                className="Assassin",
                metaWinRate=53.8,
            ),
        ],
    )


def test_monte_carlo_simulation_produces_ordered_percentiles_fast() -> None:
    forecast = simulate_trophy_push(_sample_player(), target_trophies=83_000, iterations=1000)
    assert forecast.trophies_remaining == 666
    assert 0 < forecast.p25_matches <= forecast.p50_matches <= forecast.p75_matches
    assert forecast.estimated_hours_p50 > 0
    assert forecast.runtime_ms < 250.0
    assert len(forecast.top_velocity_brawlers) >= 2
    assert forecast.top_velocity_brawlers[0].name == "Bo"
