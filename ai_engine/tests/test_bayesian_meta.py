from starriq_py.ml.bayesian_meta import (
    bayesian_smooth_win_rate,
    build_bayesian_meta_matrix,
    wilson_lower_bound,
)


def test_bayesian_smoother_shrinks_low_sample_outliers() -> None:
    tiny_sample = bayesian_smooth_win_rate(raw_win_rate_pct=85.0, sample_size=10)
    large_sample = bayesian_smooth_win_rate(raw_win_rate_pct=55.0, sample_size=20_000)

    # Low sample gets pulled heavily toward 50.5% prior, eliminating outlier bias.
    assert 50.5 < tiny_sample < 54.0
    assert 54.8 <= large_sample <= 55.2


def test_wilson_interval_is_ordered_and_bounded() -> None:
    low, high = wilson_lower_bound(wins=7, total=10)
    assert 0.0 <= low < 70.0 < high <= 100.0
    assert wilson_lower_bound(0, 0) == (0.0, 0.0)


def test_meta_matrix_assigns_tiers_and_sorts_descending() -> None:
    sample = [
        {
            "id": 16000102,
            "name": "Sirius",
            "class": {"name": "Controller"},
            "rarity": {"name": "Ultra Legendary"},
        },
        {
            "id": 16000110,
            "name": "Vince",
            "class": {"name": "Damage Dealer"},
            "rarity": {"name": "Mythic"},
        },
        {
            "id": 16000011,
            "name": "Mortis",
            "class": {"name": "Assassin"},
            "rarity": {"name": "Mythic"},
        },
    ]
    matrix = build_bayesian_meta_matrix(sample)
    assert matrix.total_brawlers == 3
    assert matrix.brawlers[0].score >= matrix.brawlers[1].score >= matrix.brawlers[2].score
    assert sum(len(v) for v in matrix.tiers.values()) == 3
