# Feature Specification: Repo Foundations

**Feature Branch**: `001-repo-foundations` (work lands on `sprint1/docs/speckit-specs-and-tasks` for specs; implementation branches follow `sprint<N>/<type>/<short-description>`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "Repo foundations. Establish the SmartFinance monorepo skeleton so every team (front, back, ai, devops) can start feature work in parallel on a consistent, lint-clean base. Covers monorepo layout, core backend skeleton, AI service skeleton, mobile app skeleton, contract skeletons, observability baseline, and linters/local dev ergonomics. Out of scope: CI workflows, containers (feature 002), final database schema (feature 003), shared mobile widget library (feature 004), any user-facing screen."

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: Not applicable — no user-facing behavior. The mobile skeleton shows only a neutral placeholder route; no screen from `SCREEN_CATALOG.md` is built here.
- **Receipt design-system elements used**: Design tokens only (colors, typography scale, 0px corners) translated from `docs/design-system/DESIGN.md` into the app theme. No components.
- **Design-system additions required**: None.
- **Human designer approval**: Not applicable
- **Approver and date**: Not applicable
- **Approval evidence**: Not applicable

## Context

SmartFinance has docs, ADRs, and approved mockups, but no code. Eleven features are planned for Sprint 1 (foundations, CI, data model, UI kit, onboarding/auth, SMS ingestion, classification cascade, ledger, accounts, crypto portfolio, dashboard). Every one of them needs the same base: a fixed folder layout, one way to represent money, one error format, one log format, one place for contracts, and linters that agree. Without this base, eight engineers across four domains would each invent their own, and later features would spend their time reconciling.

The "users" of this feature are the SmartFinance engineers (frontend, backend, AI, DevOps) and the AI coding agents working alongside them.

## Clarifications

### Session 2026-11-06

Resolved with project defaults (no user input needed; each has one clear answer from the constitution, ADRs, or common practice):

- Q: Is generated code (Dart API client, gRPC stubs) committed to git or generated at build time? → A: Committed. Builds and reviews work without the generator installed, and FR-043 catches drift.
- Q: Must the core backend's readiness check fail when the AI service is down? → A: No. The cascade degrades gracefully (ADR-0005), so readiness reports AI as `degraded` but stays ready. Database failure still makes it not ready.
- Q: What is the minimum Android version? → A: Android 8.0 (API 26). Covers the large majority of Iranian devices and gives reliable Keystore-backed AES keys and notification-listener APIs.
- Q: Which task runner is the single entry point? → A: A top-level `Makefile`. It needs no extra install on Linux/macOS, and each target delegates to the per-service tool (go, uv, flutter, buf).
- Q: What language do problem documents use when the caller states no supported language? → A: Persian, as `backend-architecture.md` §4.3 requires (corrected from an earlier draft that said English).
- Q: What does the example backend endpoint do? → A: `POST /v1/_examples/money:allocate`. It splits an amount into N parts and returns them. It exercises binding, validation, a use case, the Money kernel, and a localized error, and it is only routed in non-production builds.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Clone, set up, and verify in one step (Priority: P1)

A new engineer clones the repository, runs one documented setup command and one verify command, and sees every part of the project (backend, AI service, mobile app, contracts) install its dependencies, pass lint, and pass its starter tests.

**Why this priority**: Nothing else can start until the repo installs and checks cleanly. This is the shared starting line for all teams.

**Independent Test**: On a clean machine with the documented toolchain, run the setup and verify commands from the repo root. All checks pass with no manual steps.

**Acceptance Scenarios**:

1. **Given** a fresh clone and the documented prerequisite tools, **When** the engineer runs the setup command, **Then** dependencies for all four parts install without errors.
2. **Given** a set-up repo, **When** the engineer runs the verify command, **Then** lint, format check, contract lint, architecture-boundary check, and unit tests run for every part and all pass.
3. **Given** a set-up repo, **When** the engineer runs the help/list command, **Then** they see every available task (setup, lint, format, test, generate, run) with a one-line description.
4. **Given** a missing prerequisite tool, **When** setup runs, **Then** it stops with a message naming the missing tool and its required version.

---

### User Story 2 - Backend engineer adds an endpoint in the agreed shape (Priority: P1)

A backend engineer adds a new endpoint by following the existing example: request binding and validation in one call, business logic in the use-case layer, and errors that come back as localized problem documents (Persian or English, chosen by the caller's language preference).

**Why this priority**: The backend is the shared hub for every mobile feature. A fixed pattern for requests, errors, and layering prevents rework in features 005–011.

**Independent Test**: Start the backend locally and call the health, readiness, and example endpoints. Send an invalid request and an unknown route, with Persian and English language preferences, and check the error bodies.

**Acceptance Scenarios**:

1. **Given** the backend is running, **When** a caller requests the liveness endpoint, **Then** it answers success whenever the process is up, without touching dependencies.
2. **Given** the backend is running and a required dependency is unreachable, **When** a caller requests the readiness endpoint, **Then** it answers "not ready" and names the failing check, without exposing secrets or internal addresses.
3. **Given** a request that fails validation, **When** it is sent with a Persian language preference, **Then** the response is a problem document with a Persian title and detail, a stable machine-readable type, the HTTP status, and the request ID.
4. **Given** the same invalid request with an English language preference, **Then** the problem document is in English.
5. **Given** the same invalid request with no language preference, **Then** the problem document is in Persian (default, per `backend-architecture.md` §4.3).
6. **Given** an unexpected internal failure in a handler, **When** it is triggered, **Then** the caller receives a generic problem document (no stack trace, no internal detail) and the full detail is logged with the request ID.
7. **Given** code in the inner business layer that imports an outer layer or a web framework, **When** the architecture check runs, **Then** it fails and names the offending import.

---

### User Story 3 - Everyone handles money the same way (Priority: P1)

Any engineer working with an amount uses a shared money type: whole minor units (Rials) plus a currency code. Mixing currencies, overflowing, or using fractional number types for money is rejected by tests and by the architecture check.

**Why this priority**: INV-7 is non-negotiable and money appears in nearly every later feature. Getting it right once, early, prevents rounding bugs in ledgers, budgets, and splits.

**Independent Test**: Run the money unit and property tests in the backend. Add a fractional-number money field to a domain type and confirm the architecture check fails.

**Acceptance Scenarios**:

1. **Given** two amounts in the same currency, **When** they are added or subtracted, **Then** the result is exact and in the same currency.
2. **Given** two amounts in different currencies, **When** they are added, **Then** the operation fails with a currency-mismatch error.
3. **Given** an operation that would exceed the representable range, **When** it runs, **Then** it fails with an overflow error instead of wrapping.
4. **Given** an amount of 1,250,000 Rials, **When** it is formatted for display in Tomans, **Then** it shows 125,000 Tomans with no fractional rounding error.
5. **Given** a domain or kernel type that stores money in a fractional number type, **When** the architecture check runs, **Then** it fails.

---

### User Story 4 - Mobile engineer starts a screen on a ready app shell (Priority: P2)

A frontend engineer opens the mobile app and finds: right-to-left Persian layout, the Receipt color and type tokens, bundled fonts that work offline, app-wide state and navigation set up, and an encrypted local database that opens with a key held by the device's secure key store.

**Why this priority**: Features 004–011 are mostly mobile. They need the shell, theme, and encrypted storage in place, but the shell has no user-facing value on its own.

**Independent Test**: Build and run the app on an Android emulator in airplane mode. It opens to a placeholder route in RTL with the Receipt fonts and colors, and a smoke test writes and reads a row in the encrypted local database.

**Acceptance Scenarios**:

1. **Given** the app is installed, **When** it launches with no network, **Then** it shows the placeholder route in right-to-left Persian with the bundled font (no system-font fallback).
2. **Given** a first launch, **When** the local database is opened, **Then** a random database key is created and kept in the device's secure key store, and the database file on disk is unreadable without it.
3. **Given** a later launch, **When** the database opens, **Then** the same stored key is used and earlier data is readable.
4. **Given** the theme, **When** a widget asks for a color, text style, or corner radius, **Then** it receives a Receipt token (paper, ink, stamp colors, type scale, 0px corners) and no hard-coded values exist outside the theme.
5. **Given** the app code, **When** the analyzer runs, **Then** it reports zero issues.
6. **Given** the app code, **When** it is searched for any network path to the AI service, **Then** none exists; the only configured server is the core backend (INV-4).

---

### User Story 5 - Contracts are the single source of truth (Priority: P2)

Engineers define backend-to-mobile endpoints in one REST contract file and backend-to-AI calls in one RPC contract package. Server stubs and the mobile API client are generated from those files, and contract lint and breaking-change checks run locally.

**Why this priority**: Contract-first (INV-10, Constitution Art. II) lets backend, mobile, and AI work in parallel. The skeleton must exist before feature 005 seals its first real contract.

**Independent Test**: Run the generate command, then the contract lint and breaking-change commands. Open the interactive API documentation page in a non-production run of the backend.

**Acceptance Scenarios**:

1. **Given** the REST contract file with the health endpoints, **When** generation runs, **Then** the mobile API client is regenerated and compiles, and running generation twice in a row produces no diff.
2. **Given** the RPC contract package, **When** generation runs, **Then** the AI service server stub and the backend client stub are regenerated and compile.
3. **Given** a change that removes a field from a published contract, **When** the breaking-change check runs against the main branch, **Then** it fails and names the field.
4. **Given** the backend running in a non-production environment, **When** an engineer opens the API documentation page, **Then** it renders the current REST contract.
5. **Given** the backend running in production mode, **When** the API documentation page is requested, **Then** it is not served.

---

### User Story 6 - AI engineer starts on a typed, tested service (Priority: P2)

An AI engineer finds a Python service with strict type checking, lint, a test runner, structured logs, health checks, and an RPC server that starts and answers a placeholder call defined in the contract package. The service exposes no public endpoint other than its RPC port and health checks.

**Why this priority**: Feature 007 (classification cascade) builds directly on it. On its own it delivers no user value.

**Independent Test**: Start the AI service locally, call its health check and the placeholder RPC from the backend's generated client, and run its lint, type check, and tests.

**Acceptance Scenarios**:

1. **Given** the AI service is running, **When** the backend's generated client calls the placeholder RPC, **Then** it receives a valid response.
2. **Given** the AI service code, **When** lint and strict type checking run, **Then** both report zero issues.
3. **Given** a request carrying a trace ID, **When** the AI service logs while handling it, **Then** each log line is structured JSON containing that trace ID.

---

### User Story 7 - Logs and errors are traceable across services (Priority: P3)

When something fails, an engineer can follow one request from the backend into the AI service using a single request/trace ID that appears in every structured log line, and unexpected errors reach the error tracker when it is configured.

**Why this priority**: Needed for debugging from feature 005 onward and for the observability rubric items, but nothing breaks without it in the first days.

**Independent Test**: Send a request with and without an incoming request ID. Check that logs in both services share one ID and that the response echoes it. Trigger a forced error with the error tracker configured to a test target.

**Acceptance Scenarios**:

1. **Given** a request with no request ID, **When** the backend handles it, **Then** it generates one, includes it in every log line and the response header, and forwards it to the AI service.
2. **Given** a request that already carries a valid request ID, **Then** the backend reuses it.
3. **Given** the error tracker is not configured, **When** the services start, **Then** they run normally and log that error tracking is disabled.
4. **Given** a log statement that would include a card number, IBAN, or phone number, **When** it is written, **Then** the value is masked in the log output.

---

### Edge Cases

- A contributor's toolchain version is older than required: setup and verify fail fast with the required version, not with an obscure compile error.
- Generated code is edited by hand: the verify command detects that regenerated output differs from the committed output.
- An incoming request ID is malformed or too long: it is replaced with a fresh one, not logged as-is.
- The `Accept-Language` header names an unsupported language or is malformed: Persian (the default) is used.
- The device secure key store is unavailable or the stored key is lost (e.g. app data cleared): the app does not silently create a new empty database over unreadable data; it reports a recoverable error state to a hook the onboarding feature (005) will handle.
- The AI service is down: backend liveness stays healthy and readiness stays ready, with the AI check reported as `degraded`.
- A money value arrives from outside as a fractional or non-numeric string: parsing fails with a validation problem document, never rounds.

## Requirements *(mandatory)*

### Functional Requirements

**Repository layout & ergonomics**

- **FR-001**: The repository MUST follow the target layout in `AGENTS.md` §2: `services/core`, `services/ai`, `apps/mobile`, `proto/`, `docs/`, `.specify/`, with the backend API contract at `services/core/api/openapi.yaml`.
- **FR-002**: The repository MUST provide a single top-level `Makefile` as the task entry point with at least: `setup`, `lint`, `format`, `test`, `generate`, `verify` (all checks), and per-service `run` targets, plus a listing of all targets.
- **FR-003**: The repository MUST pin required toolchain versions in a committed file and the setup task MUST check them.
- **FR-004**: The repository MUST provide shared editor settings (indentation, line endings, final newline) and pre-commit hooks that run fast formatters and linters on changed files.
- **FR-005**: The repository MUST document setup, verify, and the folder layout in a top-level contributor guide.

**Backend skeleton**

- **FR-010**: The backend MUST be split into domain, use-case, infrastructure, presentation, and kernel layers with the dependency rules in `docs/architecture/backend-architecture.md` §2, and MUST provide three entry points: API server, background worker, and migration runner.
- **FR-011**: An automated architecture check MUST fail when an inner layer imports an outer layer, when domain or kernel imports a web, database, or messaging framework, or when a money-bearing type in domain or kernel uses a fractional number type.
- **FR-012**: The kernel MUST provide: a money type (signed 64-bit integer minor units + ISO 4217 code, with checked add, subtract, multiply-by-integer, compare, and allocation that splits an amount into parts summing exactly to the total); time-ordered UUIDv7 generation; and an injectable clock.
- **FR-013**: The money type MUST reject cross-currency arithmetic and overflow with explicit errors and MUST be covered by property-based tests (associativity, allocation sum equals total, no overflow wrap).
- **FR-014**: The API server MUST bind and validate requests through one shared helper and MUST convert all errors, including recovered panics, into RFC 7807 problem documents with a stable `type`, `title`, `status`, `detail`, `instance`, and request ID.
- **FR-015**: Problem document `title` and `detail` MUST be localized to Persian or English from the caller's language preference, defaulting to Persian (`backend-architecture.md` §4.3); translations live in message catalogs, not in handler code.
- **FR-016**: Dependency wiring MUST be compile-time generated, with separate wiring for the API server and the worker so the API process never connects to the message broker.
- **FR-017**: The backend MUST include one example endpoint and use case (`POST /v1/_examples/money:allocate`, routed in non-production builds only) that exercises binding, validation, a use case, the Money kernel, and a localized error, as the copy-from reference for later features.
- **FR-018**: Database schemas `core` and `ai` MUST be separate, with the backend configured to use only `core` (INV-5). The migration runner MUST exist and run an empty baseline; real tables come in feature 003.
- **FR-019**: Money MUST cross every API boundary as `{amount_minor: <int64 as decimal string>, currency: <ISO 4217>}`; JSON numbers MUST NOT carry money. Allocation MUST use the largest-remainder method; ties go to the earlier index in the input order.
- **FR-019a**: `docs/architecture/backend-architecture.md` §7.1 MUST be updated so its sample shows kernel defining its own errors (kernel imports the standard library only, plus the UUID library as the one recorded exception).

**AI service skeleton**

- **FR-020**: The AI service MUST be a Python 3.12 project with locked dependencies, lint, strict type checking, and a test runner, all passing.
- **FR-021**: The AI service MUST start an RPC server generated from the contract package that serves one placeholder health/echo method, and MUST expose no other network interface except health checks.
- **FR-022**: The AI service MUST be configured to use only the `ai` database schema (INV-5).

**Mobile skeleton**

- **FR-030**: The mobile app MUST target Android 8.0 (API 26) or newer, launch in right-to-left Persian by default, and bundle its fonts so no font loads from the network.
- **FR-031**: The mobile app MUST expose Receipt design tokens (colors, type scale, numerals style, 0px radius) through one theme; lint MUST flag hard-coded colors outside the theme.
- **FR-032**: The mobile app MUST set up app-wide state management and declarative routing (decision recorded as ADR-0015) with one placeholder route.
- **FR-033**: The mobile app MUST open an encrypted local database whose key is generated on first launch and stored in the platform secure key store; a smoke test MUST prove write-then-read and that the file is not readable without the key.
- **FR-034**: The mobile app MUST include a stub native capture module (no permissions requested, no SMS read yet) with a defined channel boundary so feature 006 only fills it in (ADR-0014).
- **FR-035**: The mobile app MUST have exactly one configured server base URL, pointing at the core backend (INV-4), set per build environment.
- **FR-036**: The mobile app MUST include a money formatting helper that converts integer Rials to Tomans/Rials display strings with Persian digits and grouping, using integer arithmetic only. In Toman mode, amounts not divisible by 10 MUST be truncated toward zero for display, with the exact Rial amount available in Rial mode. No rounding up.

**Contracts**

- **FR-040**: The REST contract MUST be OpenAPI 3.1, describe at least the liveness, readiness, and example endpoints, and define the shared problem-document schema.
- **FR-041**: The RPC contracts MUST live in a versioned package `smartfinance.ai.v1` with lint and breaking-change configuration.
- **FR-042**: The generate task MUST produce the mobile API client from the REST contract, and the AI server stub and backend client stub from the RPC contract; output MUST be deterministic. Deterministic means a second consecutive run produces a zero-byte `git diff`. Every generator and plugin version MUST be pinned in a committed file.
- **FR-043**: Generated code MUST be committed to git, and the verify task MUST fail if committed generated code differs from freshly generated code.
- **FR-044**: The backend MUST serve interactive API documentation of the REST contract in non-production environments only.
- **FR-045**: Messages in the AI RPC package MUST NOT carry any user identifier (user ID, phone, device ID). This applies to every future change to the package (INV-4).
- **FR-046**: Non-production means `APP_ENV` is `local`, `ci`, or `staging`. In `production`, `/docs` and `/v1/_examples/*` MUST return a 404 problem document.

**Observability baseline**

- **FR-050**: Backend and AI service MUST write structured JSON logs with timestamp, level, service, environment, message, and request/trace ID.
- **FR-051**: The backend MUST accept or generate a request ID per request, echo it in a response header, and propagate it (with W3C trace context) to the AI service.
- **FR-052**: Both services MUST expose liveness (process only) and readiness (dependencies) endpoints; readiness output MUST not contain secrets or connection strings. The rubric paths `/live` (alias of liveness), `/ready` (alias of readiness), and `/health` (readiness plus a per-dependency summary) MUST also be served. Successful health requests MUST NOT be written to the access log. For the core backend, an unreachable database makes it not ready, while an unreachable AI service is reported as `degraded` and does not make it not ready.
- **FR-053**: Both services and the mobile app MUST report unhandled errors to an error tracker when one is configured, and MUST run normally when it is not. Backend, AI, and mobile events MUST be distinguishable (separate projects or a `service` tag), and backend events MUST include the request URL template and `request_id` (and the user ID once feature 005 adds authentication). The mobile app MUST NOT send breadcrumbs that contain on-screen text or SMS content.
- **FR-054**: A log redaction step MUST mask card numbers, IBANs, and phone numbers before log lines are written (INV-2).
- **FR-055**: Logs MUST NEVER contain request or response bodies, `Authorization` headers, cookies, crypto addresses, or the local database key, whether redacted or not.
- **FR-056**: Error-tracker events MUST pass through the same redaction as logs and MUST NOT include request bodies or headers.
- **FR-057**: The AI service's internal health port MUST NOT be published outside the service network. Its only network surfaces are the gRPC port and that health port.
- **FR-058**: Pre-commit hooks MUST finish in under 15 seconds on a typical change. Tests, type checks, and the mobile analyzer run in `verify`, not in pre-commit.

### Key Entities

- **Money**: An exact amount in integer minor units (Rials) plus an ISO 4217 currency code. Never fractional.
- **Problem Document**: Standard error response with type, localized title/detail, status, instance, and request ID.
- **Request/Trace ID**: Correlation identifier created at the backend edge and carried through logs and service calls.
- **Contract**: The REST contract file and the RPC contract package from which clients and stubs are generated.
- **Local Database Key**: A random secret created on the device, held in the secure key store, and used to unlock the encrypted local database.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new engineer goes from fresh clone to a passing verify run in under 30 minutes using only the contributor guide (excluding toolchain download time).
- **SC-002**: The full verify run completes in under 10 minutes on a typical developer laptop (baseline: 8 cores, 16 GB RAM, SSD, warm dependency caches). Cold-cache runs are measured and reported, not gated.
- **SC-003**: 100% of the four parts (backend, AI service, mobile app, contracts) pass lint, type/analysis checks, and tests on the first verify run after setup.
- **SC-004**: An engineer can add a new backend endpoint following the example in under 1 hour, touching only the contract, one use case, one handler, and wiring.
- **SC-005**: Every intentional layering violation, fractional-money field, and contract field removal in a seeded "bad change" test is caught by the checks (0 misses).
- **SC-006**: 100% of backend error responses in tests are problem documents in the requested language, and 0 contain stack traces or internal addresses.
- **SC-007**: The mobile app launches to its placeholder route in airplane mode with the bundled font, and the encrypted database smoke test passes on an Android emulator.
- **SC-008**: Money kernel code reaches at least 95% statement coverage, business-logic packages (kernel, domain, use cases; AI servicers) at least 80%, and overall starter code at least 75%, with HTML coverage reports produced (rubric #9, #52).
- **SC-009**: A written test strategy (`docs/testing/strategy.md`) explains test levels, how to run each locally, test data rules (synthetic only), and any intentionally uncovered code (rubric #53).

## Assumptions

- Stack choices are already decided by the constitution, ADRs, and the Sprint 1 planning session: Go 1.22+ with Gin, GORM/pgx, Google Wire for the backend; Python 3.12 with uv, ruff, mypy for AI; Flutter/Dart with Riverpod + go_router, drift + SQLCipher for mobile; buf for protobuf; OpenAPI 3.1. This spec names them only where the user input required it; the plan will apply them.
- Riverpod + go_router is the agreed mobile state/navigation choice; ADR-0015 records it in this feature.
- Error tracking uses a Sentry-compatible service; it is optional at runtime and off by default locally.
- Only `IBM Plex Sans Arabic` is in `docs/design-system/fonts/` today. `IBM Plex Mono` (needed by DESIGN.md for addresses and codes) is open-licensed and will be added to the bundle in this feature.
- CI workflows, container images, and Compose belong to feature 002. This feature only has to make every check runnable locally with one command, so 002 can call the same commands.
- Real database tables and seed data belong to feature 003. This feature sets up schema separation and an empty baseline migration only.
- The mobile capture module is a stub. Requesting SMS/notification permissions and parsing belong to features 005 and 006.
- Target developer machines are Linux or macOS. Windows is supported only through WSL.
- No real financial data appears in code, fixtures, or examples; all examples use synthetic values.
