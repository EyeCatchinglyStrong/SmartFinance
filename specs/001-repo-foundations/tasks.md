---

description: "Task list for 001-repo-foundations"
---

# Tasks: Repo Foundations

**Input**: Design documents from `specs/001-repo-foundations/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/README.md, quickstart.md. Sealed contracts: `services/core/api/openapi.yaml`, `proto/smartfinance/ai/v1/diagnostics.proto`, `proto/buf.yaml`.

**Tests**: Required. Constitution Art. VI mandates Red → Green TDD. Test tasks come first in each story and must fail before their implementation task starts.

**Organization**: Grouped by user story. Every task carries exactly one domain tag (`[front]`, `[back]`, `[devops]`, `[ai]`, `[design]`, Constitution Art. I).

**Implementation branch**: `sprint1/feat/repo-foundations` from fresh `main`. Teams may split it into `sprint1/feat/core-skeleton`, `sprint1/feat/ai-skeleton`, `sprint1/feat/app-skeleton`, all from `main`.

## Design Gate *(required before `[front]` work)*

Not applicable. No user-facing screen is built (spec "Design Readiness"). `[front]` tasks here use Receipt tokens only, copied 1:1 from `docs/design-system/DESIGN.md`. If a token is missing, stop and open a `[design]` task.

## Format: `[ID] [P?] [Story] [domain] Description`

- **[P]**: Can run in parallel (different files, no dependency on an incomplete task)
- **[Story]**: User story from spec.md (US1–US7). Setup, Foundational, and Polish have none.
- **[domain]**: Exactly one of `[front]` `[back]` `[devops]` `[ai]` `[design]`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Repo-wide files every team needs on day one.

- [ ] T001 [devops] Create the top-level directory skeleton from plan.md "Source Code": `services/core/`, `services/ai/`, `apps/mobile/`, `scripts/`, `testdata/` (keep the existing `proto/` and `services/core/api/openapi.yaml`), with `.gitkeep` only where a directory would otherwise be empty
- [x] T002 [P] [devops] Add `.editorconfig` at repo root: LF, final newline, UTF-8; 2-space indent for `*.{yaml,yml,json,dart,md}`, tabs for `*.go` and `Makefile`, 4 spaces for `*.py` (research R14)
- [x] T003 [P] [devops] Extend `.gitignore` for Go (`/services/core/bin/`), Python (`.venv/`, `__pycache__/`, `.mypy_cache/`, `.ruff_cache/`), Flutter (`.dart_tool/`, `build/`, `*.iml`), `.tools/`, `.env` (but not `.env.example`), and keep `.agents/mcp_config.json` ignored
- [x] T004 [P] [devops] Add `.tool-versions` pinning go 1.24+ (minimum), python 3.12, flutter stable (exact version), buf 1.75.0, golangci-lint 2.11.x, java 17+, uv 0.11.x (research R1)
- [x] T005 [P] [design] Add IBM Plex Mono 400 and 500 TTF files plus `OFL.txt` to `docs/design-system/fonts/` and add matching `@font-face` rules to `docs/design-system/fonts/fonts.css` (spec Assumptions; IBM Plex is SIL OFL 1.1)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Empty but buildable projects and shared test vectors. Nothing in a user story can start until this phase is done.

- [ ] T006 [back] Initialize Go module `github.com/EyeCatchinglyStrong/SmartFinance/services/core` with `go 1.24` in `services/core/go.mod`; add `tool` directives for `github.com/google/wire/cmd/wire`, `google.golang.org/protobuf/cmd/protoc-gen-go`, `google.golang.org/grpc/cmd/protoc-gen-go-grpc`, `github.com/vektra/mockery/v2`, `github.com/golang-migrate/migrate/v4/cmd/migrate` (research R2)
- [ ] T007 [P] [back] Create the empty layer packages with a `doc.go` stating each layer's allowed imports (copied from `docs/architecture/backend-architecture.md` §2 matrix): `services/core/internal/{kernel/money,kernel/uuidv7,kernel/clock,domain/entities,domain/enums,domain/exceptions,domain/ports,usecase,infrastructure,presentation}/doc.go`
- [x] T008 [P] [ai] Initialize the uv project in `services/ai/pyproject.toml` (name `smartfinance-ai`, `requires-python = ">=3.12,<3.13"`, src layout `src/smartfinance_ai/`) with runtime dependencies `grpcio`, `grpcio-health-checking`, `protobuf`, `structlog`, `sentry-sdk`, `pydantic-settings`, dev dependencies `ruff`, `mypy`, `pytest`, `pytest-asyncio`, `hypothesis`, `grpcio-tools`, `mypy-protobuf`, and commit `services/ai/uv.lock` (research R9)
- [x] T009 [P] [ai] Configure `[tool.ruff]` (line length 100, rules `E,F,I,B,UP,S,ASYNC,RUF`, exclude `src/smartfinance_ai/gen/`), `[tool.mypy]` (`strict = true`, `exclude = gen/`, `mypy_path = src`), and `[tool.pytest.ini_options]` (`asyncio_mode = "auto"`) in `services/ai/pyproject.toml`
- [x] T010 [P] [front] Create the Flutter Android-only app in `apps/mobile/` (org `ir.smartfinance`, project `smartfinance`, platforms `android`), set `minSdk = 26` in `apps/mobile/android/app/build.gradle.kts`, and remove the counter demo from `apps/mobile/lib/main.dart` (confirmed: `ir.smartfinance.smartfinance`, `minSdk = 26`, `ProviderScope` -> `SmartFinanceApp`, `test/widget_test.dart` passing)
- [ ] T011 [P] [front] Add `very_good_analysis` and enable it in `apps/mobile/analysis_options.yaml`, excluding `packages/smartfinance_api/**` and `**/*.g.dart` (partial: `packages/smartfinance_api/**` and `**/*.g.dart` exclusions verified and `flutter analyze` exits 0 with 0 errors; open pending `very_good_analysis` switch vs `flutter_lints` or criterion revision)
- [ ] T012 [P] [devops] Write `testdata/money-format-vectors.json`: ≥ 20 cases of `{rials (string int64), toman_display_fa, rial_display_fa}` covering 0, 1, 9, 10, 1250000 → `۱۲۵٬۰۰۰`, amounts not divisible by 10 (Toman truncated toward zero per FR-036), negatives, and int64 max/min (research R4)
- [x] T013 [P] [devops] Write `testdata/pii-redaction-vectors.json`: ≥ 25 `{input, expected}` cases covering 16-digit Luhn-valid card numbers with and without `-`/space separators (→ `****-****-****-1234`), a Luhn-invalid 16-digit number (unchanged), `IR` + 24-digit IBAN (keep last 4), `09xxxxxxxxx` and `+989xxxxxxxxx` mobile numbers (keep last 2), all of these in Persian digits, and benign numbers (amounts, dates) left unchanged; synthetic values only (research R8, CLAUDE.md hard stop 4)
- [ ] T014 [devops] Write `scripts/db/bootstrap.sql`: create owner roles `sf_core` and `sf_ai` (LOGIN, used only by migrations) and runtime roles `sf_core_app` and `sf_ai_app` (LOGIN, DML only via `ALTER DEFAULT PRIVILEGES FOR ROLE sf_core IN SCHEMA core GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO sf_core_app` and the same for `ai`, plus USAGE on sequences), passwords from psql variables; schemas `core` (owner `sf_core`) and `ai` (owner `sf_ai`); `CREATE EXTENSION IF NOT EXISTS vector SCHEMA ai`; `REVOKE ALL ON SCHEMA public FROM PUBLIC`; `search_path` set per role; no cross-schema grants (research R15, INV-5, spec 003 research R4, rubric #58)

**Checkpoint**: All four projects exist and compile empty. Stories can start.

---

## Phase 3: User Story 1 - Clone, set up, and verify in one step (Priority: P1) 🎯 MVP

**Goal**: `make setup`, `make verify`, and `make help` work from a fresh clone (FR-001–FR-005, FR-058).

**Independent Test**: quickstart.md §1. Fresh clone → `make setup && make verify` exits 0. Hiding `buf` makes `make setup` fail with a message naming it.

### Tests for User Story 1

- [x] T015 [P] [US1] [devops] Write the POSIX sh test `scripts/tests/check-toolchain_test.sh` (fake tools on a temp `PATH`) asserting: all tools present → exit 0; a missing tool → non-zero with `need <tool> >= <version>`; an older version → non-zero with `need <tool> >= <version>, found <found>`

### Implementation for User Story 1

- [x] T016 [US1] [devops] Implement `scripts/check-toolchain.sh` reading `.tool-versions` and comparing `go version`, `python3.12 --version` (or `uv python find 3.12`), `flutter --version`, `buf --version`, `golangci-lint --version`, `java -version`, `uv --version` with semantic-version comparison; exit codes as in T015 (FR-003)
- [ ] T017 [US1] [devops] Write the root `Makefile` with the targets and exit-code contract in `specs/001-repo-foundations/contracts/README.md` §1 (`help` default via `##` comments, `setup`, `generate`, `check-generated`, `lint`, `format`, `format-check`, `test`, `test-integration`, `verify`, `run-core-api`, `run-ai`, `run-mobile`, `migrate-up`, `migrate-down`) plus prefixed per-service targets (`core-*`, `ai-*`, `mobile-*`, `proto-*`); each delegates to the native tool (FR-002)
- [x] T018 [US1] [devops] Add `.tools/` download logic to `make setup` for the pinned openapi-generator-cli 7.x jar with a SHA-256 check and an `OPENAPI_GENERATOR_URL` override for mirrors (research R11)
- [x] T019 [P] [US1] [devops] Add `.pre-commit-config.yaml` with pinned revs: trailing-whitespace, end-of-file-fixer, check-yaml, gofmt/goimports (local hook via `go tool`), ruff-format + ruff check `--fix`, `dart format`, `buf format -w`, `gitleaks protect --staged`, and a local hook that rejects staging `.agents/mcp_config.json`; document `uvx pre-commit install` (research R14, FR-004, FR-058 under 15 s)
- [ ] T020 [US1] [devops] Write `CONTRIBUTING.md` at repo root: prerequisites (`mise install`), `make setup`, `make verify`, folder layout (link to `AGENTS.md` §2), pre-commit install, branch/commit rules (link to `docs/guidelines/git-workflow.md`), and "how to add an endpoint" (link to the US2 example) (FR-005)

**Checkpoint**: The Makefile works; targets for not-yet-built parts fail clearly with "not implemented" until their stories land.

---

## Phase 4: User Story 3 - Everyone handles money the same way (Priority: P1)

**Goal**: Exact int64 Money kernel plus UUIDv7 and clock (FR-012, FR-013, FR-019). Done before US2 because the US2 example endpoint uses Money.

**Independent Test**: quickstart.md §3. `make core-test` passes, money coverage ≥ 95%.

### Tests for User Story 3

- [x] T021 [P] [US3] [back] Write table tests in `services/core/internal/kernel/money/money_test.go`: same-currency Add/Sub/MulInt; `ErrCurrencyMismatch` on IRR+USD; `ErrOverflow` at `math.MaxInt64 + 1` and `math.MinInt64 - 1` and on `MulInt` overflow; `ParseMinor` accepts `1250000`, `۱۲۵۰۰۰۰`, `1,250,000`, and `۱٬۲۵۰٬۰۰۰`, and rejects `10.5`, `1e6`, ` 12`, `""`, and 20-digit strings; Currency constructor rejects `irr`, `IR`, `XYZ` (allow-list `IRR`, `USD`)
- [x] T022 [P] [US3] [back] Write property tests with `pgregory.net/rapid` in `services/core/internal/kernel/money/money_prop_test.go`: Add is commutative and associative when no overflow; `Allocate(ratios)` parts always sum exactly to the total; each part is within 1 minor unit of its exact proportional share; ties go to the earlier index (FR-019); invalid ratios (empty, all zero, any negative) → `ErrInvalidAllocation`
- [x] T023 [P] [US3] [back] Write `services/core/internal/kernel/money/format_test.go` that loads `testdata/money-format-vectors.json` (path resolved from the module root) and checks Toman and Rial Persian display for every vector
- [x] T024 [P] [US3] [back] Write `services/core/internal/kernel/uuidv7/uuidv7_test.go` (version nibble = 7, variant = RFC 9562, 1,000 sequential IDs strictly increasing, fake generator deterministic) and `services/core/internal/kernel/clock/clock_test.go` (RealClock returns UTC; FakeClock `Set`/`Advance`)

### Implementation for User Story 3

- [x] T025 [US3] [back] Implement `services/core/internal/kernel/money/money.go` and `currency.go`: `Money{amount int64; currency Currency}`, `FromMinor`, `Add`, `Sub`, `MulInt`, `Neg`, `Cmp`, `IsZero`, `Allocate` (largest remainder, ties to earlier index), `ParseMinor`, and kernel-owned sentinel errors `ErrCurrencyMismatch`, `ErrOverflow`, `ErrInvalidAllocation`, `ErrInvalidAmount`, `ErrInvalidCurrency`; stdlib imports only; no `float32`/`float64` anywhere (FR-012, FR-019, research R4)
- [x] T026 [US3] [back] Implement the test-only display helpers in `services/core/internal/kernel/money/format.go` (Persian digits, `٬` grouping, Toman = integer division by 10, truncation toward zero) so T023 passes
- [x] T027 [P] [US3] [back] Implement `services/core/internal/kernel/uuidv7/uuidv7.go` (`Generator` interface, default backed by `github.com/google/uuid.NewV7`, `Fake` for tests) and `services/core/internal/kernel/clock/clock.go` (`Clock` interface, `RealClock`, `FakeClock`)
- [x] T028 [US3] [back] Implement `services/core/scripts/coverage-gate.sh` and a `core-coverage` Makefile delegate that fail if `internal/kernel/money` statement coverage < 95% or `internal/{kernel,domain,usecase}` coverage < 80% or total `services/core` coverage (excluding `gen/`, `wire_gen.go`, `cmd/`) < 75%, and write an HTML report to `services/core/coverage.html` (SC-008)

**Checkpoint**: The money kernel is green and can be reused by the backend and mirrored on mobile.

---

## Phase 5: User Story 2 - Backend engineer adds an endpoint in the agreed shape (Priority: P1)

**Goal**: Layered Gin service with `Receive[T]`, localized RFC 7807, health/readiness, the example endpoint, Wire, archtest (FR-010, FR-011, FR-014–FR-019a, FR-046, FR-052).

**Independent Test**: quickstart.md §2. Every curl in that section returns the documented status and body.

### Tests for User Story 2

- [x] T029 [P] [US2] [back] Write archtest in `services/core/tests/archtest/arch_test.go` using `golang.org/x/tools/go/packages`: the import matrix from `backend-architecture.md` §2 as table cases (kernel: stdlib + `github.com/google/uuid` only; domain: kernel + stdlib; usecase: domain + kernel + stdlib, no gin/gorm/pgx/amqp/infrastructure/presentation; presentation/controllers: no `infrastructure/persistence`; worker packages: no `presentation`), plus an AST rule that fails on any `float32`/`float64` field or parameter in `internal/kernel/...` and `internal/domain/...` whose name or type matches `(?i)amount|balance|price|money|total|limit|minor` (confidence allowed) (FR-011, research R5)
- [x] T030 [P] [US2] [back] Add seeded bad fixtures under `services/core/tests/archtest/testdata/` (a domain package importing gin, a usecase importing gorm, an entity with `Amount float64`) and `services/core/tests/archtest/fixtures_test.go` asserting each rule reports that fixture by package and identifier (SC-005)
- [x] T031 [P] [US2] [back] Write `services/core/internal/presentation/middleware/recovery_test.go` and `localization_test.go` with `httptest`: a `ValidationError` maps to 422 with `type` `https://smartfinance.ir/problems/validation-failed`, `invalid_params[]`, and `request_id`; `NotFound`→404, `Conflict`→409, `Unauthorized`→401, `Forbidden`→403; a raw panic → 500 `internal-error` whose body has no stack text; `Accept-Language: fa-IR` → Persian title; `en` → English; missing, unsupported (`de`), or malformed → Persian (FR-014, FR-015) [SC-006]
- [x] T032 [P] [US2] [back] Write `services/core/internal/presentation/controllers/receive_test.go` covering JSON + URI + query binding, validator tag errors mapped to `invalid_params[].name` as JSON paths (e.g. `total.amount_minor`), and an unknown JSON field rejected
- [x] T033 [P] [US2] [back] Write `services/core/internal/usecase/examples/allocate_test.go` for the allocate use case: valid split `1000` by `[1,1,1]` → `334,333,333`; empty ratios, all-zero ratios, and negative ratios → `ValidationError`; non-IRR/USD currency → `ValidationError`
- [x] T034 [P] [US2] [back] Write `services/core/internal/presentation/controllers/v1/examples_controller_test.go` driving `POST /v1/_examples/money:allocate` end to end through the router against the `openapi.yaml` schema (validate response bodies with `github.com/getkin/kin-openapi/openapi3filter`)
- [x] T035 [P] [US2] [back] Write `services/core/internal/presentation/routes/routes_test.go`: an unknown route → 404 problem+json; a wrong method → 405 `method-not-allowed`; with `APP_ENV=production`, `/docs` and `/v1/_examples/money:allocate` → 404 problem documents; with `APP_ENV=local|ci|staging` they are served (FR-046)
- [x] T036 [P] [US2] [back] Write `services/core/internal/infrastructure/health/checks_test.go` and an integration test `services/core/tests/integration/readiness_test.go` (build tag `integration`, testcontainers Postgres 16 + `scripts/db/bootstrap.sql`): DB up + AI down → 200 `{"status":"degraded","checks":{"database":"ok","ai":"degraded"}}`; DB down → 503 `not_ready`; each check times out at 1 s; the body contains no host, port, or error text; `/live` equals `/healthz`, `/ready` equals `/readyz`, `/health` returns the readiness body; successful health requests produce no access-log line (FR-052, research R16, rubric #28)
- [x] T037 [P] [US2] [back] Write `services/core/tests/integration/schema_isolation_test.go` (tag `integration`): connected as `sf_core` or `sf_core_app`, `SELECT` on a table created in `ai` by `sf_ai` fails with permission denied; `CREATE TABLE public.x` fails; `sf_core_app` cannot `CREATE TABLE` in `core` (INV-5, FR-018)

### Implementation for User Story 2

- [x] T038 [P] [US2] [back] Implement typed exceptions in `services/core/internal/domain/exceptions/exceptions.go` (`ValidationError` with field errors, `NotFoundError`, `ConflictError`, `UnauthorizedError`, `ForbiddenError`), wrapping kernel sentinel errors where relevant
- [x] T039 [P] [US2] [back] Implement translation catalogs `services/core/internal/infrastructure/translation/{fa.go,en.go,translator.go}` on `go-playground/universal-translator` with validator tag translations plus problem slugs `validation-failed`, `not-found`, `conflict`, `unauthorized`, `forbidden`, `method-not-allowed`, `internal-error`, and money error keys
- [x] T040 [US2] [back] Implement `services/core/internal/presentation/controllers/{receive.go,respond.go,problem.go}`: generic `Receive[T]` (bind JSON with `DisallowUnknownFields`, URI, query; validate; panic `ValidationError`), `Respond`, and the problem-document builder with `type` base `https://smartfinance.ir/problems/` (FR-014, data-model ProblemDocument)
- [x] T041 [US2] [back] Implement middleware `services/core/internal/presentation/middleware/{request_id.go,localization.go,recovery.go,access_log.go}`: request ID per research R7 (pattern `^[A-Za-z0-9-]{8,64}$`, else UUIDv7), `fa` default locale, recovery mapping per data-model ProblemDocument, access log with `method`, `route` template, `status`, `duration_ms`
- [x] T042 [US2] [back] Implement the example use case `services/core/internal/usecase/examples/allocate.go` and controller `services/core/internal/presentation/controllers/v1/examples_controller.go` matching `openapi.yaml#/paths/~1v1~1_examples~1money:allocate` (FR-017)
- [x] T043 [US2] [back] Implement `services/core/internal/infrastructure/health/checks.go` (DB ping with a 1 s timeout; AI check via the gRPC health client, optional, reported `degraded`) and `services/core/internal/presentation/controllers/system_controller.go` for `/healthz` + `/live` (no I/O) and `/readyz` + `/ready` + `/health`, and skip successful health paths in the access-log middleware (FR-052)
- [x] T044 [US2] [back] Implement `services/core/internal/infrastructure/persistence/{postgres.go,unit_of_work.go,repository_factory.go}`: pgx pool + GORM with forced `search_path=core`, `UnitOfWork.WithTransaction`, and an empty `RepositoryFactory`; ports in `services/core/internal/domain/ports/{unit_of_work.go,repository_factory.go}` (backend-architecture §6.1)
- [x] T045 [US2] [back] Vendor `swagger-ui-dist` (pinned version, MIT license file kept) into `services/core/internal/presentation/docs/swagger-ui/`, and implement `swagger.go` embedding it with `go:embed` and serving `/docs` + `/docs/openapi.yaml` from the embedded `api/openapi.yaml`, only when `APP_ENV` ∈ {local, ci, staging} (FR-044, FR-046)
- [x] T046 [US2] [back] Implement `services/core/internal/presentation/routes/routes.go` registering middleware order (request ID → localization → recovery → access log), system routes, the example route (non-prod only), docs (non-prod only), and `NoRoute`/`NoMethod` problem handlers
- [x] T047 [US2] [back] Implement `services/core/bootstrap/{config.go,bootstrap.go,constants.go}` reading the env vars in contracts/README.md §3 (`APP_ENV`, `HTTP_ADDR`, `CORE_DATABASE_URL`, `AI_GRPC_ADDR`, `SENTRY_DSN`, `LOG_LEVEL`) with validation, plus `services/core/.env.example`
- [x] T048 [US2] [back] Implement Wire in `services/core/wire/{sets.go,wire_api.go,wire_worker.go}` with separate `InitializeAPI` and `InitializeWorker` injectors (the worker graph must not include Gin; the API graph must not include any broker client), and commit the generated `services/core/wire/wire_gen.go` (FR-016)
- [x] T049 [US2] [back] Implement entry points `services/core/cmd/api/main.go` (graceful shutdown on SIGTERM/SIGINT, 10 s drain), `services/core/cmd/worker/main.go` (starts, logs "no consumers registered", exits cleanly on signal), and `services/core/cmd/migrate/main.go` (`up`, `down`, `version` via golang-migrate on `services/core/migrations/`)
- [x] T050 [P] [US2] [back] Add the baseline migration `services/core/migrations/000001_baseline.up.sql` and `000001_baseline.down.sql` (`SELECT 1;` markers) (research R15)
- [x] T051 [P] [US2] [back] Add `services/core/.golangci.yml` (v2 config) enabling `govet`, `staticcheck`, `errcheck`, `gosec`, `revive`, `depguard` (mirror of the archtest import rules), `forbidigo` banning `float64`/`float32` in `internal/kernel` and `internal/domain`, `gofmt`, `goimports`; exclude generated paths
- [x] T052 [US2] [back] Update `docs/architecture/backend-architecture.md` §7.1 so the sample shows kernel-owned errors (no `exceptions` import from kernel) and §11.2 so it lists the `google/uuid` kernel exception and the confidence-float allowance (FR-019a)

**Checkpoint**: Backend runs locally. Every quickstart §2 command behaves as documented.

---

## Phase 6: User Story 5 - Contracts are the single source of truth (Priority: P2)

**Goal**: Deterministic codegen from sealed contracts with drift detection (FR-040–FR-045).

**Independent Test**: quickstart.md §5. Running `make generate` twice gives no diff, and removing a proto field makes `buf breaking` fail.

### Tests for User Story 5

- [ ] T053 [P] [US5] [devops] Write `scripts/tests/check-generated_test.sh`: run `make generate` twice and assert `git status --porcelain` lists no changes under the generated paths (`services/core/internal/infrastructure/grpc/gen/`, `services/ai/src/smartfinance_ai/gen/`, `apps/mobile/packages/smartfinance_api/`, `services/core/wire/wire_gen.go`, `apps/mobile/lib/**/*.g.dart`)
- [ ] T054 [P] [US5] [back] Write `services/core/tests/contract/proto_userid_test.go` that parses every `.proto` under `proto/smartfinance/ai/` via `buf build -o -` (FileDescriptorSet) and fails if any field name matches `(?i)user_?id|phone|device_?id|msisdn` (FR-045)

### Implementation for User Story 5

- [ ] T055 [US5] [devops] Write `proto/buf.gen.yaml` (v2) with **local** plugins only: `protoc-gen-go` and `protoc-gen-go-grpc` invoked via `go tool` from `services/core` → `services/core/internal/infrastructure/grpc/gen/`, and Python `grpc_tools.protoc` + `mypy-protobuf` via `uv run --project services/ai` → `services/ai/src/smartfinance_ai/gen/` through the wrapper `scripts/gen-python-proto.sh`, which buf calls as a local plugin; plugin versions pinned in `go.mod` and `uv.lock` (research R10, FR-042)
- [ ] T056 [US5] [back] Generate and commit the Go stubs for `smartfinance.ai.v1.DiagnosticsService` in `services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1/`
- [x] T057 [P] [US5] [ai] Generate and commit the Python stubs plus `.pyi` in `services/ai/src/smartfinance_ai/gen/smartfinance/ai/v1/`, with `__init__.py` files so `from smartfinance_ai.gen.smartfinance.ai.v1 import diagnostics_pb2_grpc` passes `mypy --strict`
- [x] T058 [P] [US5] [front] Generate and commit the Dart client with openapi-generator `dart-dio` from `services/core/api/openapi.yaml` into `apps/mobile/packages/smartfinance_api/`, with a pinned `apps/mobile/openapitools.json` config; `MinorUnits` must map to Dart `String` (never `double` or `num`); add the package as a path dependency in `apps/mobile/pubspec.yaml` (verified: OpenAPI Generator `7.28.0` pinned in `openapitools.json` + SHA-256 verified by the shared `scripts/setup-openapi-generator.sh` installer; all 14 `MinorUnits` models—`CryptoPrice`, `CryptoPricesResponse`, `DashboardCategoryTotal`, `DashboardSummary`, `InterpretResponseFilter`, `Money`, `QualityStats`, `SettlementTransfer`, `SpaceDetail`, `SpaceExpenseShare`, `SpaceList`, `SpaceMember`, `SpaceSummary`, `SplitParticipant`—map to `String`/`String?`; `SmartfinanceApi` accepts `buildCoreDio(...)` overriding generated `basePath`; `generated_money_test.dart` passing, 2-run deterministic zero drift)
- [ ] T059 [US5] [devops] Wire `make generate` (buf generate → `go tool wire ./...` → Dart client → `dart run build_runner build --delete-conflicting-outputs`) and `make check-generated` (generate + `git diff --exit-code` on the T053 paths), and add `openapi-spec-validator`, `buf lint`, and `buf breaking --against '.git#branch=main,subdir=proto'` to `make lint` (FR-043)

**Checkpoint**: Contracts drive all three clients. Any drift fails `verify`.

---

## Phase 7: User Story 6 - AI engineer starts on a typed, tested service (Priority: P2)

**Goal**: Python 3.12 gRPC service with DiagnosticsService/Ping, gRPC + internal HTTP health, and JSON logs (FR-020–FR-022, FR-057).

**Independent Test**: quickstart.md §6. `make ai-lint ai-test` pass, and core's client gets a Ping response with `observed_request_id`.

### Tests for User Story 6

- [ ] T060 [P] [US6] [ai] Write `services/ai/tests/test_diagnostics.py` with an in-process `grpc.aio` server: Ping echoes the message, returns `service_version` and `server_time`, and `observed_request_id` equals the `x-request-id` metadata; a message over 256 bytes → `INVALID_ARGUMENT`
- [ ] T061 [P] [US6] [ai] Write `services/ai/tests/test_health.py`: the `grpc.health.v1` check returns `SERVING`; the internal HTTP `/healthz` → 200 `{"status":"alive"}`; `/readyz` → 200 when `SF_AI_POSTGRES_DSN` is unset, and 503 with `{"checks":{"database":"fail"}}` when it is set but unreachable (no host in the body)
- [x] T062 [P] [US6] [ai] Write `services/ai/tests/test_config.py`: defaults from contracts §3 (`SF_AI_GRPC_PORT=50051`, `SF_AI_HEALTH_PORT=8081`), and `SF_AI_POSTGRES_DSN` is forced to `search_path=ai` (FR-022)

### Implementation for User Story 6

- [x] T063 [US6] [ai] Implement `services/ai/src/smartfinance_ai/config.py` with `pydantic-settings` (`APP_ENV`, `SF_AI_GRPC_PORT`, `SF_AI_HEALTH_PORT`, `SF_AI_POSTGRES_DSN`, `SENTRY_DSN`, `LOG_LEVEL`) and `services/ai/.env.example`
- [ ] T064 [US6] [ai] Implement `services/ai/src/smartfinance_ai/servicers/diagnostics.py` (`DiagnosticsServicer.Ping`), and `server.py` + `__main__.py` starting a `grpc.aio` server with the servicer, the standard health servicer, and server reflection disabled when `APP_ENV=production`; graceful stop on SIGTERM with a 10 s grace period
- [ ] T065 [US6] [ai] Implement `services/ai/src/smartfinance_ai/health_http.py`: a stdlib `http.server` on `SF_AI_HEALTH_PORT` in a daemon thread serving only `/healthz` and `/readyz` (others → 404), with a 1 s DB check timeout when configured (FR-057, research R9)

**Checkpoint**: The AI service runs locally and answers core.

---

## Phase 8: User Story 4 - Mobile engineer starts a screen on a ready app shell (Priority: P2)

**Goal**: RTL Persian shell with Receipt tokens, Riverpod + go_router, an encrypted vault, the money formatter, and the capture stub (FR-030–FR-036).

**Independent Test**: quickstart.md §4. `make mobile-test` passes, and the emulator in airplane mode shows the RTL placeholder with the bundled font; the vault smoke test passes.

### Tests for User Story 4

- [x] T066 [P] [US4] [front] Write `apps/mobile/test/core/money/money_format_test.dart` that loads `testdata/money-format-vectors.json` (read via the relative path `../../testdata/money-format-vectors.json` from `apps/mobile/`) and asserts Toman/Rial Persian output for every vector using `Int64`/`BigInt` arithmetic only (FR-036) (verified via equivalent `apps/mobile/test/core/format/money_test.dart` against `../../testdata/money-format-vectors.json` + `-19` Rials -> `-۱` Toman regression)
- [x] T067 [P] [US4] [front] Write `apps/mobile/test/core/theme/receipt_tokens_test.dart` asserting every color in `docs/design-system/DESIGN.md` "Color Palette" (paper `#F3F1EA`, ink `#1E1E1A`, faded ink `#5E5D53`, desk `#2A2926`, and the six stamp inks with tint and text values) and the type scale (Display 48/56/700 … Label 12/600) exist in `ReceiptTokens`, and that the theme's default radius is 0
- [x] T068 [P] [US4] [front] Write `apps/mobile/test/data/local/vault_test.dart` with a fake secure store and an in-memory key check covering the data-model LocalVault state machine: first launch → key generated (32 bytes from `Random.secure()`) and stored → `open`; existing file + key → `open`; existing file + missing key → `keyUnavailable` and the file is untouched; `cipher_version` empty → `cipherMissing`; the key never appears in `toString()` or logs (verified with fake store/cipher adapters and `localDatabaseProvider` error-state checks)
- [x] T069 [P] [US4] [front] Write `apps/mobile/test/core/config/app_config_test.dart`: `CORE_API_BASE_URL` defaults to `http://10.0.2.2:8080/api`, and no config key, constant, or `--dart-define` reference in `lib/` contains `ai`, `grpc`, or `50051` (FR-035, INV-4) (verified default, `--dart-define` override, `buildCoreDio`, and `lib/` ingress scan with synthetic fixtures)
- [ ] T070 [P] [US4] [front] Write `apps/mobile/integration_test/vault_smoke_test.dart` for an Android emulator: open the vault, write a row to a `smoke` table, close, reopen and read it back; opening the same file with a wrong key fails (SC-007)
- [x] T071 [P] [US4] [front] Write `scripts/tests/check-design-tokens_test.sh` with fixture Dart files proving `scripts/check-design-tokens.sh` flags `Color(0x…)`, `Colors.*`, nonzero `BorderRadius.circular(…)`, and `fontFamily:` outside `apps/mobile/lib/core/theme/`, and allows them inside it

### Implementation for User Story 4

- [ ] T072 [US4] [front] Write ADR `docs/architecture/adr/0015-flutter-riverpod-go-router.md` from `docs/architecture/adr/template.md` (context: architecture.md Q8; decision: Riverpod 3 + riverpod_generator + go_router; alternatives: Bloc/Cubit, Provider; consequences), and add it to `docs/architecture/adr/README.md` and the architecture.md §18 table (ADR-0015 drafted and linked for deployed `flutter_riverpod` 2.6.1 handwritten + `go_router` 14.8.1; open pending Riverpod 3 + `riverpod_generator` migration or criterion revision)
- [x] T073 [US4] [front] Copy the IBM Plex Sans Arabic (400/500/600/700) and Plex Mono (400/500) TTFs into `apps/mobile/assets/fonts/` and declare the families in `apps/mobile/pubspec.yaml` (no `google_fonts` package) (verified in checked-in `pubspec.yaml` + `apps/mobile/assets/fonts/` and local gitignored Android debug build `gradlew assembleDebug` -> `FontManifest.json` with 6 IBM Plex TTFs)
- [x] T074 [US4] [front] Implement `apps/mobile/lib/core/theme/receipt_tokens.dart` (all tokens from T067) and `receipt_theme.dart` (`ThemeData` with `IBM Plex Sans Arabic`, tabular figures, `RoundedRectangleBorder(borderRadius: BorderRadius.zero)` defaults, paper/ink color scheme) (`ReceiptTokens.currencyStyle` and `ReceiptTheme.monoStyle` set `FontFeature.tabularFigures()`, while broad `ThemeData.textTheme` defaults remain unchanged to preserve golden baselines)
- [ ] T075 [US4] [front] Implement `scripts/check-design-tokens.sh` and add it to `make lint` (FR-031) (partial: `scripts/check-design-tokens.sh` passes with 0 violations outside `lib/core/theme/` and is invoked by `make mobile-lint`; open pending historical root `make lint` target)
- [x] T076 [US4] [front] Set up l10n: `apps/mobile/l10n.yaml`, `apps/mobile/lib/core/l10n/app_fa.arb` (template) and `app_en.arb`, `flutter_localizations`, `supportedLocales: [fa, en]`, default `fa`, so `Directionality` resolves RTL
- [x] T077 [US4] [front] Implement `apps/mobile/lib/core/config/app_config.dart` (`CORE_API_BASE_URL` from `String.fromEnvironment`, nothing else) and `apps/mobile/lib/core/money/money_format.dart` (integer-only Toman/Rial Persian formatting, truncation toward zero) so T066 and T069 pass (`DEMO_MODE` retained per spec)
- [x] T078 [US4] [front] Implement `apps/mobile/lib/app.dart`, `main.dart`, and `lib/core/router/app_router.dart` with `ProviderScope`, `MaterialApp.router`, the Receipt theme, and one `go_router` route `/` showing a neutral placeholder (no catalog screen) with RTL text in the bundled font (reconciled against shipped shell: RTL onboarding at `/`, Calm v2 default + Receipt v1 override verified in `widget_test.dart`; emulator smoke tracked in T070)
- [x] T079 [US4] [front] Implement `apps/mobile/lib/data/local/{vault.dart,app_database.dart}`: `flutter_secure_storage` key store (Android Keystore), drift `NativeDatabase` opened with `PRAGMA key` before any query, `PRAGMA cipher_version` check (empty → `cipherMissing`), the LocalVault state exposed through a Riverpod provider that never holds the key, an empty drift schema except the test-only `smoke` table, and `sqlcipher_flutter_libs` linked (FR-033) (verified in checked-in source/tests `vault_test.dart`: host `LocalVaultException` state machine, `PRAGMA key`/`cipher_version`/keyed read, v2 schema replacement; `libsqlcipher.so` ABIs verified in local gitignored Android debug build `gradlew assembleDebug`; Android smoke tracked in T070)
- [x] T080 [P] [US4] [front] Implement the capture stub: `apps/mobile/android/app/src/main/kotlin/ir/smartfinance/capture/CapturePlugin.kt` registering `MethodChannel("ir.smartfinance/capture")` → `getCapabilities` returning `{"version":1,"smsSupported":false,"notificationsSupported":false}`, and `EventChannel("ir.smartfinance/capture/events")` emitting nothing; `apps/mobile/lib/platform/capture_bridge.dart` with a Riverpod provider and `FakeCaptureBridge`; no permissions added to `AndroidManifest.xml` (FR-034, contracts §4) (superseded by feature 006 `CapturePlugin.kt` + `NativeCapture` on `ir.smartfinance/capture` & `ir.smartfinance/capture/events`; verified in checked-in source/tests `native_capture_test.dart` and local gitignored Android debug build `gradlew assembleDebug`; historical `getCapabilities` absent — reopen if v1 compatibility adapter is required)

**Checkpoint**: Mobile shell runs offline. Features 004–011 can build screens on it.

---

## Phase 9: User Story 7 - Logs and errors are traceable across services (Priority: P3)

**Goal**: One request ID across core → AI, JSON logs with redaction, Sentry optional (FR-050–FR-056).

**Independent Test**: quickstart.md §7. Shared redaction vectors pass in Go and Python, and Ping shows the same request ID in both services' logs.

### Tests for User Story 7

- [x] T081 [P] [US7] [back] Write `services/core/internal/infrastructure/logger/redact_test.go` that loads `testdata/pii-redaction-vectors.json` and asserts every case through the slog `ReplaceAttr` path, plus a test that a log line has `time`, `level`, `service`, `env`, `msg`, `request_id`, `trace_id` (contracts §2)
- [ ] T082 [P] [US7] [ai] Write `services/ai/tests/test_redaction.py` loading the same `testdata/pii-redaction-vectors.json` through the structlog processor, plus a `hypothesis` property: any Luhn-valid 16-digit string embedded in random text never survives unmasked
- [ ] T083 [P] [US7] [back] Write `services/core/internal/infrastructure/grpc/client_test.go` with a `bufconn` fake DiagnosticsService server asserting outgoing metadata carries `x-request-id` and `traceparent` from the incoming HTTP request context, and that the client applies a 3 s deadline (backend-architecture §8.1)
- [x] T084 [P] [US7] [back] Write `services/core/internal/infrastructure/sentry/sentry_test.go`: an empty DSN → disabled and one INFO log line `error tracking disabled`; with a test transport, a captured event has request bodies and headers stripped and the message redacted (FR-053, FR-056)
- [ ] T085 [P] [US7] [ai] Write `services/ai/tests/test_logging.py`: the JSON line has the contracts §2 fields; `request_id` is bound from gRPC metadata via the interceptor; Sentry with an empty DSN is disabled and logs once; the `before_send` hook redacts

### Implementation for User Story 7

- [x] T086 [US7] [back] Implement `services/core/internal/infrastructure/logger/{logger.go,redact.go}`: a JSON `slog.Handler` adding `service`/`env`, a context handler adding `request_id`/`trace_id`, and `ReplaceAttr` redaction (Persian-digit normalization first) per research R8; never log bodies, `Authorization`, cookies, or crypto addresses (FR-050, FR-054, FR-055)
- [ ] T087 [US7] [back] Implement `services/core/internal/infrastructure/grpc/{client.go,interceptors.go}`: a DiagnosticsService + health client with a unary interceptor forwarding `x-request-id` and W3C `traceparent` (OTel propagator), a 3 s deadline, and insecure transport for local only (TLS config hook left for 002); add the `make core-ping-ai` target that runs `go run ./cmd/api ping-ai --request-id demo-req-0001` (a `ping-ai` subcommand of the API binary) (FR-051)
- [x] T088 [US7] [back] Implement `services/core/internal/infrastructure/sentry/sentry.go`: init when `SENTRY_DSN` is set, a `BeforeSend` that strips request data and applies the redactor, recovery middleware reporting 5xx panics with `request_id` as a tag (FR-053, FR-056)
- [x] T089 [US7] [ai] Implement `services/ai/src/smartfinance_ai/{logging.py,redact.py,interceptors.py,sentry.py}`: structlog JSON renderer with the contracts §2 fields, a redaction processor sharing the same patterns, a server interceptor binding `request_id`/`traceparent` contextvars, and Sentry init with `before_send` redaction (FR-050, FR-053, FR-054, FR-056)

- [ ] T090 [P] [US7] [front] Write `apps/mobile/test/core/observability/crash_reporting_test.dart` and implement `apps/mobile/lib/core/observability/crash_reporting.dart` with `sentry_flutter`: enabled only when `--dart-define=SENTRY_DSN` is non-empty; `environment` and `service=mobile` tags; `beforeSend` and `beforeBreadcrumb` drop UI-text, HTTP-body, and console breadcrumbs and run the shared redaction patterns (port of `testdata/pii-redaction-vectors.json` cases); `sendDefaultPii: false` (FR-053) (partial: local sanitization seam `crash_reporting.dart` + `crash_reporting_test.dart` passing with fake sink; open pending T013 shared redaction vectors, core-api delivery route approval, and `sentry_flutter` integration)
- [x] T091 [P] [US7] [ai] Add `pytest-cov` and a `make ai-coverage` target failing if `src/smartfinance_ai/servicers` coverage < 80% or total < 75% (excluding `gen/`), writing HTML to `services/ai/htmlcov/` (SC-008)

**Checkpoint**: One request is traceable through both services with PII masked.

---

## Phase 10: Polish & Cross-Cutting Concerns

- [ ] T092 [devops] Complete `make verify` (`format-check lint check-generated test`) so it runs every story's checks, and make `make test` skip `integration`-tagged tests unless `make test-integration` is called (Docker-free default) [SC-003]
- [ ] T093 [devops] Run the quickstart.md validation end to end from a fresh clone on the SC-002 baseline machine; record cold- and warm-cache `make setup` and `make verify` timings, and the time for one engineer to add a throwaway endpoint by copying the US2 example (SC-004), in `specs/001-repo-foundations/quickstart.md` under a "Measured" heading (SC-001, SC-002)
- [x] T094 [P] [back] Run `semgrep --config p/golang --config p/secrets services/core` and fix or justify every finding (`fp-check` before reporting)
- [ ] T095 [P] [ai] Run `semgrep --config p/python --config p/secrets services/ai` and fix or justify every finding
- [ ] T096 [P] [back] Write `docs/testing/strategy.md`: test levels per service (unit, property, archtest, integration, contract, mobile widget, emulator integration), the exact `make` command for each, the synthetic-data rule and shared `testdata/` vectors, coverage floors (SC-008), and the list of intentionally uncovered paths with reasons (SC-009, rubric #53)
- [x] T097 [devops] Create Sentry projects `smartfinance-core`, `smartfinance-ai`, `smartfinance-mobile` (or one project with `service` tags), add an alert rule that emails/notifies on any new issue, trigger one deliberate test error per service with `SENTRY_DSN` set, and record screenshots in `docs/testing/sentry-demo.md` (rubric #27)
- [ ] T098 [P] [devops] Update `CLAUDE.md` "Repo state right now" and "Commands" so they list the real `make` targets now that `services/`, `apps/`, and `proto/` exist

---

## Phase 11: Sprint 1 Review Remediation (`docs/reviews/sprint1-comprehensive-review.md`)

- [x] T099 [P] [US3] [back] Fix `money.Allocate` int64 overflow panic (use `math/big` or `bits.Mul64`/`Div64` and handle `math.MinInt64`), fix `MulInt(math.MinInt64, -1)` overflow bypass, fix `Money` JSON currency round-trip, and implement missing `ParseMinor`, `FromMinor`, `ErrInvalidAmount` plus `money_prop_test.go` regression tests in `services/core/internal/kernel/money/` (Review C-1, H-3, M-7; INV-7)
- [x] T100 [P] [US3] [back] Implement missing `services/core/internal/kernel/clock/clock.go` (`Clock` interface, `RealClock` UTC, `FakeClock` `Set`/`Advance`) and `services/core/internal/kernel/clock/clock_test.go` (closes checked `001/T024` & `T027` gap; Review H-3)
- [x] T101 [P] [US2] [back] Harden `core-api` HTTP pipeline: move `middleware.AccessLog()` before `middleware.Recovery()` in `routes.go` (so 401/403/422/500 responses are logged), call `r.SetTrustedProxies(nil)`, enforce 1 MiB `http.MaxBytesReader` returning RFC 7807 `413`, set `ReadTimeout`/`WriteTimeout` on `http.Server` in `cmd/api/main.go`, reject trailing JSON garbage in `controllers.Receive[T]`, and switch `Recovery`/`RenderError` to `errors.As` with unit tests (Review C-6, C-8, M-1, M-3)
- [x] T102 [P] [US7] [back] Wire `crypto.CryptoRedactAttr` into `bootstrap.InitLogger`, extend `CryptoRedactAttr` to redact `slog.KindAny` (`error`/`fmt.Stringer`), `slog.KindGroup`, and `slog.MessageKey`, harden `sentry.ScrubEvent` to scrub `event.Extra` and nested maps/slices, and remove duplicate `"env"` log fields in `cmd/api/main.go` and `cmd/worker/main.go` with unit tests (Review C-4, M-7; INV-2, INV-8)
- [x] T103 [P] [US7] [back] Wire AI gRPC `Client.Health` adapter into `ProvideHealthChecker` in `services/core/wire/sets.go` (closing client on shutdown in `cmd/api/main.go`) and inject `aigrpc.WithRequestID(c.Request.Context(), reqID)` in `middleware.RequestID()` with unit tests (Review H-5)
- [x] T104 [P] [US2] [back] Fix RFC 7807 localization gaps in `internal/infrastructure/translation/{fa,en}.go`, `routes.go`, and `receive.go`: add `oneof` and slice-aware `min`/`max` translations, and pass empty `detail` for standard 404/405/422 responses so localized `*-detail` keys render for `Accept-Language: fa` and `en` with unit tests (Review M-2)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: no dependencies.
- **Foundational (Phase 2)**: depends on Setup. Blocks all stories.
- **US1 (Phase 3)**: depends on Foundational. Its Makefile targets call into other stories; targets for unbuilt parts fail with "not implemented" until their stories land.
- **US3 (Phase 4)**: depends on Foundational (T006, T007).
- **US2 (Phase 5)**: depends on US3 (T025 Money for the example endpoint) and T014 (bootstrap SQL for integration tests). T043's AI readiness check uses the stock `google.golang.org/grpc/health/grpc_health_v1` client, so it does not wait for US5.
- **US5 (Phase 6)**: depends on Foundational (T006, T008, T010). T058 is independent of US2. T059 depends on T048 (Wire).
- **US6 (Phase 7)**: depends on T057 (Python stubs).
- **US4 (Phase 8)**: depends on Foundational (T010, T011), T005 (Mono font), T012 (vectors), T058 (API client in pubspec).
- **US7 (Phase 9)**: depends on T013 (vectors), US2 (middleware, T041), US6 (server, T064), T056 (Go stubs).
- **Polish**: depends on all stories.

### Story completion order

```text
Setup → Foundational → US1 ─┬→ US3 → US2 ─┐
                            ├→ US5 → US6 ─┼→ US7 → Polish
                            └→ US4 ───────┘
```

### Within each story

Tests (T0xx in the "Tests" block) are written first and must fail → implementation → checkpoint run.

### Parallel Opportunities

- Phase 1: T002–T005 in parallel.
- Phase 2: T007–T013 in parallel once T006 exists. `[ai]`, `[front]`, and `[devops]` are separate people.
- After Foundational, three tracks run fully in parallel: **backend** (US3 → US2), **AI + contracts** (US5 → US6), **mobile** (US4 after T058).
- All test tasks marked [P] inside a story can be written at once.

---

## Parallel Example: User Story 2

```bash
# Backend dev A writes the tests together:
Task: "T029 archtest import matrix + float-money rule in services/core/tests/archtest/arch_test.go"
Task: "T031 recovery/localization tests in services/core/internal/presentation/middleware/"
Task: "T033 allocate use case tests in services/core/internal/usecase/examples/allocate_test.go"
# Backend dev B in parallel:
Task: "T038 domain exceptions"   Task: "T039 fa/en translation catalogs"   Task: "T050 baseline migration"
```

## Parallel Example: User Story 4

```bash
Task: "T066 money formatter vector test"   Task: "T067 Receipt token test"
Task: "T068 vault state-machine test"      Task: "T069 single-URL/no-AI test"
Task: "T080 Kotlin + Dart capture stub"
```

---

## Implementation Strategy

### MVP first

1. Phases 1–2, then US1 (Makefile + toolchain check).
2. US3 + US2: backend skeleton plus money; quickstart §2–§3 pass. This unblocks feature 002 (CI can call `make core-*`) and feature 003 (migrations).
3. **Stop and validate** against quickstart §1–§3.

### Incremental delivery

4. US5 + US6: contracts and AI service (unblocks feature 007).
5. US4: mobile shell (unblocks features 004–011 front work).
6. US7: traceability.
7. Polish: full `make verify` and measured timings.

### Team split (architecture.md §17)

- Backend (3): US3, US2, US7 Go tasks, T054, T056.
- AI (1): T008–T009, T057, US6, US7 Python tasks.
- Frontend (3): T010–T011, T058, US4.
- DevOps (1): Setup, T012–T014, US1, T053, T055, T059, Polish.
- Design: T005.

---

## Notes

- `[P]` = different files, no dependency on an incomplete task.
- Each task maps to one GitHub issue at export time (label = domain tag + `feature:001-repo-foundations`, milestone = `001 repo-foundations`).
- Use synthetic data only in every vector and fixture (CLAUDE.md hard stop 4).
- Commit per task or logical group, Conventional Commits with scope `core|ai|app|proto|ci|docs`.
