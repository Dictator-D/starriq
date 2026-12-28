from starriq_py.ml.battlelog_analyzer import (
    analyze_battle_psychology,
    analyze_mode_mastery,
    analyze_nemesis_brawlers,
)
from starriq_py.schemas.analytics import BattleLogEntry, BattlePlayerEntry, BrawlerSnapshot


def _roster() -> list[BrawlerSnapshot]:
    return [
        BrawlerSnapshot(
            id=16000085,
            name="Kenji",
            power=11,
            trophies=1020,
            hasHypercharge=True,
            className="Assassin",
            metaWinRate=53.8,
        ),
        BrawlerSnapshot(
            id=16000080,
            name="Draco",
            power=11,
            trophies=910,
            hasHypercharge=True,
            className="Tank",
            metaWinRate=54.0,
        ),
        BrawlerSnapshot(
            id=16000014,
            name="Bo",
            power=11,
            trophies=720,
            hasHypercharge=False,
            className="Controller",
            metaWinRate=54.5,
        ),
    ]


def test_tilt_detection_flags_recent_loss_streak() -> None:
    battles = [
        BattleLogEntry(
            mode="Brawl Ball",
            result="defeat",
            trophyChange=-8,
            durationSeconds=55,
            userBrawlerId=16000085,
            userBrawlerName="Kenji",
        )
        for _ in range(5)
    ]
    psych = analyze_battle_psychology(battles, "#TAG")
    assert psych.current_streak == -5
    assert psych.recent_win_rate == 0.0
    assert psych.tilt_risk_score >= 72.0
    assert psych.tilt_status == "HIGH_TILT"


def test_mode_mastery_and_nemesis_recommend_power11_counters() -> None:
    battles = [
        BattleLogEntry(
            mode="Knockout",
            result="defeat",
            trophyChange=-8,
            durationSeconds=95,
            userBrawlerId=16000014,
            userBrawlerName="Bo",
            enemyBrawlers=[
                BattlePlayerEntry(brawlerId=16000079, brawlerName="Angelo", brawlerPower=11)
            ],
        ),
        BattleLogEntry(
            mode="Knockout",
            result="defeat",
            trophyChange=-8,
            durationSeconds=100,
            userBrawlerId=16000014,
            userBrawlerName="Bo",
            enemyBrawlers=[
                BattlePlayerEntry(brawlerId=16000079, brawlerName="Angelo", brawlerPower=11)
            ],
        ),
        BattleLogEntry(
            mode="Gem Grab",
            result="victory",
            trophyChange=8,
            durationSeconds=130,
            starPlayerTag="#TAG",
            userBrawlerId=16000085,
            userBrawlerName="Kenji",
        ),
    ]
    modes = analyze_mode_mastery(battles)
    assert modes[0].mode == "Gem Grab"
    assert modes[0].win_rate == 100.0

    nemesis = analyze_nemesis_brawlers(battles, _roster())
    assert nemesis[0].name == "Angelo"
    assert nemesis[0].losses_against == 2
    assert nemesis[0].recommended_counters
    assert all(c.power == 11 for c in nemesis[0].recommended_counters)
