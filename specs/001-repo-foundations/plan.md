# Implementation Plan: Repo Foundations

**Branch**: `001-repo-foundations` (implementation on `sprint1/feat/repo-foundations`, cut from `main`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-repo-foundations/spec.md`

## Summary

Create the monorepo skeleton that all ten later Sprint 1 features build on: a layered Go `core` service (kernel Money/UUIDv7/clock, Gin + `Receive[T]` + localized RFC 7807, Wire, archtest), a typed Python AI gRPC service, an Android Flutter shell (Riverpod + go_router, RTL, Receipt tokens, SQLCipher vault with a Keystore key, capture stub), sealed REST and gRPC contract skeletons with deterministic code generation, a structured logging, request-ID, redaction, and health baseline, and one `make verify` that runs every check locally. CI and containers (002), real tables (003), and widgets (004) are out of scope. Technical choices are in [research.md](research.md).

## Technical Context

**Language/Version**: Go ≥ 1.24 (module `go 1.24`; local 1.27 OK) · Python 3.12 · Dart/Flutter stable (pinned in `.tool-versions`) · Kotlin (Android Gradle default) · Protobuf 3 · OpenAPI 3.1

**Primary Dependencies**: Gin, validator/v10 + universal-translator, Wire, GORM + pgx/v5, golang-migrate, google/uuid, sentry-go, OTel propagators, rapid, testcontainers-go · grpcio (aio), grpcio-health-checking, structlog, sentry-sdk, pydantic-settings, hypothesis · flutter_riverpod 3, go_router, drift + sqlcipher_flutter_libs, flutter_secure_storage, very_good_analysis · buf (local plugins), openapi-generator `dart-dio`

**Storage**: PostgreSQL 16 with schemas `core` (role `sf_core`) and `ai` (role `sf_ai`), baseline migration only · on device, SQLCipher-encrypted SQLite via drift

**Testing**: `go test` (+ `rapid` property tests, archtest, `integration` build tag with testcontainers) · `pytest` + `hypothesis` · `flutter test` + `integration_test` on an emulator · shared JSON vectors in `testdata/` for money formatting and PII redaction

**Target Platform**: Linux containers for services (built in 002) · Android 8.0+ (API 26) · dev machines on Linux/macOS (Windows via WSL)

**Project Type**: Monorepo: mobile app + Go API/worker + Python gRPC service + contracts

**Performance Goals**: `make verify` < 10 min on a laptop (SC-002) · `/healthz` does no I/O · readiness checks time out at 1 s each

**Constraints**: INV-2 (log redaction), INV-4 (single server URL in the app; AI has no public surface), INV-5 (schema/role isolation), INV-7 (int64 money everywhere; archtest guard), offline-capable mobile shell, offline-capable tooling (no CDN fonts/Swagger assets, no remote buf plugins)

**Scale/Scope**: ~4 deployables, ~120 skeleton files, 1 example endpoint, 1 placeholder RPC, 1 placeholder route

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Rule | Status | Evidence |
|---|---|---|
| Art. I: single-domain tags | PASS (enforced at /speckit-tasks) | Work splits cleanly: `[back]` core, `[ai]` AI service, `[front]` mobile, `[devops]` Makefile/toolchain/pre-commit/bootstrap SQL |
| Art. II §1: lifecycle | PASS | specify → clarify → plan done; tasks next |
| Art. II §2: contracts sealed in plan | PASS | `services/core/api/openapi.yaml` (validated), `proto/smartfinance/ai/v1/diagnostics.proto` + `proto/buf.yaml` (`buf lint` OK) |
| Art. III: doc hierarchy | PASS w/ note | Follows `backend-architecture.md` §2–§11. One sample deviation fixed: §7.1 kernel importing `exceptions` (outward dependency); kernel now defines its own errors (research R3) |
| Art. IV: git | PASS | Implementation branch `sprint1/feat/repo-foundations` from `main`; scopes `core|ai|app|proto|ci|docs` |
| Art. V INV-1/INV-3 | N/A here | No SMS handling; vault provides the encrypted system of record |
| Art. V INV-2 | PASS | Log redaction with shared vectors (R8) |
| Art. V INV-4 | PASS | One `CORE_API_BASE_URL`; test asserts there is no AI URL; AI exposes gRPC + internal health only |
| Art. V INV-5 | PASS | `bootstrap.sql` roles/schemas; integration test proves `sf_core` cannot read `ai` |
| Art. V INV-6 | N/A | No predictions yet |
| Art. V INV-7 | PASS | `kernel/money` int64; `MinorUnits` as string on the wire; archtest float guard; Dart formatter integer-only |
| Art. V INV-8/INV-9 | N/A | |
| Art. V INV-10 | PASS | `buf breaking: FILE` configured; oasdiff wired in 002 |
| Art. VI §1: TDD, mock only external | PASS | Real Postgres via testcontainers; fakes only for clock, UUID, and the capture platform channel |
| Art. VI §2: linters | PASS | golangci-lint, ruff, mypy strict, flutter analyze, buf lint all in `make lint` |
| Art. VII: design governance | PASS | Tokens only, copied 1:1 from `DESIGN.md`; token-guard script; no screen built; no approval needed |

**Post-design re-check (after Phase 1)**: PASS. No new violations. Complexity Tracking is empty.

## Project Structure

### Documentation (this feature)

```text
specs/001-repo-foundations/
├── spec.md
├── plan.md              # this file
├── research.md          # R1–R16 decisions
├── data-model.md        # Money, ProblemDocument, RequestContext, HealthReport, LocalVault, schemas
├── quickstart.md        # validation runbook
├── contracts/README.md  # points to sealed authority files + internal contracts (make, logs, env, capture channel)
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
.tool-versions  .editorconfig  .pre-commit-config.yaml  .gitignore  Makefile  CONTRIBUTING.md
scripts/
├── check-toolchain.sh
├── check-design-tokens.sh
└── db/bootstrap.sql                 # roles sf_core/sf_ai, schemas core/ai, no cross grants
testdata/
├── money-format-vectors.json        # shared Go ↔ Dart
└── pii-redaction-vectors.json       # shared Go ↔ Python
docs/architecture/adr/0015-flutter-riverpod-go-router.md
docs/design-system/fonts/ibm-plex-mono-{400,500}.ttf (+ OFL.txt, fonts.css update)

proto/
├── buf.yaml  buf.gen.yaml
└── smartfinance/ai/v1/diagnostics.proto        # SEALED

services/core/
├── api/openapi.yaml                             # SEALED
├── cmd/{api,worker,migrate}/main.go
├── bootstrap/{config.go,bootstrap.go,constants.go}
├── internal/
│   ├── kernel/{money,uuidv7,clock}/
│   ├── domain/{entities,enums,exceptions,ports}/
│   ├── usecase/examples/allocate.go
│   ├── infrastructure/
│   │   ├── persistence/{postgres.go,unit_of_work.go,repository_factory.go}
│   │   ├── grpc/{client.go,interceptors.go,gen/}
│   │   ├── translation/{fa.go,en.go}
│   │   ├── logger/{logger.go,redact.go}
│   │   ├── health/checks.go
│   │   └── sentry/sentry.go
│   └── presentation/
│       ├── controllers/{receive.go,respond.go,problem.go,v1/examples_controller.go,system_controller.go}
│       ├── middleware/{recovery.go,request_id.go,localization.go,access_log.go}
│       ├── docs/{swagger.go,swagger-ui/}        # go:embed, non-prod only
│       └── routes/routes.go
├── wire/{sets.go,wire_api.go,wire_worker.go,wire_gen.go}
├── tests/{archtest/,testutils/}
├── migrations/000001_baseline.{up,down}.sql
├── .golangci.yml  .env.example  go.mod  go.sum

services/ai/
├── pyproject.toml  uv.lock  .env.example
├── src/smartfinance_ai/
│   ├── __main__.py  config.py  server.py  health_http.py
│   ├── logging.py  redact.py  interceptors.py  sentry.py
│   ├── servicers/diagnostics.py
│   └── gen/                                     # committed, from proto
└── tests/

apps/mobile/
├── pubspec.yaml  analysis_options.yaml  l10n.yaml
├── assets/fonts/
├── lib/
│   ├── main.dart  app.dart
│   ├── core/{theme/receipt_tokens.dart,theme/receipt_theme.dart,money/,config/app_config.dart,router/,l10n/}
│   ├── data/local/{vault.dart,app_database.dart}
│   └── platform/capture_bridge.dart
├── packages/smartfinance_api/                   # generated Dart client, committed
├── android/app/src/main/kotlin/ir/smartfinance/capture/CapturePlugin.kt
├── test/  integration_test/vault_smoke_test.dart
```

**Structure Decision**: Matches the target tree in `AGENTS.md` §2 and `backend-architecture.md` §3. Additions: `scripts/`, `testdata/` (cross-language vectors), `presentation/docs` (Swagger), `infrastructure/{health,sentry}`, and `apps/mobile/packages/smartfinance_api`.

## Implementation Phases (input for /speckit-tasks)

1. **Repo setup** `[devops]`: toolchain pin + check script, Makefile skeleton, `.editorconfig`, `.gitignore`, pre-commit, `bootstrap.sql`, shared `testdata/` vectors, CONTRIBUTING.
2. **Contracts → codegen** `[back]`/`[ai]`/`[front]`: `buf.gen.yaml` with local plugins; Go stubs; Python stubs; Dart client from OpenAPI; `check-generated`.
3. **Core kernel (TDD first)** `[back]`: money (+ property tests, vectors), uuidv7, clock.
4. **Core HTTP pipeline** `[back]`: exceptions, translation catalogs, Receive/Respond/Problem, middleware chain, NoRoute/NoMethod, example use case + controller, health/readiness, Swagger non-prod, Wire injectors, cmd entry points, migrate baseline, logger + redaction, Sentry, gRPC client + Ping wiring.
5. **Core guards** `[back]`: archtest (imports + float money + seeded bad fixtures), golangci-lint config (depguard mirror), integration tests (readiness + schema isolation).
6. **AI service** `[ai]`: uv project, config, structlog JSON + redaction, interceptor (request ID/trace), DiagnosticsService servicer, gRPC health, internal HTTP health, Sentry, tests, mypy strict.
7. **Mobile shell** `[front]`: Flutter project (API 26), fonts, Receipt tokens/theme, token guard, l10n fa/en RTL, Riverpod + go_router placeholder route, AppConfig (single URL + no-AI test), money formatter (vectors), vault state machine + drift DB + smoke test, capture bridge (Kotlin + Dart + fake). ADR-0015 `[front]`.
8. **Design asset** `[design]`: add IBM Plex Mono (OFL) to `docs/design-system/fonts/` and `fonts.css`.
9. **Close-out** `[devops]`: `make verify` green from a clean clone; timing recorded against SC-001/SC-002.

## Risks

| Risk | Mitigation |
|---|---|
| Flutter/Dart not installed on the lead's machine (found during planning) | `make setup` names it; install before Phase 7 |
| `sqlcipher_flutter_libs` vs drift version skew | Pin together; `cipher_version` check fails closed |
| openapi-generator jar download blocked | Mirror URL override env var plus SHA-256 check; jar cached in `.tools/` |
| Wire + generics friction | Keep generic `Receive[T]` outside Wire graphs (plain function) |

## Complexity Tracking

None.
