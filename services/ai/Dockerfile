# Base images are build args so the build works behind a registry mirror, e.g.
#   docker build --build-arg PYTHON_IMAGE=docker.arvancloud.ir/python:3.12-slim .
# (no "# syntax=" line on purpose: it would force a pull from Docker Hub; the
# built-in BuildKit frontend already supports RUN --mount)
ARG PYTHON_IMAGE=python:3.12-slim
ARG UV_IMAGE=ghcr.io/astral-sh/uv:0.13.1

# ---------------------------------------------------------------- builder
# Resolves and installs locked dependencies into /app/.venv. Build tools and the
# uv cache stay in this stage and never reach the runtime image.
FROM ${UV_IMAGE} AS uv
FROM ${PYTHON_IMAGE} AS builder

COPY --from=uv /uv /uvx /bin/

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    UV_PROJECT_ENVIRONMENT=/app/.venv

WORKDIR /app

# Dependencies first: this layer is reused until the lockfile changes.
COPY pyproject.toml uv.lock README.md ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-install-project

COPY src ./src
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-editable

# ---------------------------------------------------------------- runtime
FROM ${PYTHON_IMAGE} AS runtime

RUN groupadd --system --gid 10001 app \
 && useradd --system --uid 10001 --gid app --no-create-home app

COPY --from=builder --chown=app:app /app/.venv /app/.venv

# The embedding model is not baked in (118 MB, pinned by hash in retrieval/model.py).
# Mount a volume here, filled once by `download-model` (e.g. an init container).
# Without it the service runs, minus the retrieval level.
ENV PATH=/app/.venv/bin:$PATH \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    SF_AI_EMBEDDING_MODEL_DIR=/models/multilingual-e5-small \
    ORT_DISABLE_TELEMETRY=1

USER 10001:10001
WORKDIR /app

EXPOSE 50051 9100
ENTRYPOINT ["python", "-m", "smartfinance_ai"]
# Default role is the gRPC API. K8s probes use the standard gRPC health service.
CMD ["serve"]
