# Contracts: Repo Foundations (001)

Sealed in `/speckit-plan` (Constitution Art. II §2). The REST and RPC contracts live at their authority paths, not in this folder, so later features extend one cumulative file and `oasdiff` / `buf breaking` compare against `main`.

| Boundary | Authority file | Validated with |
|---|---|---|
| Mobile → core-api (REST) | [`services/core/api/openapi.yaml`](../../../services/core/api/openapi.yaml) | `openapi-spec-validator` (OK on 2026-11-06), `oasdiff breaking` from feature 002 |
| core-api → AI (gRPC) | [`proto/smartfinance/ai/v1/diagnostics.proto`](../../../proto/smartfinance/ai/v1/diagnostics.proto), [`proto/buf.yaml`](../../../proto/buf.yaml) | `buf lint` + `buf build` (OK on 2026-11-06) |

Internal contracts defined by this feature (consumed by other teams and features):

## 1. Make targets (consumed by feature 002 CI and all contributors)

| Target | Must do | Exit code |
|---|---|---|
| `make help` | List every target with a one-line description | 0 |
| `make setup` | Run `scripts/check-toolchain.sh`, then `go mod download`, `uv sync --frozen`, `flutter pub get`, and fetch the pinned openapi-generator jar (SHA-256 verified) | non-zero on missing or old tool |
| `make generate` | `buf generate`, `go tool wire ./...`, Dart client generation, `dart run build_runner build` | 0 |
| `make check-generated` | `make generate`, then `git diff --exit-code` on all generated paths | non-zero on drift |
| `make lint` | golangci-lint, ruff check, mypy --strict, flutter analyze, buf lint, `scripts/check-design-tokens.sh`, openapi validation | non-zero on any issue |
| `make format` / `make format-check` | gofmt/goimports, ruff format, dart format, buf format (write vs check) | check: non-zero on diff |
| `make test` | `go test ./...` (incl. archtest), `uv run pytest`, `flutter test` | non-zero on failure |
| `make test-integration` | Go tests tagged `integration` (testcontainers Postgres) | non-zero on failure; needs Docker |
| `make verify` | `format-check lint check-generated test` | aggregate |
| `make run-core-api`, `make run-ai`, `make run-mobile` | Start each service locally | n/a |
| `make migrate-up` / `make migrate-down` | Run `cmd/migrate` against `CORE_DATABASE_URL` | non-zero on failure |

Per-service targets are prefixed (`core-*`, `ai-*`, `mobile-*`, `proto-*`) so CI can run one service in isolation.

## 2. Structured log line (Go and Python)

Every log line is one JSON object with at least:

```json
{"time":"2026-11-06T15:04:05.123Z","level":"INFO","service":"core-api","env":"local","msg":"request completed","request_id":"0193...","trace_id":"4bf92f3577b34da6a3ce929d0e0e4736"}
```

- `level` ∈ `DEBUG|INFO|WARN|ERROR`. `service` ∈ `core-api|core-worker|core-migrate|ai-api|ai-worker|ai-migrate`.
- HTTP access lines add `method`, `route` (template, not raw path), `status`, `duration_ms`.
- String values pass through PII redaction (vectors: `testdata/pii-redaction-vectors.json`).
- Never logged: request/response bodies, `Authorization`, cookies, crypto addresses.

## 3. Environment variables (12-factor; `.env.example` per service)

| Var | Service | Default | Notes |
|---|---|---|---|
| `APP_ENV` | all | `local` | `local|ci|staging|production`; `production` disables `/docs` and `/v1/_examples/*` |
| `HTTP_ADDR` | core-api | `:8080` | |
| `CORE_DATABASE_URL` | core-api, core-worker | none | Runtime role `sf_core_app` (DML only); `search_path=core` enforced in code |
| `CORE_MIGRATE_DATABASE_URL` | core-migrate | none | Owner role `sf_core` (DDL) |
| `AI_GRPC_ADDR` | core-api | `localhost:50051` | |
| `SF_AI_GRPC_HOST` / `SF_AI_GRPC_PORT` | ai-api | `0.0.0.0` / `50051` | AI service settings use the `SF_AI_` prefix (Roham's PR #2 is the base) |
| `SF_AI_HEALTH_PORT` | ai-api | `8081` | internal only (new; `SF_AI_METRICS_PORT` already exists) |
| `SF_AI_POSTGRES_DSN` | ai-api | empty | runtime role `sf_ai_app`, `search_path=ai` |
| `SF_AI_MIGRATE_POSTGRES_DSN` | ai-migrate | none | Owner role `sf_ai` (DDL), from feature 003 |
| `SENTRY_DSN` | all | empty | empty = disabled, logs one INFO line |
| `LOG_LEVEL` | all | `INFO` | |

## 4. Native capture bridge (Kotlin ↔ Dart, ADR-0014)

- `MethodChannel("ir.smartfinance/capture")`
  - `getCapabilities() -> {"version": 1, "smsSupported": false, "notificationsSupported": false}`
- `EventChannel("ir.smartfinance/capture/events")`: declared, emits nothing in 001. Feature 006 defines the event payload.
- No Android permissions declared in 001.

## 5. Mobile build-time config

`--dart-define=CORE_API_BASE_URL=<url>` is the only server URL (INV-4). Default `http://10.0.2.2:8080/api` for the emulator (the local Nginx edge from feature 002 serves core-api under `/api/`). There is no AI URL key, and a unit test asserts none exists.
