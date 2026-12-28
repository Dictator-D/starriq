"""Standalone scheduled ML pipeline syncing Bayesian meta & synergy matrices to Cloudflare KV.

Usage:
    python -m starriq_py.pipeline.meta_sync
    python -m starriq_py.pipeline.meta_sync --dry-run
"""

from __future__ import annotations

import argparse
import asyncio
import json
from pathlib import Path

import httpx

from starriq_py.config import get_settings
from starriq_py.ml.bayesian_meta import build_bayesian_meta_matrix
from starriq_py.ml.synergy_matrix import build_synergy_index, mode_fit_score
from starriq_py.schemas.analytics import MapMetaSummary

VERIFIED_FALLBACK_MAPS = [
    (15000007, "Hard Rock Mine", "Gem Grab"),
    (15000025, "Triple Dribble", "Brawl Ball"),
    (15000367, "Goldarm Gulch", "Knockout"),
    (15000018, "Kaboom Canyon", "Heist"),
    (15000005, "Shooting Star", "Bounty"),
    (15000944, "Skull Creek", "Solo Showdown"),
]


async def _fetch_brawlapi_json(url: str, timeout: float) -> dict:
    async with httpx.AsyncClient(timeout=timeout) as client:
        resp = await client.get(
            url,
            headers={"Accept": "application/json", "User-Agent": "StarrIQ-MetaSync/2.0"},
        )
        resp.raise_for_status()
        return dict(resp.json())


def _compute_map_meta(brawler_entries: list[dict]) -> list[MapMetaSummary]:
    summaries: list[MapMetaSummary] = []
    for map_id, map_name, mode_name in VERIFIED_FALLBACK_MAPS:
        scored = []
        for b in brawler_entries:
            fit = mode_fit_score(b["className"], mode_name)
            combined = round((float(b["score"]) * 0.62) + (fit * 0.38), 1)
            scored.append(
                {
                    "id": int(b["brawlerId"]),
                    "name": str(b["name"]),
                    "winRate": float(b["bayesianWinRate"]),
                    "fitScore": combined,
                    "portraitUrl": str(b["portraitUrl"]),
                }
            )
        scored.sort(key=lambda item: float(item["fitScore"]), reverse=True)
        summaries.append(
            MapMetaSummary(
                mapId=map_id,
                mapName=map_name,
                modeName=mode_name,
                topBrawlers=scored[:5],
            )
        )
    return summaries


async def _push_to_cf_kv(
    account_id: str,
    namespace_id: str,
    api_token: str,
    key: str,
    payload: dict,
    timeout: float,
) -> None:
    url = (
        f"https://api.cloudflare.com/client/v4/accounts/{account_id}"
        f"/storage/kv/namespaces/{namespace_id}/values/{key}"
    )
    async with httpx.AsyncClient(timeout=timeout) as client:
        resp = await client.put(
            url,
            headers={
                "Authorization": f"Bearer {api_token}",
                "Content-Type": "application/json",
            },
            content=json.dumps(payload, separators=(",", ":")),
        )
        resp.raise_for_status()


async def run_meta_sync(dry_run: bool = False, out_dir: Path | None = None) -> tuple[dict, dict]:
    settings = get_settings()
    base = settings.brawlapi_base.rstrip("/")
    brawlers_raw: list[dict] = []

    try:
        data = await _fetch_brawlapi_json(f"{base}/brawlers", settings.http_timeout_seconds)
        brawlers_raw = list(data.get("list", []))
    except Exception as exc:
        print(json.dumps({"event": "brawlapi_fallback", "reason": str(exc)}))
        # Minimal verified fallback dataset when running completely offline
        brawlers_raw = [
            {
                "id": 16000110,
                "name": "Vince",
                "class": {"name": "Damage Dealer"},
                "rarity": {"name": "Mythic"},
            },
            {
                "id": 16000109,
                "name": "Cosmo",
                "class": {"name": "Controller"},
                "rarity": {"name": "Mythic"},
            },
            {
                "id": 16000108,
                "name": "Wendy",
                "class": {"name": "Support"},
                "rarity": {"name": "Mythic"},
            },
            {
                "id": 16000107,
                "name": "Nori",
                "class": {"name": "Assassin"},
                "rarity": {"name": "Legendary"},
            },
            {
                "id": 16000102,
                "name": "Sirius",
                "class": {"name": "Controller"},
                "rarity": {"name": "Ultra Legendary"},
            },
            {
                "id": 16000087,
                "name": "Juju",
                "class": {"name": "Artillery"},
                "rarity": {"name": "Mythic"},
            },
            {
                "id": 16000085,
                "name": "Kenji",
                "class": {"name": "Assassin"},
                "rarity": {"name": "Legendary"},
            },
            {
                "id": 16000080,
                "name": "Draco",
                "class": {"name": "Tank"},
                "rarity": {"name": "Legendary"},
            },
            {
                "id": 16000079,
                "name": "Angelo",
                "class": {"name": "Marksman"},
                "rarity": {"name": "Epic"},
            },
            {
                "id": 16000014,
                "name": "Bo",
                "class": {"name": "Controller"},
                "rarity": {"name": "Epic"},
            },
            {
                "id": 16000007,
                "name": "Jessie",
                "class": {"name": "Controller"},
                "rarity": {"name": "Super Rare"},
            },
        ]

    prelim = build_bayesian_meta_matrix(brawlers_raw, cdn_base=settings.brawlify_cdn_base)
    prelim_dicts = [e.model_dump(by_alias=True) for e in prelim.brawlers]
    map_meta = _compute_map_meta(prelim_dicts)

    meta_matrix = build_bayesian_meta_matrix(
        brawlers_raw,
        cdn_base=settings.brawlify_cdn_base,
        map_meta=map_meta,
    )
    meta_payload = meta_matrix.model_dump(by_alias=True)
    synergy_payload = build_synergy_index()

    output_root = out_dir or Path("out")
    has_cf_creds = bool(
        settings.cf_account_id.strip()
        and settings.cf_kv_namespace_id.strip()
        and settings.cf_api_token.strip()
    )

    if dry_run or not has_cf_creds:
        output_root.mkdir(parents=True, exist_ok=True)
        (output_root / "meta_snapshot.json").write_text(
            json.dumps(meta_payload, indent=2),
            encoding="utf-8",
        )
        (output_root / "synergy_index.json").write_text(
            json.dumps(synergy_payload, indent=2),
            encoding="utf-8",
        )
        print(
            json.dumps(
                {
                    "event": "meta_sync_local_artifact",
                    "dryRun": dry_run,
                    "totalBrawlers": meta_matrix.total_brawlers,
                    "outputDir": str(output_root.resolve()),
                }
            )
        )
    else:
        await _push_to_cf_kv(
            settings.cf_account_id,
            settings.cf_kv_namespace_id,
            settings.cf_api_token,
            "meta:ml_snapshot",
            meta_payload,
            settings.http_timeout_seconds,
        )
        await _push_to_cf_kv(
            settings.cf_account_id,
            settings.cf_kv_namespace_id,
            settings.cf_api_token,
            "meta:synergy_index",
            synergy_payload,
            settings.http_timeout_seconds,
        )
        print(
            json.dumps(
                {
                    "event": "meta_sync_kv_uploaded",
                    "totalBrawlers": meta_matrix.total_brawlers,
                    "keys": ["meta:ml_snapshot", "meta:synergy_index"],
                }
            )
        )

    return meta_payload, synergy_payload


def main() -> None:
    parser = argparse.ArgumentParser(description="StarrIQ Bayesian Meta & Synergy KV Pipeline")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Write computed JSON artifacts locally to ./out instead of pushing to Cloudflare KV.",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path("out"),
        help="Local artifact directory for dry-run or missing-credential runs.",
    )
    args = parser.parse_args()
    asyncio.run(run_meta_sync(dry_run=args.dry_run, out_dir=args.out_dir))


if __name__ == "__main__":
    main()
