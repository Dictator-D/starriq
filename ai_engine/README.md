# StarrIQ Python AI, ML & Data Intelligence Engine (`starriq_py`)

Heavy statistical modeling, Battle Log behavioral psychology, Bayesian meta tiering, synergy/counter scoring, Monte Carlo trophy push forecasting, and ultra-compact Gemini 3.1 Flash-Lite briefing engine.

## Quick Local Run (with `uv`)

```bash
cd ai_engine
uv venv --python 3.13
uv pip install -e ".[dev]"
uv run uvicorn starriq_py.main:app --host 0.0.0.0 --port 8080 --reload
```

## Verification

```bash
uv run ruff check src tests
uv run pytest
uv run python -m starriq_py.pipeline.meta_sync --dry-run
```

## Docker Build & Run

```bash
docker build -t starriq-ai-engine .
docker run -p 8080:8080 \
  -e PYTHON_ENGINE_SECRET="change-me" \
  -e BRAWL_STARS_API_TOKEN="optional-static-ip-token" \
  starriq-ai-engine
```

## Free Scheduled Cloudflare KV Pipeline

Set these GitHub Actions secrets to let `.github/workflows/python-engine.yml` compute Bayesian Meta & Synergy matrices every 12 hours and upload them straight into Cloudflare KV (`STARRIQ_KV`):

- `CF_ACCOUNT_ID`
- `CF_KV_NAMESPACE_ID`
- `CF_API_TOKEN` (KV Write permission only)
