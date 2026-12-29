from fastapi.testclient import TestClient

from starriq_py.main import app

client = TestClient(app)


def _payload() -> dict:
    return {
        "player": {
            "tag": "#TEST0001",
            "name": "Hossein",
            "trophies": 82334,
            "highestTrophies": 84110,
            "threeVsThreeVictories": 14820,
            "soloVictories": 1940,
            "duoVictories": 2610,
            "rankedElo": 7940,
            "totalBrawlersInGame": 109,
            "brawlers": [
                {
                    "id": 16000085,
                    "name": "Kenji",
                    "power": 11,
                    "trophies": 1020,
                    "hasHypercharge": True,
                    "className": "Assassin",
                    "metaWinRate": 53.8,
                },
                {
                    "id": 16000080,
                    "name": "Draco",
                    "power": 10,
                    "trophies": 734,
                    "hasHypercharge": True,
                    "className": "Tank",
                    "metaWinRate": 54.0,
                },
                {
                    "id": 16000014,
                    "name": "Bo",
                    "power": 11,
                    "trophies": 642,
                    "hasHypercharge": False,
                    "className": "Controller",
                    "metaWinRate": 54.5,
                },
            ],
        },
        "battleLog": [
            {
                "mode": "Gem Grab",
                "mapName": "Hard Rock Mine",
                "result": "victory",
                "trophyChange": 8,
                "durationSeconds": 135,
                "starPlayerTag": "#TEST0001",
                "userBrawlerId": 16000014,
                "userBrawlerName": "Bo",
                "enemyBrawlers": [
                    {"brawlerId": 16000079, "brawlerName": "Angelo", "brawlerPower": 11}
                ],
            },
            {
                "mode": "Brawl Ball",
                "mapName": "Triple Dribble",
                "result": "defeat",
                "trophyChange": -8,
                "durationSeconds": 80,
                "userBrawlerId": 16000085,
                "userBrawlerName": "Kenji",
                "enemyBrawlers": [
                    {"brawlerId": 16000079, "brawlerName": "Angelo", "brawlerPower": 11}
                ],
            },
        ],
        "resources": {
            "gems": 1135,
            "coins": 9420,
            "powerPoints": 3680,
            "bling": 6250,
        },
        "targetTrophies": 85000,
    }


def test_health_reports_versions() -> None:
    resp = client.get("/py/v1/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert body["pythonVersion"].startswith("3.13")


def test_deep_account_endpoint_returns_full_intelligence() -> None:
    resp = client.post("/py/v1/analyze/deep-account", json=_payload())
    assert resp.status_code == 200
    body = resp.json()
    assert body["engineSource"] == "python_live"
    assert body["battlePsychology"]["matchesAnalyzed"] == 2
    assert len(body["modeMastery"]) == 2
    assert body["nemesisReport"][0]["name"] == "Angelo"
    assert body["pushForecast"]["targetTrophies"] == 85000
    assert any(item["category"] == "gem_trap" for item in body["economyRoi"])


def test_precompute_brief_is_under_900_tokens() -> None:
    resp = client.post("/py/v1/context/precompute", json=_payload())
    assert resp.status_code == 200
    body = resp.json()
    assert body["estimatedTokens"] < 900
    assert "MONTE_CARLO:" in body["briefText"]
