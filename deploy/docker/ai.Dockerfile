# AI service (api and worker roles) with the embedding model baked in. Build from
# the repo root:
#   docker build -f deploy/docker/ai.Dockerfile -t smartfinance-ai:dev .
# Derived from services/ai/Dockerfile (used by CI, model not baked in).
# Base images are build args so the build works behind a registry mirror.
ARG PYTHON_IMAGE=python:3.12-slim@sha256:191083cdf6c7bda8c76158983163ead5d5cf7b77cf3033e805bb0f5296f51b4b
ARG UV_IMAGE=ghcr.io/astral-sh/uv:0.13.1@sha256:4a1f3666816dafadd20ceb71eac9a7d56d7ef30279f7d64048519ab901ada336

# ---------------------------------------------------------------- builder
FROM ${UV_IMAGE} AS uv
FROM ${PYTHON_IMAGE} AS builder

ARG UV_INDEX_URL
ARG SF_AI_EMBEDDING_HUB_URL=https://huggingface.co

COPY --from=uv /uv /uvx /bin/

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    UV_PROJECT_ENVIRONMENT=/app/.venv

WORKDIR /app

# Dependencies first: this layer is reused until the lockfile changes.
COPY services/ai/pyproject.toml services/ai/uv.lock services/ai/README.md ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-install-project

COPY services/ai/src ./src
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-editable

# Pinned revision and SHA-256 are verified by the code (retrieval/model.py).
# Placed after the source copy only because it needs the package; it re-runs
# when src changes, but the download is skipped for files already verified.
RUN SF_AI_EMBEDDING_HUB_URL=${SF_AI_EMBEDDING_HUB_URL} \
    /app/.venv/bin/python -m smartfinance_ai download-model --dir /models/multilingual-e5-small

# ---------------------------------------------------------------- runtime
FROM ${PYTHON_IMAGE} AS runtime
LABEL org.opencontainers.image.title="smartfinance-ai" \
      org.opencontainers.image.description="SmartFinance AI service (serve and worker) with embedding model" \
      org.opencontainers.image.source="https://github.com/EyeCatchinglyStrong/SmartFinance" \
      org.opencontainers.image.vendor="SmartFinance"

RUN groupadd --system --gid 10001 app \
 && useradd --system --uid 10001 --gid app --no-create-home app

COPY --from=builder --chown=app:app /app/.venv /app/.venv
COPY --from=builder --chown=app:app /models /models

ENV PATH=/app/.venv/bin:$PATH \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    SF_AI_EMBEDDING_MODEL_DIR=/models/multilingual-e5-small \
    ORT_DISABLE_TELEMETRY=1

USER 10001:10001
WORKDIR /app

EXPOSE 50051 8081 9100
# The `serve` role: a gRPC health Check on loopback. The worker serves nothing to
# call, so its container overrides this with `healthcheck --worker`.
HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
    CMD ["python", "-m", "smartfinance_ai", "healthcheck"]
ENTRYPOINT ["python", "-m", "smartfinance_ai"]
CMD ["serve"]
