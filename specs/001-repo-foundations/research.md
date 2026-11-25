# Research: Repo Foundations (001)

Each entry: **Decision**, **Rationale**, **Alternatives considered**. Versions are minimums pinned in `.tool-versions`. Exact patch versions are locked by `go.sum`, `uv.lock`, and `pubspec.lock`.

## R1. Toolchain pinning and the task runner

- **Decision**: A root `.tool-versions` file (read by both `mise` and `asdf`) pins Go, Python, Flutter, buf, golangci-lint, and Java. `scripts/check-toolchain.sh` reads it and fails with "need X >= vY, found vZ". The root `Makefile` is the only entry point, and each target delegates to the native tool (`go`, `uv`, `flutter`, `buf`).
- **Rationale**: Make is already on every Linux and macOS machine. `.tool-versions` is plain text, so CI (feature 002) can parse it. The clarification session chose Make.
- **Alternatives**: `just` or Taskfile (extra install). Nix flakes (steep learning curve for the team). Devcontainer only (heavy, and Android emulators don't run well inside it).

## R2. Go module and versions

- **Decision**: One module, `github.com/EyeCatchinglyStrong/SmartFinance/services/core`, with `go 1.24` as the minimum language version. Dev tools (`wire`, `protoc-gen-go`, `protoc-gen-go-grpc`, `mockery`, `golang-migrate`) are pinned with the `tool` directive in `go.mod`, so `go tool wire` works without global installs.
- **Rationale**: The constitution sets Go 1.22+ as the floor. Go 1.24 adds `tool` directives, which remove "works on my machine" tool drift. The local machine runs 1.27, which satisfies this.
- **Alternatives**: `tools.go` blank imports (older pattern, noisier). Go workspaces (not needed with one Go module).

## R3. Backend libraries

| Concern | Decision | Why |
|---|---|---|
| HTTP | `gin-gonic/gin` v1.10+ | Mandated by `backend-architecture.md` §4 |
| Validation + i18n | `go-playground/validator/v10` + `universal-translator`, catalogs in `internal/infrastructure/translation/{fa,en}.go` | §4.3; built-in `fa`/`en` translations for validator tags |
| DI | `google/wire` | §10; two injectors (`InitializeAPI`, `InitializeWorker`) |
| DB | `gorm` + `pgx/v5` driver, `search_path=core` | §6; pool from pgx |
| Migrations | `golang-migrate/v4`, run only from `cmd/migrate` | §6.4, no auto-migrate on boot |
| UUIDv7 | `google/uuid` `NewV7()`, wrapped in `kernel/uuidv7` | Maintained, RFC 9562 compliant; the wrapper keeps kernel stdlib-only at the API surface |
| Logging | stdlib `log/slog` JSON handler + `ReplaceAttr` redaction | Mandated; no extra dependency |
| Error tracking | `getsentry/sentry-go` behind `SENTRY_DSN` (empty means disabled) | Rubric item; optional at runtime |
| Tracing context | `go.opentelemetry.io/otel` propagators only (W3C `traceparent`), no exporter yet | Exporters arrive with observability work; propagation is needed now (FR-051) |
| Property tests | `pgregory.net/rapid` | Shrinking, idiomatic `testing.T` integration |
| Integration tests | `testcontainers-go` (Postgres module) | Real DB for `/readyz`; mocks only external boundaries (Art. VI) |

**Kernel purity**: `kernel/uuidv7` may import `google/uuid`. That is the single allowed third-party import in kernel, and archtest whitelists it. `kernel/money` defines its own error values (`ErrCurrencyMismatch`, `ErrOverflow`, `ErrInvalidAllocation`), and `domain/exceptions` wraps them. This fixes the §7.1 sample, which had kernel importing `exceptions` (an outward dependency).

## R4. Money semantics (INV-7)

- **Decision**: `Money{amount int64; currency Currency}`. `Currency` is a 3-letter ISO 4217 code validated against an allow-list (`IRR` now; `USD` for crypto display later). Operations: `Add`, `Sub`, `MulInt(int64)`, `Neg`, `Cmp`, `IsZero`, `Allocate(ratios []int64) ([]Money, error)`. Overflow checks use `math/bits`-style comparisons, never wrap. `Allocate` uses largest-remainder distribution so the parts always sum exactly to the total. Toman display is presentation-only: `rials / 10`, with the remainder shown only in Rial mode. Parsing accepts only integer strings with optional ASCII or Persian digits and separators; any decimal point is rejected.
- **Rationale**: Splits (feature 008), space bills, and budgets all need exact allocation. Largest-remainder is the standard for this, and property tests can check "sum equals total".
- **Alternatives**: `shopspring/decimal` (arbitrary precision, but it is a decimal type and violates the spirit of INV-7). Banker's rounding (unnecessary with integer minor units).
- **Shared vectors**: `testdata/money-format-vectors.json` at the repo root holds `{rials, toman_display_fa, rial_display_fa}` cases. Go and Dart tests both read it, so the mobile formatter (FR-036) and backend agree.

## R5. archtest design

- **Decision**: `services/core/tests/archtest` uses `golang.org/x/tools/go/packages` to load every package and assert the import matrix from `backend-architecture.md` §2 as a table-driven test. A second test walks the AST of `internal/kernel/...` and `internal/domain/...` and fails on any struct field or function signature of type `float32` or `float64` whose identifier or type name matches `(?i)amount|balance|price|money|total|limit|minor`. The model-confidence field (`confidence`) is explicitly allowed, because it is a probability, not money. A seeded "bad change" fixture package under `tests/archtest/testdata/` proves each rule fires (SC-005).
- **Alternatives**: `go-arch-lint` or `depguard` alone (they handle imports but not the float-money rule; `depguard` is still enabled in golangci-lint as a fast first line of defense).

## R6. RFC 7807 pipeline

- **Decision**: `controllers.Receive[T](c)` binds JSON, URI, and query, runs the validator, and on failure panics with a `*exceptions.ValidationError` that carries field errors. `RecoveryMiddleware` maps typed exceptions to problem documents: `ValidationError` → 422, `NotFound` → 404, `Conflict` → 409, `Unauthorized` → 401, `Forbidden` → 403, anything else → 500 with a generic message. Every document includes `type` (a URI under `https://smartfinance.ir/problems/<slug>`), localized `title`/`detail`, `status`, `instance` (the request path), `request_id`, and an optional `invalid_params[]`. Unknown routes and methods go through the same mapper via `NoRoute`/`NoMethod`. The language comes from `LocalizationMiddleware`: `fa` is the default, `en` is supported, anything else falls back to `fa`.
- **Rationale**: Follows `backend-architecture.md` §4.1–4.3 exactly. The `type` base URI is a stable identifier and does not need to resolve.

## R7. Request ID and trace propagation

- **Decision**: `RequestIDMiddleware` accepts `X-Request-Id` only if it matches `^[A-Za-z0-9-]{8,64}$`; otherwise it generates a UUIDv7. The ID is put on the context, every slog record (via a context-aware handler), and the response header. The W3C `traceparent` header is extracted or created with the OTel propagator. The gRPC client interceptor forwards `x-request-id` and `traceparent` as metadata. The Python server interceptor binds both to `structlog` contextvars.

## R8. Log redaction (INV-2)

- **Decision**: One shared vector file, `testdata/pii-redaction-vectors.json`, drives both implementations. Patterns: 16-digit card numbers (with or without separators, Luhn-checked; masked to `****-****-****-1234`), Iranian IBAN (`IR` + 24 digits → `IR**…**` keeping the last 4), Iranian mobile numbers (`09\d{9}`, `+989\d{9}`, Persian digits too → keep the last 2). Go applies this in an `slog` `ReplaceAttr` on string values. Python applies it in a `structlog` processor. Persian digits are normalized before matching.
- **Rationale**: Defense in depth for logs. The full scrubber for classification payloads is feature 006/007 work; this is the logging subset.

## R9. Python AI service

- **Decision**: `services/ai` is a `uv` project (`pyproject.toml` + `uv.lock`) with a `src/smartfinance_ai` layout. Runtime dependencies: `grpcio`, `grpcio-health-checking`, `protobuf`, `structlog`, `sentry-sdk`, `pydantic-settings`. Dev dependencies: `ruff`, `mypy` (strict), `pytest`, `pytest-asyncio`, `hypothesis`, `grpcio-tools`, `mypy-protobuf`. The server uses `grpc.aio`. Health has two parts: the standard `grpc.health.v1` service on the gRPC port (for Kubernetes gRPC probes), and a tiny stdlib HTTP server on an internal port that serves `/healthz` and `/readyz` (for Compose healthchecks and parity with core). It binds the `ai` schema only through `search_path=ai` in config. No DB connection is opened in 001 except by the readiness check, and only when `SF_AI_POSTGRES_DSN` is set.
- **Alternatives**: FastAPI wrapper (adds a public-looking HTTP surface, which goes against INV-4's spirit). Poetry (the team standard is uv).

## R10. Protobuf generation

- **Decision**: `buf` v2 config at `proto/buf.yaml` with `lint: STANDARD` (no exceptions; every service ends in `Service`, matching the AI service's `ClassifierService`/`KnowledgeService`) and `breaking: WIRE_JSON` (identical to the AI service's `proto/buf.yaml`), and `breaking: FILE`. `buf.gen.yaml` uses **local** plugins only: `protoc-gen-go` and `protoc-gen-go-grpc` via `go tool`, plus `grpc_tools.protoc` and `mypy-protobuf` via `uv run` for Python. Output goes to `services/core/internal/infrastructure/grpc/gen/` and `services/ai/src/smartfinance_ai/gen/`. Generated code is committed (clarification Q1).
- **Rationale**: Remote BSR plugins need network access to buf.build, which is unreliable from Iranian networks. Local plugins are deterministic and work offline.
- **Placeholder RPC**: `smartfinance.ai.v1.DiagnosticsService/Ping`, sealed in `proto/smartfinance/ai/v1/diagnostics.proto`.

## R11. OpenAPI, Swagger UI, and the Dart client

- **Decision**: OpenAPI 3.1 lives at `services/core/api/openapi.yaml`. Swagger UI comes from vendored `swagger-ui-dist` assets embedded with `go:embed` (offline, no CDN) and served at `/docs` only when `APP_ENV != production`. The Dart client is generated with `openapi-generator` 7.x (`dart-dio` generator), using a jar that the Makefile downloads into `.tools/` with a SHA-256 check (Java is already pinned). Output goes to `apps/mobile/packages/smartfinance_api/`, committed.
- **Alternatives**: `swagger_parser` (pure Dart, but smaller community and weaker OpenAPI 3.1 support). Hand-written client (drift-prone).

## R12. Flutter app

- **Decision**: Flutter stable pinned via `.tool-versions`, Android only, `minSdk 26` (clarification Q3). Packages:
  - `flutter_riverpod` 3 + `riverpod_annotation`/`riverpod_generator`
  - `go_router`
  - `drift` + `drift_flutter` + `sqlcipher_flutter_libs`, with the database opened through `NativeDatabase` and `PRAGMA key` set before any query; on open the app checks `PRAGMA cipher_version` and fails closed if SQLCipher is not linked
  - `flutter_secure_storage` (Android Keystore-backed AES) for a 32-byte random key from `Random.secure()`
  - `flutter_localizations` + ARB files (`fa` default, `en`)
  - `very_good_analysis` lints
- Fonts: IBM Plex Sans Arabic (from `docs/design-system/fonts/`) and IBM Plex Mono, added to `docs/design-system/fonts/` under the SIL OFL and copied into `apps/mobile/assets/fonts/`.
- Theme: `lib/core/theme/receipt_tokens.dart` mirrors `DESIGN.md` 1:1, and `scripts/check-design-tokens.sh` fails if `Color(0x`, `Colors.`, `BorderRadius.circular(` with a nonzero value, or `fontFamily:` appears outside `lib/core/theme/`.
- **Missing-key behavior**: if the DB file exists but the key is missing or wrong, the app emits a `LocalVaultState.keyUnavailable` state and never deletes the file. Feature 005 designs the recovery UI.
- **Alternatives**: Bloc (rejected in Round 2). `sqflite_sqlcipher` (no drift integration). Hive (no SQL; does not fit the relational schema).

## R13. Native capture stub (ADR-0014)

- **Decision**: A Kotlin module at `apps/mobile/android/app/src/main/kotlin/ir/smartfinance/capture/` registers `MethodChannel("ir.smartfinance/capture")` with a single method, `getCapabilities` → `{smsSupported: false, notificationsSupported: false, version: 1}`, and an `EventChannel("ir.smartfinance/capture/events")` that emits nothing yet. No permissions are declared in the manifest. The Dart side wraps it in `CaptureBridge` behind a Riverpod provider with a fake for tests.

## R14. Pre-commit and editor config

- **Decision**: The `pre-commit` framework, run via `uvx pre-commit` (no global install). Hooks: trailing whitespace, end-of-file, `gofmt`/`goimports`, `ruff format` + `ruff check --fix`, `dart format`, `buf format`, `gitleaks protect --staged`, and a guard that blocks `.agents/mcp_config.json` from being staged. Heavy checks (tests, mypy, analyze) run in `make verify`, not in pre-commit, to keep commits fast. `.editorconfig` sets LF, a final newline, 2-space indent for YAML/Dart/JSON, tabs for Go, and 4 spaces for Python.

## R15. Database schema separation (INV-5) without the final schema

- **Decision**: `scripts/db/bootstrap.sql` (run once by a DB superuser, used by feature 002's Compose init) creates roles `sf_core` and `sf_ai`, schemas `core` (owned by `sf_core`) and `ai` (owned by `sf_ai`), revokes `ALL ON SCHEMA public FROM PUBLIC`, and grants nothing across schemas. `services/core/migrations/000001_baseline.up.sql` is a no-op marker (`SELECT 1;`) so `cmd/migrate up` and `down` are exercised. The AI service's migration tool is decided in feature 003 with the real `ai` tables.
- **Rationale**: Proves isolation now (an integration test asserts `sf_core` cannot `SELECT` from `ai.*`) without guessing at tables.

## R16. Readiness semantics

- **Decision**: `GET /readyz` returns 200 with `{status: "ready" | "degraded", checks: {database: "ok", ai: "ok" | "degraded"}}` or 503 with `{status: "not_ready", checks: {database: "fail", ...}}`. Each check has a 1-second timeout. Check values are only `ok`/`degraded`/`fail`, so there is no room for leaked hostnames or errors. AI degraded never causes a 503 (clarification Q2). Redis and RabbitMQ checks join when those dependencies arrive (features 005+).
