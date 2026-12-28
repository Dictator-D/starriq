"""StarrIQ Python AI, ML & Data Intelligence Engine — FastAPI entrypoint."""

from __future__ import annotations

import json
import secrets
import sys
import time
from datetime import UTC, datetime

import httpx
import numpy as np
import scipy
import sklearn
from fastapi import Depends, FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from starriq_py import __version__
from starriq_py.ai_bridge.brief_composer import compose_executive_ai_brief
from starriq_py.config import EngineSettings, get_settings
from starriq_py.ml.battlelog_analyzer import (
    analyze_battle_psychology,
    analyze_mode_mastery,
    analyze_nemesis_brawlers,
)
from starriq_py.ml.push_simulator import simulate_trophy_push
from starriq_py.ml.roi_optimizer import optimize_economy_roi
from starriq_py.schemas.analytics import (
    DeepAccountIntelligence,
    DeepAnalyzeRequest,
    ExecutiveAIBrief,
    PushPredictRequest,
    TrophyPushForecast,
)
from starriq_py.services.supercell_proxy import proxy_player, proxy_player_battlelog

_STARTED_AT = time.monotonic()

app = FastAPI(
    title="StarrIQ Python Intelligence Engine",
    version=__version__,
    docs_url="/py/docs",
    openapi_url="/py/openapi.json",
)

settings_boot = get_settings()
allowed_origins = (
    ["*"]
    if settings_boot.allowed_origins.strip() == "*"
    else [o.strip() for o in settings_boot.allowed_origins.split(",") if o.strip()]
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type", "X-StarrIQ-Engine-Secret", "Authorization"],
)


@app.middleware("http")
async def structured_logging_middleware(request: Request, call_next):
    started = time.perf_counter()
    response = await call_next(request)
    elapsed_ms = round((time.perf_counter() - started) * 1000.0, 2)
    print(
        json.dumps(
            {
                "event": "py_http_request",
                "method": request.method,
                "path": request.url.path,
                "status": response.status_code,
                "durationMs": elapsed_ms,
            }
        )
    )
    return response


def verify_engine_secret(
    x_starriq_engine_secret: str | None = Header(default=None),
    settings: EngineSettings = Depends(get_settings),
) -> None:
    expected = settings.python_engine_secret.strip()
    if not expected:
        return
    provided = (x_starriq_engine_secret or "").strip()
    if not secrets.compare_digest(provided, expected):
        raise HTTPException(status_code=401, detail="Invalid or missing X-StarrIQ-Engine-Secret")


def _compute_deep_intelligence(
    req: DeepAnalyzeRequest,
    cdn_base: str,
) -> DeepAccountIntelligence:
    psychology = analyze_battle_psychology(req.battle_log, req.player.tag)
    mode_mastery = analyze_mode_mastery(req.battle_log)
    nemesis = analyze_nemesis_brawlers(req.battle_log, req.player.brawlers, cdn_base=cdn_base)
    roi = optimize_economy_roi(req.player, req.resources)
    forecast = simulate_trophy_push(
        player=req.player,
        target_trophies=req.target_trophies,
        recent_win_rate_pct=psychology.recent_win_rate if psychology.matches_analyzed > 0 else None,
        iterations=1000,
        cdn_base=cdn_base,
    )
    return DeepAccountIntelligence(
        engineSource="python_live",
        playerTag=req.player.tag,
        battlePsychology=psychology,
        modeMastery=mode_mastery,
        nemesisReport=nemesis,
        economyRoi=roi,
        pushForecast=forecast,
        generatedAt=datetime.now(UTC).isoformat(),
    )


@app.get("/py/v1/health")
async def health_check(settings: EngineSettings = Depends(get_settings)) -> dict:
    return {
        "status": "ok",
        "version": __version__,
        "pythonVersion": sys.version.split(" ")[0],
        "numpyVersion": np.__version__,
        "scipyVersion": scipy.__version__,
        "sklearnVersion": sklearn.__version__,
        "uptimeSeconds": round(time.monotonic() - _STARTED_AT, 2),
        "authEnabled": bool(settings.python_engine_secret.strip()),
        "supercellProxyReady": bool(settings.brawl_stars_api_token.strip()),
    }


@app.post(
    "/py/v1/analyze/deep-account",
    response_model=DeepAccountIntelligence,
    dependencies=[Depends(verify_engine_secret)],
)
async def analyze_deep_account(
    req: DeepAnalyzeRequest,
    settings: EngineSettings = Depends(get_settings),
) -> DeepAccountIntelligence:
    return _compute_deep_intelligence(req, cdn_base=settings.brawlify_cdn_base)


@app.post(
    "/py/v1/predict/trophy-push",
    response_model=TrophyPushForecast,
    dependencies=[Depends(verify_engine_secret)],
)
async def predict_trophy_push(
    req: PushPredictRequest,
    settings: EngineSettings = Depends(get_settings),
) -> TrophyPushForecast:
    return simulate_trophy_push(
        player=req.player,
        target_trophies=req.target_trophies,
        recent_win_rate_pct=req.recent_win_rate,
        iterations=req.iterations,
        cdn_base=settings.brawlify_cdn_base,
    )


@app.post(
    "/py/v1/context/precompute",
    response_model=ExecutiveAIBrief,
    dependencies=[Depends(verify_engine_secret)],
)
async def precompute_ai_context(
    req: DeepAnalyzeRequest,
    settings: EngineSettings = Depends(get_settings),
) -> ExecutiveAIBrief:
    deep = _compute_deep_intelligence(req, cdn_base=settings.brawlify_cdn_base)
    return compose_executive_ai_brief(req.player, req.resources, deep, deep.push_forecast)


@app.get(
    "/py/v1/proxy/player/{tag}",
    dependencies=[Depends(verify_engine_secret)],
)
async def proxy_player_endpoint(
    tag: str,
    settings: EngineSettings = Depends(get_settings),
) -> JSONResponse:
    try:
        data = await proxy_player(tag, settings)
        return JSONResponse(content=data)
    except ValueError as err:
        raise HTTPException(status_code=400, detail=str(err)) from err
    except RuntimeError as err:
        raise HTTPException(status_code=503, detail=str(err)) from err
    except httpx.HTTPStatusError as err:
        raise HTTPException(status_code=err.response.status_code, detail="Upstream error") from err


@app.get(
    "/py/v1/proxy/player/{tag}/battlelog",
    dependencies=[Depends(verify_engine_secret)],
)
async def proxy_battlelog_endpoint(
    tag: str,
    settings: EngineSettings = Depends(get_settings),
) -> JSONResponse:
    try:
        data = await proxy_player_battlelog(tag, settings)
        return JSONResponse(content=data)
    except ValueError as err:
        raise HTTPException(status_code=400, detail=str(err)) from err
    except RuntimeError as err:
        raise HTTPException(status_code=503, detail=str(err)) from err
    except httpx.HTTPStatusError as err:
        raise HTTPException(status_code=err.response.status_code, detail="Upstream error") from err
