# Multi-stage slim production container for StarrIQ Python AI Engine
FROM python:3.13-slim AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /build

RUN pip install --upgrade pip hatchling uv

COPY pyproject.toml README.md ./
COPY src ./src

RUN uv venv /opt/venv && \
    . /opt/venv/bin/activate && \
    uv pip install --no-cache .

FROM python:3.13-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    HOST="0.0.0.0" \
    PORT="8080"

RUN groupadd --system starriq && useradd --system --gid starriq starriq

WORKDIR /app
COPY --from=builder /opt/venv /opt/venv
COPY src ./src

RUN chown -R starriq:starriq /app
USER starriq

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/py/v1/health', timeout=4)"

CMD ["uvicorn", "starriq_py.main:app", "--host", "0.0.0.0", "--port", "8080", "--workers", "1"]
