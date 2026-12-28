"""Optional static-IP-friendly proxy client for Supercell's Official Brawl Stars API.

Deploy `/ai_engine` on a fixed-IP VPS/container to satisfy Supercell's strict IP whitelist
and point Cloudflare Worker `BRAWL_API_BASE_URL` at this server's `/py/v1/proxy` prefix.
"""

from __future__ import annotations

import re
from urllib.parse import quote

import httpx

from starriq_py.config import EngineSettings

_VALID_TAG_RE = re.compile(r"^[0289PYLQGRJCUV]{3,12}$")


def sanitize_tag(raw: str) -> str:
    cleaned = raw.strip().upper().lstrip("#").replace("O", "0")
    cleaned = re.sub(r"[^A-Z0-9]", "", cleaned)
    if not _VALID_TAG_RE.match(cleaned):
        raise ValueError(f"Invalid Brawl Stars player tag: {raw}")
    return cleaned


async def _fetch_supercell(path: str, settings: EngineSettings) -> dict:
    token = settings.brawl_stars_api_token.strip()
    if not token:
        raise RuntimeError("MISSING_BRAWL_STARS_API_TOKEN")

    base = settings.brawl_stars_api_base.rstrip("/")
    url = f"{base}{path}"
    async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
        response = await client.get(
            url,
            headers={
                "Authorization": f"Bearer {token}",
                "Accept": "application/json",
                "User-Agent": "StarrIQ-Python-Proxy/2.0",
            },
        )
        response.raise_for_status()
        return dict(response.json())


async def proxy_player(tag: str, settings: EngineSettings) -> dict:
    clean = sanitize_tag(tag)
    encoded = quote(f"#{clean}", safe="")
    return await _fetch_supercell(f"/players/{encoded}", settings)


async def proxy_player_battlelog(tag: str, settings: EngineSettings) -> dict:
    clean = sanitize_tag(tag)
    encoded = quote(f"#{clean}", safe="")
    return await _fetch_supercell(f"/players/{encoded}/battlelog", settings)
