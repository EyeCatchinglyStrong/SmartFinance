# Core Go services (api, worker, migrate) in one image. Build from the repo root:
#   docker build -f deploy/docker/core.Dockerfile -t smartfinance-core:dev .
# The entrypoint is the API; the worker and migrate jobs override it
# (command: ["/app/worker"] / ["/app/migrate", "up"]).
ARG GO_IMAGE=golang:1.26-bookworm@sha256:ea47ee45f1284d60f9cc09cb2c3bb4f508c256b640bd8bb30342ff13d1adcb52
ARG RUNTIME_IMAGE=gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab

FROM ${GO_IMAGE} AS builder
ARG GOPROXY=https://proxy.golang.org,direct
ENV GOPROXY=${GOPROXY} CGO_ENABLED=0
WORKDIR /src

# Modules first: this layer is reused until go.mod/go.sum change.
COPY services/core/go.mod services/core/go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download

COPY services/core/ ./
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go build -trimpath -ldflags "-s -w" -o /out/ ./cmd/api ./cmd/worker ./cmd/migrate

# ---------------------------------------------------------------- runtime
FROM ${RUNTIME_IMAGE}
LABEL org.opencontainers.image.title="smartfinance-core" \
      org.opencontainers.image.description="SmartFinance core: api, worker and migrate binaries" \
      org.opencontainers.image.source="https://github.com/EyeCatchinglyStrong/SmartFinance" \
      org.opencontainers.image.vendor="SmartFinance"

WORKDIR /app
COPY --from=builder /out/api /out/worker /out/migrate /app/
# migrate looks for ./migrations relative to the working directory.
COPY --from=builder /src/migrations /app/migrations

USER 65532:65532
EXPOSE 8080
# Exec form: distroless has no shell. The worker container overrides this check
# with `/app/worker healthcheck`.
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
    CMD ["/app/api", "healthcheck"]
ENTRYPOINT ["/app/api"]
