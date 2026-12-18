# Sprint 1 Task Distribution (proposal)

> **Superseded 2026-12-15.** Assignments here are replaced by [`sprint-plan-2026-12-16.md`](sprint-plan-2026-12-16.md). Kept for history.

Proposal for splitting the 440 Sprint 1 tasks (`specs/001`–`specs/011`) across the team. Dependencies and blockers: [`sprint1-dependencies.md`](sprint1-dependencies.md). Full list with owners: [`sprint1-assignments.csv`](sprint1-assignments.csv). Roham's existing AI work: [`roham-ai-progress.md`](roham-ai-progress.md). Not yet applied on GitHub.

## 1. How it was split

1. **Everyone stays in their role.** A person only gets tasks tagged with their role: Roham `[ai]` only; Mahziar `[devops]`; Mohammad Y. `[back]` + `[design]` + simple `[devops]`; Sadra `[back]` + simple `[devops]`; Amirhossein `[front]` + `[back]`; Sepehr, Aria, Mohammad Amin `[front]`.
2. **Own a slice, not scattered tasks.** Each person owns whole features or whole story phases, so most of their tasks depend on their own earlier tasks.
3. **Contracts remove most waiting.** Front, back, and AI build against the sealed OpenAPI/proto contracts with fakes, so a screen never waits for its endpoint to be implemented.
4. **Critical path first.** 001, 003, and 004 owners start immediately; later features start in later waves.
5. **Design is a gate.** Mohammad Yavari's design tasks unblock 14 front tasks; approve them early.
6. **Mohammad Amin gets about half a load** in one area that starts later.
7. **Simple devops** (config files, templates, docs, small scripts) goes to the feature owner or Mohammad Y./Sadra; **complex devops** (CI, images, Compose, release, emulators) stays with Mahziar.

## 2. Load summary

| Person | Role | Tasks | front | back | ai | devops | design | Careful (h) | Trust (h) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Mohammad Yavari | Backend + designer (+ simple devops) | **72** | 0 | 56 | 0 | 6 | 10 | 56–88 | 26–40 |
| Sadra Sefidgari | Backend (+ simple devops) | **62** | 0 | 44 | 0 | 18 | 0 | 56–87 | 26–41 |
| Amirhossein Rastegar | Front + back | **60** | 36 | 22 | 0 | 2 | 0 | 56–87 | 27–42 |
| Sepehr Narimani | Front | **60** | 60 | 0 | 0 | 0 | 0 | 72–112 | 34–54 |
| Aria Doostkhah | Front | **56** | 56 | 0 | 0 | 0 | 0 | 69–108 | 35–54 |
| Mohammad Amin Bahari | Front (reduced load this sprint) | **26** | 26 | 0 | 0 | 0 | 0 | 33–52 | 16–26 |
| Roham Izadidoost | AI only | **37** | 0 | 0 | 37 | 0 | 0 | 16–25 | 8–12 |
| Mahziar Mirazimi | DevOps | **67** | 0 | 0 | 0 | 67 | 0 | 60–93 | 30–46 |
| **Total** | | **440** | 178 | 122 | 37 | 93 | 10 | 417–651 | 201–314 |

Hours are **the person's own focused time** with an AI coding agent (e.g. Antigravity, Claude Code), not calendar time. See §7 for the method and calendar weeks. Roham's numbers are low because most of his tasks already exist in his open PRs; his remaining work is alignment and data. Rebalance after week 1 using real progress.

## 3. Waves (order of work)

| Wave | Features | Starts when |
|---|---|---|
| 1 | 001, 002 + all design mockups + start-anytime data tasks | now |
| 2 | 003, 004 | 001 skeletons merged |
| 3 | 005, 006, 010 | 003 repositories + 004 kit/routes merged (backend parts can start after 003 server tables) |
| 4 | 007 | 006 pipeline + 005 API client (AI service work already well advanced) |
| 5 | 008, 009, 011 | 007 picker/corrections; 008 providers for 009/011 |

Waves overlap: owners start their next wave's Setup/Foundational and test-writing tasks while waiting.

## 4. Per person

### Mohammad Yavari — Backend + designer (+ simple devops) (72 tasks · careful ≈ 70 h · trust ≈ 32 h)

**Owns**: Design gates (all new mockups and re-approvals), 001 backend kernel + HTTP/error pipeline (US2/US3), 003 data model server side + docs, 010 crypto proxy (backend), small doc tasks in 004/008/011.

**Start with**: 001/T005, 001/T021, 001/T022, 001/T023, 001/T024, 001/T025

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 1 | 001/T005 | design | design | 0.6 | 0.1 | Add IBM Plex Mono 400 and 500 TTF files plus OFL.txt to docs/design-system/fonts/ and … |
| 1 | 001/T021 | back | M | 0.9 | 0.4 | Write table tests in services/core/internal/kernel/money/money_test.go: same-currency … |
| 1 | 001/T022 | back | M | 0.9 | 0.4 | Write property tests with pgregory.net/rapid in … |
| 1 | 001/T023 | back | data | 1.5 | 0.8 | Write services/core/internal/kernel/money/format_test.go that loads … |
| 1 | 001/T024 | back | M | 0.9 | 0.4 | Write services/core/internal/kernel/uuidv7/uuidv7_test.go (version nibble = 7, variant … |
| 1 | 001/T025 | back | L | 1.8 | 0.8 | Implement services/core/internal/kernel/money/money.go and currency.go: Money{amount … |
| 1 | 001/T026 | back | M | 0.9 | 0.4 | Implement the test-only display helpers in … |
| 1 | 001/T027 | back | M | 0.9 | 0.4 | Implement services/core/internal/kernel/uuidv7/uuidv7.go (Generator interface, default … |
| 1 | 001/T028 | back | M+ | 1.3 | 0.7 | Implement services/core/scripts/coverage-gate.sh and a core-coverage Makefile delegate … |
| 1 | 001/T029 | back | M+ | 1.3 | 0.7 | Write archtest in services/core/tests/archtest/arch_test.go using … |
| 1 | 001/T030 | back | M+ | 1.3 | 0.7 | Add seeded bad fixtures under services/core/tests/archtest/testdata/ (a domain package … |
| 1 | 001/T031 | back | M | 0.9 | 0.4 | Write services/core/internal/presentation/middleware/recovery_test.go and … |
| 1 | 001/T032 | back | M | 0.9 | 0.4 | Write services/core/internal/presentation/controllers/receive_test.go covering JSON + … |
| 1 | 001/T033 | back | M | 0.9 | 0.4 | Write services/core/internal/usecase/examples/allocate_test.go for the allocate use … |
| 1 | 001/T034 | back | M | 0.9 | 0.4 | Write services/core/internal/presentation/controllers/v1/examples_controller_test.go … |
| 1 | 001/T035 | back | M | 0.9 | 0.4 | Write services/core/internal/presentation/routes/routes_test.go: an unknown route → 404 … |
| 1 | 001/T036 | back | M+ | 1.3 | 0.7 | Write services/core/internal/infrastructure/health/checks_test.go and an integration … |
| 1 | 001/T037 | back | M | 0.9 | 0.4 | Write services/core/tests/integration/schema_isolation_test.go (tag integration) … |
| 1 | 001/T038 | back | M | 0.9 | 0.4 | Implement typed exceptions in services/core/internal/domain/exceptions/exceptions.go … |
| 1 | 001/T039 | back | M | 0.9 | 0.4 | Implement translation catalogs … |
| 1 | 001/T040 | back | M | 0.9 | 0.4 | Implement … |
| 1 | 001/T041 | back | M | 0.9 | 0.4 | Implement middleware … |
| 1 | 001/T042 | back | M | 0.9 | 0.4 | Implement the example use case services/core/internal/usecase/examples/allocate.go and … |
| 1 | 001/T043 | back | L | 1.8 | 0.8 | Implement services/core/internal/infrastructure/health/checks.go (DB ping with a 1 s … |
| 1 | 001/T044 | back | M | 0.9 | 0.4 | Implement … |
| 1 | 001/T045 | back | M+ | 1.3 | 0.7 | Vendor swagger-ui-dist (pinned version, MIT license file kept) into … |
| 1 | 001/T046 | back | M | 0.9 | 0.4 | Implement services/core/internal/presentation/routes/routes.go registering middleware … |
| 1 | 001/T047 | back | M | 0.9 | 0.4 | Implement services/core/bootstrap/{config.go,bootstrap.go,constants.go} reading the env … |
| 1 | 001/T048 | back | M+ | 1.3 | 0.7 | Implement Wire in services/core/wire/{sets.go,wire_api.go,wire_worker.go} with separate … |
| 1 | 001/T049 | back | M | 0.9 | 0.4 | Implement entry points services/core/cmd/api/main.go (graceful shutdown on … |
| 1 | 001/T050 | back | M | 0.9 | 0.4 | Add the baseline migration services/core/migrations/000001_baseline.up.sql and … |
| 1 | 001/T051 | back | M+ | 1.3 | 0.7 | Add services/core/.golangci.yml (v2 config) enabling govet, staticcheck, errcheck … |
| 1 | 001/T052 | back | S | 0.3 | 0.1 | Update docs/architecture/backend-architecture.md §7.1 so the sample shows kernel-owned … |
| 2 | 003/T001 | design | design | 0.6 | 0.1 | Review the edited docs/design-system/screens/m07_delete_confirm_modal.{html,png} … |
| 2 | 003/T003 | devops | M | 0.9 | 0.4 | Write scripts/catalog/test_gen_taxonomy.py (pytest): rejects duplicate IDs, a leaf … |
| 2 | 003/T004 | devops | L+ | 2.5 | 1.3 | Implement scripts/catalog/gen_taxonomy.py per research R6, writing … |
| 2 | 003/T005 | back | M | 0.9 | 0.4 | Add make docs-diagrams (pinned npx --yes @mermaid-js/mermaid-cli@11) that renders the … |
| 2 | 003/T006 | back | M | 0.9 | 0.4 | Replace docs/features-and-scope.md §5 table definitions with a summary plus a link to … |
| 2 | 003/T007 | back | S | 0.3 | 0.1 | Update docs/architecture/architecture.md §9.2 (replace the ERD with a link + summary of … |
| 2 | 003/T008 | back | S | 0.3 | 0.1 | Add the review table "five random mockup values → column" to … |
| 2 | 003/T009 | devops | S | 0.3 | 0.1 | Run make generate; commit the three generated taxonomy files; add a test … |
| 2 | 003/T024 | back | M+ | 1.3 | 0.7 | Write services/core/tests/integration/migrations_roundtrip_test.go (tag integration) … |
| 2 | 003/T025 | back | M | 0.9 | 0.4 | Write services/core/tests/integration/core_constraints_test.go: users.phone_hmac unique … |
| 2 | 003/T026 | back | M+ | 1.3 | 0.7 | Write services/core/tests/integration/outbox_skip_locked_test.go: two concurrent … |
| 2 | 003/T028 | back | M+ | 1.3 | 0.7 | Write core migrations services/core/migrations/000002_core_identity, 000003_core_audit … |
| 2 | 003/T029 | back | L+ | 2.5 | 1.3 | Implement domain entities … |
| 2 | 003/T030 | back | M+ | 1.3 | 0.7 | Implement GORM models and repositories in … |
| 2 | 003/T034 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md row #13 (Database design) and #58 (DB access … |
| 2 | 003/T035 | devops | S | 0.3 | 0.1 | Run quickstart §1–§4 end to end (SC-003) and record results under "Measured" in … |
| 2 | 004/T001 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c01_jalali_date_picker.{html,png}: bottom sheet with … |
| 2 | 004/T002 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c02_loading_skeleton.{html,png}: skeleton ledger rows … |
| 2 | 004/T003 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c03_empty_states.{html,png}: empty slips for the … |
| 2 | 004/T004 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c04_error_snackbar.{html,png}: inline error banner … |
| 2 | 004/T005 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c05_budget_placeholder.{html,png}: Budget tab body … |
| 2 | 004/T006 | devops | M | 0.9 | 0.4 | Add a "Components & States" table to docs/design-system/SCREEN_CATALOG.md with rows … |
| 2 | 004/T039 | back | S+ | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md row #8 (Design consistency) with links to the kit … |
| 3 | 005/T001 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c06_onboarding_auth_states.{html,png} with three … |
| 3 | 010/T002 | back | data+ | 1.5 | 0.8 | Write testdata/crypto-address-vectors.json (≥ 40 cases from public … |
| 3 | 010/T003 | back | M | 0.9 | 0.4 | Write services/core/config/crypto_tokens.yaml (USDT/USDC contracts + decimals on … |
| 3 | 010/T004 | back | L+ | 2.5 | 1.3 | Write tests against the vectors, then implement … |
| 3 | 010/T006 | back | L | 1.8 | 0.8 | Write tests (httptest providers), then implement provider adapters … |
| 3 | 010/T007 | back | L+ | 2.5 | 1.3 | Write tests, then implement cache.go (fresh 5 min / stale 24 h under … |
| 3 | 010/T008 | back | L | 1.8 | 0.8 | Write use-case tests (partial failure, stale, all-unavailable → 503, invalid address … |
| 3 | 010/T009 | back | M | 0.9 | 0.4 | Add address redaction: a slog ReplaceAttr rule and Sentry scrubbing for the crypto … |
| 3 | 010/T010 | back | M | 0.9 | 0.4 | Integration test tests/integration/crypto/proxy_test.go: 20 concurrent identical … |
| 3 | 010/T018 | devops | S | 0.3 | 0.1 | Staging check: real providers reachable from the deployment host (record latency and … |
| 3 | 010/T019 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md (#12 mocking external services, #55 rate limiting on … |
| 4 | 007/T001 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c07_feedback_consent.{html,png}: M01 footer variant … |
| 5 | 008/T001 | design | design | 0.6 | 0.1 | Create docs/design-system/screens/c08_ledger_search_and_trash.{html,png}: (a) S04 with … |
| 5 | 008/T003 | back | M+ | 1.3 | 0.7 | Add ledger_fts (FTS5 derived table, device only, owner 008) to … |
| 5 | 008/T023 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md rows #11 (ledger E2E flows), #60 (UI surface for … |
| 5 | 011/T013 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md row #11 (dashboard E2E) and #1/#64 notes (approved … |

</details>

### Sadra Sefidgari — Backend (+ simple devops) (62 tasks · careful ≈ 69 h · trust ≈ 33 h)

**Owns**: 001 contracts codegen + observability (US5/US7), 006 template catalog + bank templates, 007 Go side of classification (classify/jobs/feedback/search proxy, outbox relay, RabbitMQ), 002 repo-governance chores.

**Start with**: 001/T006, 001/T007, 001/T054, 001/T056, 001/T081, 001/T083

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 1 | 001/T006 | back | M+ | 1.3 | 0.7 | Initialize Go module github.com/EyeCatchinglyStrong/SmartFinance/services/core with go … |
| 1 | 001/T007 | back | M | 0.9 | 0.4 | Create the empty layer packages with a doc.go stating each layer's allowed imports … |
| 1 | 001/T054 | back | M | 0.9 | 0.4 | Write services/core/tests/contract/proto_userid_test.go that parses every .proto under … |
| 1 | 001/T056 | back | M | 0.9 | 0.4 | Generate and commit the Go stubs for smartfinance.ai.v1.DiagnosticsService in … |
| 1 | 001/T081 | back | data | 1.5 | 0.8 | Write services/core/internal/infrastructure/logger/redact_test.go that loads … |
| 1 | 001/T083 | back | M | 0.9 | 0.4 | Write services/core/internal/infrastructure/grpc/client_test.go with a bufconn fake … |
| 1 | 001/T084 | back | M | 0.9 | 0.4 | Write services/core/internal/infrastructure/sentry/sentry_test.go: an empty DSN → … |
| 1 | 001/T086 | back | M | 0.9 | 0.4 | Implement services/core/internal/infrastructure/logger/{logger.go,redact.go}: a JSON … |
| 1 | 001/T087 | back | L | 1.8 | 0.8 | Implement services/core/internal/infrastructure/grpc/{client.go,interceptors.go}: a … |
| 1 | 001/T088 | back | M | 0.9 | 0.4 | Implement services/core/internal/infrastructure/sentry/sentry.go: init when SENTRY_DSN … |
| 1 | 001/T094 | back | M | 0.9 | 0.4 | Run semgrep --config p/golang --config p/secrets services/core and fix or justify every … |
| 1 | 001/T096 | back | M+ | 1.3 | 0.7 | Write docs/testing/strategy.md: test levels per service (unit, property, archtest … |
| 1 | 001/T097 | devops | M | 0.9 | 0.4 | Create Sentry projects smartfinance-core, smartfinance-ai, smartfinance-mobile (or one … |
| 1 | 002/T002 | devops | M | 0.9 | 0.4 | Add root .dockerignore excluding .git, **/.env, **/node_modules, **/.venv … |
| 1 | 002/T003 | devops | L+ | 2.5 | 1.3 | Add deploy/compose/versions.env with … |
| 1 | 002/T004 | devops | M | 0.9 | 0.4 | Add deploy/compose/.env.example with the keys in contracts §4, all values … |
| 1 | 002/T005 | back | M | 0.9 | 0.4 | Add healthcheck subcommands to services/core/cmd/api/main.go (GET … |
| 1 | 002/T007 | devops | M | 0.9 | 0.4 | Write scripts/ci/tests/check-branch-name_test.sh: accepts … |
| 1 | 002/T010 | devops | M | 0.9 | 0.4 | Write .github/pull_request_template.md with the six sections and checklist in contracts … |
| 1 | 002/T011 | devops | M | 0.9 | 0.4 | Write issue forms .github/ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml} (each with a … |
| 1 | 002/T013 | devops | M | 0.9 | 0.4 | Write .github/labels.yml with every label, color, and description in contracts §5 … |
| 1 | 002/T014 | devops | M | 0.9 | 0.4 | Write .github/dependabot.yml: weekly Saturday 06:00 Asia/Tehran; ecosystems gomod … |
| 1 | 002/T017 | devops | M | 0.9 | 0.4 | Write scripts/ci/tests/contracts-breaking_test.sh using a temp git repo: no … |
| 1 | 002/T018 | devops | M | 0.9 | 0.4 | Implement scripts/ci/contracts-breaking.sh (buf breaking against … |
| 1 | 002/T027 | devops | M | 0.9 | 0.4 | Implement scripts/ci/dep-scan-python.sh with a test fixture lock in … |
| 1 | 002/T033 | devops | M | 0.9 | 0.4 | Write deploy/compose/postgres/01-bootstrap.sh, which runs scripts/db/bootstrap.sql with … |
| 1 | 002/T037 | devops | S | 0.3 | 0.1 | Update docs/architecture/architecture.md §12.1 (Local row) from restart: unless-stopped … |
| 1 | 002/T039 | devops | M | 0.9 | 0.4 | Write scripts/ci/tests/image-size-gate_test.sh with a stubbed docker buildx imagetools … |
| 1 | 002/T040 | devops | M | 0.9 | 0.4 | Implement scripts/ci/image-size-gate.sh <image-ref> <max-mb> (sums compressed layer … |
| 1 | 002/T048 | devops | M | 0.9 | 0.4 | Write .zap/rules.tsv (start empty except documented false positives) and … |
| 1 | 002/T052 | devops | S | 0.3 | 0.1 | Update CLAUDE.md "Commands" with make stack-*, make images, make apk, make … |
| 3 | 006/T001 | back | M | 0.9 | 0.4 | Write catalog/templates/banks.yaml for blubank, bank-mellat, bank-melli, bank-pasargad … |
| 3 | 006/T004 | back | S | 0.3 | 0.1 | Draft a constitution clarification PR text in … |
| 3 | 006/T005 | back | L | 1.8 | 0.8 | Write tests, then implement … |
| 3 | 006/T006 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/catalog/signer.go (JCS … |
| 3 | 006/T008 | back | M | 0.9 | 0.4 | Write integration + contract tests tests/integration/catalog/endpoints_test.go: GET … |
| 3 | 006/T009 | back | M | 0.9 | 0.4 | Implement internal/usecase/catalog/{get_taxonomy.go,get_bundle.go} … |
| 3 | 006/T013 | back | data | 1.5 | 0.8 | Write catalog/templates/ignore.yaml (ads, loan offers, OTP/2FA with purge_body: true … |
| 3 | 006/T015 | back | data | 1.5 | 0.8 | Write catalog/templates/bank-mellat.yaml: templates for purchase, ATM withdrawal … |
| 3 | 006/T016 | back | data | 1.5 | 0.8 | Write catalog/templates/bank-melli.yaml (same message-type coverage as T015) |
| 3 | 006/T017 | back | data | 1.5 | 0.8 | Write catalog/templates/blubank.yaml (SMS and in-app notification formats) |
| 3 | 006/T018 | back | data | 1.5 | 0.8 | Write catalog/templates/bank-pasargad.yaml (SMS + Vipod notification formats) |
| 3 | 006/T019 | back | data | 1.5 | 0.8 | Write catalog/templates/bank-saderat.yaml |
| 3 | 006/T020 | back | data | 1.5 | 0.8 | Write catalog/templates/bank-tejarat.yaml |
| 3 | 006/T042 | back | S | 0.3 | 0.1 | Record fixture parse rates per bank in specs/006-sms-ingestion/quickstart.md "Measured" … |
| 3 | 006/T044 | back | S | 0.3 | 0.1 | Update docs/architecture/architecture.md §9.4 (template bundle format → link to … |
| 3 | 006/T045 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md (#12 mocking/offline tests, #47 note: ingestion is … |
| 3 | 006/T046 | back | S | 0.3 | 0.1 | Open the constitution clarification PR from T004 for leads' review (do not merge … |
| 4 | 007/T017 | back | L | 1.8 | 0.8 | Write tests against testdata/scrubber-vectors.json, then implement … |
| 4 | 007/T018 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/grpc/{ai_client.go,breaker.go} … |
| 4 | 007/T019 | back | L | 1.8 | 0.8 | Write use-case tests (fake AI port: success, timeout, breaker open → level=none; quota … |
| 4 | 007/T020 | back | L+ | 2.5 | 1.3 | Write tests (testcontainers Postgres + RabbitMQ), then implement … |
| 4 | 007/T021 | back | L+ | 2.5 | 1.3 | Write tests, then implement usecase/classify/jobs.go + controller for POST … |
| 4 | 007/T022 | back | M | 0.9 | 0.4 | Implement usecase/classify/dictionary.go + GET /v1/catalog/merchant-dictionary (paging … |
| 4 | 007/T023 | back | M+ | 1.3 | 0.7 | Write tests/integration/classify/async_job_test.go end to end (core-api → outbox → … |
| 4 | 007/T024 | back | M | 0.9 | 0.4 | Add the metrics in FR-026 using the 001 metrics registry (exposed on /metrics, internal … |
| 4 | 007/T037 | back | L+ | 2.5 | 1.3 | Write tests, then implement usecase/classify/feedback.go + POST /v1/feedback … |
| 4 | 007/T039 | back | M+ | 1.3 | 0.7 | Emit user.deleted from the existing account deletion path when it exists (placeholder … |
| 4 | 007/T041 | back | M | 0.9 | 0.4 | Integration test tests/integration/classify/learning_loop_test.go: 5 contributors vote … |
| 4 | 007/T044 | back | L | 1.8 | 0.8 | Write tests, then implement usecase/classify/search.go + POST /v1/search/interpret … |
| 4 | 007/T048 | back | S | 0.3 | 0.1 | Update docs/architecture/architecture.md §10.2 (link to sealed protos, prefixed enum … |
| 4 | 007/T050 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md rows #47, #52, #59, #60, #61 with evidence links |

</details>

### Amirhossein Rastegar — Front + back (60 tasks · careful ≈ 70 h · trust ≈ 33 h)

**Owns**: 001 Flutter shell (US4), 005 onboarding & auth end to end (S01, M03, S16 + all auth APIs), 002 mobile build container.

**Start with**: 001/T010, 001/T011, 001/T058, 001/T066, 001/T067, 001/T068

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 1 | 001/T010 | front | M | 0.9 | 0.4 | Create the Flutter Android-only app in apps/mobile/ (org ir.smartfinance, project … |
| 1 | 001/T011 | front | M | 0.9 | 0.4 | Add very_good_analysis and enable it in apps/mobile/analysis_options.yaml, excluding … |
| 1 | 001/T058 | front | M | 0.9 | 0.4 | Generate and commit the Dart client with openapi-generator dart-dio from … |
| 1 | 001/T066 | front | data+ | 1.5 | 0.8 | Write apps/mobile/test/core/money/money_format_test.dart that loads … |
| 1 | 001/T067 | front | M | 0.9 | 0.4 | Write apps/mobile/test/core/theme/receipt_tokens_test.dart asserting every color in … |
| 1 | 001/T068 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/vault_test.dart with a fake secure store and an … |
| 1 | 001/T069 | front | M | 0.9 | 0.4 | Write apps/mobile/test/core/config/app_config_test.dart: CORE_API_BASE_URL defaults to … |
| 1 | 001/T070 | front | M+ | 1.3 | 0.7 | Write apps/mobile/integration_test/vault_smoke_test.dart for an Android emulator: open … |
| 1 | 001/T071 | front | M | 0.9 | 0.4 | Write scripts/tests/check-design-tokens_test.sh with fixture Dart files proving … |
| 1 | 001/T072 | front | M | 0.9 | 0.4 | Write ADR docs/architecture/adr/0015-flutter-riverpod-go-router.md from … |
| 1 | 001/T073 | front | M | 0.9 | 0.4 | Copy the IBM Plex Sans Arabic (400/500/600/700) and Plex Mono (400/500) TTFs into … |
| 1 | 001/T074 | front | M | 0.9 | 0.4 | Implement apps/mobile/lib/core/theme/receipt_tokens.dart (all tokens from T067) and … |
| 1 | 001/T075 | front | M | 0.9 | 0.4 | Implement scripts/check-design-tokens.sh and add it to make lint (FR-031) |
| 1 | 001/T076 | front | M | 0.9 | 0.4 | Set up l10n: apps/mobile/l10n.yaml, apps/mobile/lib/core/l10n/app_fa.arb (template) and … |
| 1 | 001/T077 | front | M | 0.9 | 0.4 | Implement apps/mobile/lib/core/config/app_config.dart (CORE_API_BASE_URL from … |
| 1 | 001/T078 | front | M | 0.9 | 0.4 | Implement apps/mobile/lib/app.dart, main.dart, and lib/core/router/app_router.dart with … |
| 1 | 001/T079 | front | L+ | 2.5 | 1.3 | Implement apps/mobile/lib/data/local/{vault.dart,app_database.dart} … |
| 1 | 001/T080 | front | L+ | 2.5 | 1.3 | Implement the capture stub … |
| 1 | 001/T090 | front | M | 0.9 | 0.4 | Write apps/mobile/test/core/observability/crash_reporting_test.dart and implement … |
| 1 | 002/T042 | front | M+ | 1.3 | 0.7 | Write deploy/docker/mobile-build.Dockerfile on … |
| 3 | 005/T003 | back | M+ | 1.3 | 0.7 | Add Go dependencies (golang-jwt/jwt/v5, altcha-lib-go, redis/go-redis/v9 … |
| 3 | 005/T004 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/crypto/envelope.go (NewDEK … |
| 3 | 005/T005 | back | L+ | 2.5 | 1.3 | Write tests, then implement internal/infrastructure/tokens/jwt/issuer.go (EdDSA, claims … |
| 3 | 005/T006 | back | L+ | 2.5 | 1.3 | Write tests (miniredis + real Redis integration), then implement … |
| 3 | 005/T007 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/ratelimit/redis/limiter.go (GCRA … |
| 3 | 005/T008 | back | L | 1.8 | 0.8 | Write tests, then implement internal/presentation/middleware/{auth.go,require_role.go} … |
| 3 | 005/T009 | back | M | 0.9 | 0.4 | Add problem types (unauthorized, forbidden, rate-limited, captcha-required … |
| 3 | 005/T010 | back | M | 0.9 | 0.4 | Write contract tests tests/contract/auth_openapi_test.go validating every 005 response … |
| 3 | 005/T011 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/register_device_test.go (valid signature → device + guest … |
| 3 | 005/T012 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/send_otp_test.go (missing/reused/invalid CAPTCHA → 422 … |
| 3 | 005/T013 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/verify_otp_test.go (correct code → user created + DEK + … |
| 3 | 005/T014 | back | M+ | 1.3 | 0.7 | Write tests/integration/auth/flow_test.go (testcontainers Postgres + Redis, fake … |
| 3 | 005/T015 | back | M | 0.9 | 0.4 | Write tests/integration/auth/privacy_scan_test.go: after the flow test, scan captured … |
| 3 | 005/T016 | back | M+ | 1.3 | 0.7 | Implement internal/infrastructure/captcha/altcha/verifier.go (challenge with expiry in … |
| 3 | 005/T017 | back | M | 0.9 | 0.4 | Implement internal/infrastructure/otp/fake/provider.go (masked log line, last-code … |
| 3 | 005/T018 | back | M | 0.9 | 0.4 | Implement internal/infrastructure/otp/ferz/provider.go per research R1 with httptest … |
| 3 | 005/T019 | back | M+ | 1.3 | 0.7 | Implement use cases … |
| 3 | 005/T020 | back | M | 0.9 | 0.4 | Implement controllers … |
| 3 | 005/T021 | back | M | 0.9 | 0.4 | Implement internal/usecase/admin/stats.go + controllers/admin/stats_controller.go … |
| 3 | 005/T022 | back | M+ | 1.3 | 0.7 | Wire everything in wire/sets.go (provider selection by OTP_PROVIDER), regenerate … |
| 3 | 005/T023 | front | M | 0.9 | 0.4 | Write test/features/onboarding/onboarding_controller_test.dart (fake permission + … |
| 3 | 005/T024 | front | M+ | 1.3 | 0.7 | Write golden + widget tests for SplashPermissionsPage (S01) and SmsRationaleSheet (M03) … |
| 3 | 005/T025 | front | M | 0.9 | 0.4 | Write test/features/onboarding/no_network_test.dart: with an HTTP client that throws on … |
| 3 | 005/T026 | front | M | 0.9 | 0.4 | Add the Android manifest permissions READ_SMS, RECEIVE_SMS, and a … |
| 3 | 005/T027 | front | M | 0.9 | 0.4 | Implement … |
| 3 | 005/T028 | front | M | 0.9 | 0.4 | Implement lib/app/redirect.dart and register it in the 004 router hook (FR-006) |
| 3 | 005/T029 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T001 approval) Implement the permission-denied state on S01 per c06(b) with … |
| 3 | 005/T030 | front | M | 0.9 | 0.4 | Write test/features/auth/phone_normalizer_test.dart: 09123456789, ۰۹۱۲۳۴۵۶۷۸۹ … |
| 3 | 005/T031 | front | M+ | 1.3 | 0.7 | Write … |
| 3 | 005/T032 | front | M+ | 1.3 | 0.7 | Write test/features/auth/altcha_solver_test.dart: solves a server-format challenge in … |
| 3 | 005/T033 | front | L+ | 2.5 | 1.3 | Write widget + golden tests for LoginPage (S16): channel toggle, disabled send on … |
| 3 | 005/T034 | front | M+ | 1.3 | 0.7 | Implement … |
| 3 | 005/T035 | front | M+ | 1.3 | 0.7 | Implement … |
| 3 | 005/T036 🔒 | front | M | 0.9 | 0.4 | (Blocked by T001 approval) Implement S16 error states per c06(c): wrong code with … |
| 3 | 005/T037 | front | M | 0.9 | 0.4 | Add a debug-menu entry (debug/staging builds) for "sign in" and "logout" until S14 … |
| 3 | 005/T043 | front | M+ | 1.3 | 0.7 | Write patrol E2E tests … |
| 3 | 005/T045 | devops | M+ | 1.3 | 0.7 | Write docs/security/abuse-protection.md: ALTCHA flow and fallback, rate-limit table … |
| 3 | 005/T046 | back | M | 0.9 | 0.4 | Add a k6 smoke script services/core/tests/load/auth_verify.js (50 VUs, fake provider, 2 … |
| 3 | 005/T047 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md rows #2, #10, #11, #17, #26, #29, #30, #31, #55, #62 … |
| 3 | 005/T048 | devops | S | 0.3 | 0.1 | Staging check with the real Ferz account (SMS and Bale): record delivery time for … |

</details>

### Sepehr Narimani — Front (60 tasks · careful ≈ 90 h · trust ≈ 43 h)

**Owns**: 003 device schema & repositories, 006 Kotlin capture + Dart pipeline, 007 device cascade + S03 + M01, 010 crypto screens (S08/S09/M10).

**Start with**: 003/T010, 003/T011, 003/T012, 003/T013, 003/T014, 003/T015

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 2 | 003/T010 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/schema_test.dart: a fresh in-memory DB has all 15 … |
| 2 | 003/T011 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/transaction_repository_test.dart: insertCaptured with … |
| 2 | 003/T012 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/split_repository_test.dart: Σ splits ≠ parent → … |
| 2 | 003/T013 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/account_repository_test.dart: upsertDiscovered with … |
| 2 | 003/T014 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/raw_message_repository_test.dart: the same (sender … |
| 2 | 003/T015 | front | M+ | 1.3 | 0.7 | Write apps/mobile/test/data/local/crypto_repository_test.dart (duplicate address per … |
| 2 | 003/T016 | front | M | 0.9 | 0.4 | Write apps/mobile/test/data/local/migration_test.dart using drift's generated schema … |
| 2 | 003/T017 | front | M | 0.9 | 0.4 | Implement drift tables in apps/mobile/lib/data/local/tables/*.dart exactly as … |
| 2 | 003/T018 | front | M | 0.9 | 0.4 | Implement onCreate in apps/mobile/lib/data/local/app_database.dart: create all, then … |
| 2 | 003/T019 | front | M | 0.9 | 0.4 | Implement TransactionRepository, SplitRepository, AccountRepository in … |
| 2 | 003/T020 | front | M | 0.9 | 0.4 | Implement CategoryRepository, RuleRepository, RawMessageRepository, CryptoRepository … |
| 2 | 003/T021 | front | M+ | 1.3 | 0.7 | Implement apps/mobile/lib/data/local/maintenance.dart, a daily workmanager job (unique … |
| 2 | 003/T022 | front | M | 0.9 | 0.4 | Run dart run drift_dev schema dump to create … |
| 2 | 003/T023 | front | M+ | 1.3 | 0.7 | Add scripts/check-table-access.sh (wired into make mobile-lint) failing if any file … |
| 3 | 006/T003 | front | data | 1.5 | 0.8 | Write testdata/scrubber-vectors.json (≥ 40 synthetic cases: cards with separators … |
| 3 | 006/T010 | front | M+ | 1.3 | 0.7 | Write test/core/catalog/bundle_service_test.dart: valid signed bundle v2 → active; bad … |
| 3 | 006/T011 | front | M+ | 1.3 | 0.7 | Implement … |
| 3 | 006/T014 | front | M | 0.9 | 0.4 | Write apps/mobile/test/ingestion/template_fixtures_test.dart that loads every template … |
| 3 | 006/T021 | front | L | 1.8 | 0.8 | Write tests, then implement … |
| 3 | 006/T022 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/parse/fallback_parser.dart (keywords … |
| 3 | 006/T023 | front | L | 1.8 | 0.8 | Write tests against testdata/scrubber-vectors.json + pii-redaction-vectors.json, then … |
| 3 | 006/T024 | front | L | 1.8 | 0.8 | Write tests against testdata/merchant-key-vectors.json, then implement … |
| 3 | 006/T025 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/ledger/account_discovery.dart (upsert by … |
| 3 | 006/T026 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/classify/template_hint_classifier.dart (L1 … |
| 3 | 006/T027 | front | L+ | 2.5 | 1.3 | Write tests with a fake inbox bridge, then implement lib/ingestion/pipeline.dart (drain … |
| 3 | 006/T028 | front | L+ | 2.5 | 1.3 | Write JVM unit tests, then implement capture/AllowList.kt and capture/NativeInbox.kt … |
| 3 | 006/T029 | front | M+ | 1.3 | 0.7 | Implement capture/SmsReceiver.kt (manifest-registered, sender check before body read … |
| 3 | 006/T030 | front | M+ | 1.3 | 0.7 | Register the workmanager callback dispatcher → ingestMain, foreground drain on app … |
| 3 | 006/T031 | front | M+ | 1.3 | 0.7 | Write the instrumented test android/app/src/androidTest/.../SmsCaptureTest.kt + patrol … |
| 3 | 006/T032 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/ledger/deduper.dart (fingerprint current + … |
| 3 | 006/T033 | front | M | 0.9 | 0.4 | Implement capture/FinanceNotificationListener.kt (allow-listed packages, title + big … |
| 3 | 006/T034 | front | M+ | 1.3 | 0.7 | Add patrol/instrumented test integration_test/notification_dedupe_test.dart using a … |
| 3 | 006/T035 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/ledger/transfer_matcher.dart per research R4 … |
| 3 | 006/T036 | front | M | 0.9 | 0.4 | Implement readSmsInbox in CapturePlugin.kt (ContentResolver query on allow-listed … |
| 3 | 006/T037 | front | L | 1.8 | 0.8 | Write tests, then implement lib/ingestion/backfill.dart (90 days, batches of 50 in a … |
| 3 | 006/T038 | front | M | 0.9 | 0.4 | Implement coalesced M05 notifications (backfill summary; review_needed at most once per … |
| 3 | 006/T039 | front | M+ | 1.3 | 0.7 | Add scripts/dev/seed-sms-inbox.sh (writes N synthetic fixture messages into the … |
| 3 | 006/T040 | front | M | 0.9 | 0.4 | Add the debug ingestion log page to the 004 gallery … |
| 3 | 006/T043 | front | M | 0.9 | 0.4 | Document OEM battery-optimization guidance in docs/guidelines/android-background.md and … |
| 3 | 010/T005 | front | L | 1.8 | 0.8 | Write tests against the same vectors, then implement … |
| 3 | 010/T011 | front | L | 1.8 | 0.8 | Write tests, then implement qr_scan.dart (mobile_scanner camera with torch + gallery … |
| 3 | 010/T012 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s09_add_crypto_address.png (empty, valid EVM … |
| 3 | 010/T013 | front | L+ | 2.5 | 1.3 | Write tests against crypto-valuation-expected.json, then implement valuation.dart … |
| 3 | 010/T014 | front | L+ | 2.5 | 1.3 | Write tests (fake API), then implement crypto_sync.dart (batches ≤ 20, prices for held … |
| 3 | 010/T015 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s08_crypto_portfolio.png (populated, stale banner … |
| 3 | 010/T016 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against m10_crypto_asset_detail_modal.png, then implement … |
| 3 | 010/T017 | front | M+ | 1.3 | 0.7 | Patrol E2E integration_test/crypto_test.dart with fake providers: add address via … |
| 4 | 007/T026 | front | L | 1.8 | 0.8 | Write tests, then implement lib/classification/cascade_classifier.dart implementing … |
| 4 | 007/T027 | front | L | 1.8 | 0.8 | Write tests, then implement lib/classification/prediction_applier.dart (FR-003 rules … |
| 4 | 007/T028 | front | L+ | 2.5 | 1.3 | Write tests (fake API: 200, level=none, 429, offline), then implement … |
| 4 | 007/T029 | front | L | 1.8 | 0.8 | Write tests, then implement lib/classification/dictionary_sync.dart (seed from … |
| 4 | 007/T030 | front | M | 0.9 | 0.4 | Replace 006's TemplateHintClassifier binding with CascadeClassifier in the ingestion … |
| 4 | 007/T031 | front | L | 1.8 | 0.8 | Write tests, then implement lib/features/category_picker/category_search.dart … |
| 4 | 007/T032 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against m01_category_picker_modal.png, then implement … |
| 4 | 007/T033 | front | L | 1.8 | 0.8 | Write tests, then implement lib/classification/corrections.dart: confirm, change … |
| 4 | 007/T034 | front | L | 1.8 | 0.8 | Write tests, then implement lib/features/review/review_controller.dart (watch … |
| 4 | 007/T035 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s03_review_queue.png, then implement … |
| 4 | 007/T036 | front | M+ | 1.3 | 0.7 | Patrol E2E integration_test/review_queue_test.dart: 5 seeded reviews → triage all four … |
| 4 | 007/T040 | front | M | 0.9 | 0.4 | Implement consent-gated feedback sending in corrections.dart … |
| 4 | 007/T051 | front | S | 0.3 | 0.1 | Run quickstart steps 1–6 and record measurements (SC-001…SC-007) in … |

</details>

### Aria Doostkhah — Front (56 tasks · careful ≈ 86 h · trust ≈ 43 h)

**Owns**: 004 Receipt UI kit + shell (first and most depended-on), 009 accounts (S07/M09), 011 dashboard (S02/M05).

**Start with**: 004/T007, 004/T008, 004/T009, 004/T010, 004/T011, 004/T012

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 2 | 004/T007 | front | data | 1.5 | 0.8 | Write testdata/jalali-vectors.json (≥ 30 cases per research R2: 1403-12-30 leap day … |
| 2 | 004/T008 | front | data | 1.5 | 0.8 | Write apps/mobile/test/core/format/money_test.dart against … |
| 2 | 004/T009 | front | M | 0.9 | 0.4 | Implement … |
| 2 | 004/T010 | front | M | 0.9 | 0.4 | Implement apps/mobile/lib/core/settings/currency_mode_provider.dart (Riverpod … |
| 2 | 004/T011 | front | M+ | 1.3 | 0.7 | Add alchemist + test font loading in apps/mobile/test/flutter_test_config.dart (bundled … |
| 2 | 004/T012 | front | L+ | 2.5 | 1.3 | Write tests + goldens, then implement … |
| 2 | 004/T013 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T014 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T015 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T016 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T017 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T018 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T019 | front | L+ | 2.5 | 1.3 | Tests + goldens, then lib/ui/receipt/data/{ledger_row.dart,review_card.dart} (LedgerRow … |
| 2 | 004/T020 | front | L+ | 2.5 | 1.3 | Tests + goldens, then lib/ui/receipt/data/bank_card_slip.dart (bank monogram square … |
| 2 | 004/T021 | front | L+ | 2.5 | 1.3 | Tests + goldens, then lib/ui/receipt/data/{receipt_progress_bar.dart,donut_chart.dart} … |
| 2 | 004/T022 | front | M | 0.9 | 0.4 | Implement lib/ui/receipt/util/{ltr_island.dart,modal_pages.dart} (bidi isolation … |
| 2 | 004/T023 | front | L+ | 2.5 | 1.3 | Tests + goldens, then … |
| 2 | 004/T024 | front | M | 0.9 | 0.4 | Write lib/ui/receipt/receipt.dart barrel export and extend … |
| 2 | 004/T025 | front | M+ | 1.3 | 0.7 | Write test/ui/receipt/reconstruction/s04_test.dart: rebuild the static S04 content … |
| 2 | 004/T026 | front | M | 0.9 | 0.4 | Add a widget-coverage gate make mobile-coverage failing if lib/ui/receipt/** + … |
| 2 | 004/T027 | front | L+ | 2.5 | 1.3 | Tests + goldens, then lib/ui/receipt/container/receipt_tape_nav.dart (4 tabs, inverse … |
| 2 | 004/T028 | front | M | 0.9 | 0.4 | Write test/app/shell_test.dart (tab switch keeps each branch's stack and scroll; deep … |
| 2 | 004/T029 | front | M | 0.9 | 0.4 | Implement lib/app/{routes.dart,shell.dart,placeholders.dart} with … |
| 2 | 004/T030 🔒 | front | M+ | 1.3 | 0.7 | Implement lib/features/budget/budget_placeholder_page.dart exactly per approved … |
| 2 | 004/T031 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T002 approval) Tests + goldens, then … |
| 2 | 004/T032 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T003 approval) Tests + goldens, then lib/ui/receipt/state/empty_slip.dart … |
| 2 | 004/T033 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T004 approval) Tests + goldens, then … |
| 2 | 004/T034 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T001 approval) Tests + goldens, then … |
| 2 | 004/T035 | front | M | 0.9 | 0.4 | Add the T031–T034 widgets to the barrel export and the gallery |
| 2 | 004/T036 | front | M | 0.9 | 0.4 | Implement lib/dev/gallery/ (/_gallery route registered only when … |
| 2 | 004/T038 | front | M+ | 1.3 | 0.7 | Add apps/mobile/lib/ui/receipt/README.md: how to compose screens, the "no raw colors" … |
| 2 | 004/T040 | front | S | 0.3 | 0.1 | Run quickstart §1–§6 and record results under "Measured" in … |
| 5 | 009/T001 | front | M | 0.9 | 0.4 | Write the migration test v2 → v3, then add archived_at to the drift accounts table … |
| 5 | 009/T002 | front | L | 1.8 | 0.8 | Write tests, then implement lib/features/accounts/luhn.dart and bin_lookup.dart (map … |
| 5 | 009/T003 | front | L | 1.8 | 0.8 | Write tests, then implement lib/core/settings/hide_balances_provider.dart and make 004 … |
| 5 | 009/T004 | front | M | 0.9 | 0.4 | Write a 15-case balance test matrix (reported only, computed only, both, archived … |
| 5 | 009/T005 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s07_accounts_cards.png (populated, hidden balances … |
| 5 | 009/T006 | front | M | 0.9 | 0.4 | Write tests for the M09 controller: normalization of Persian/Latin digits and … |
| 5 | 009/T007 🔒 | front | L+ | 2.5 | 1.3 | (Blocked by M09 re-approval) Write widget + golden tests against the re-approved … |
| 5 | 009/T008 | front | M | 0.9 | 0.4 | Write test/features/accounts/pan_leak_test.dart: after adding cards with synthetic … |
| 5 | 009/T009 🔒 | front | L | 1.8 | 0.8 | (Blocked by M09 re-approval; reuses its layout) Write tests, then implement cash wallet … |
| 5 | 009/T010 | front | M | 0.9 | 0.4 | Write tests, then add archive (accounts with transactions) and soft delete (without) … |
| 5 | 009/T011 | front | M+ | 1.3 | 0.7 | Patrol E2E integration_test/accounts_test.dart: add card → appears in S07 and M08 → … |
| 5 | 009/T012 | front | S+ | 0.3 | 0.1 | Confirm every screen uses only kit widgets with goldens per state (token guard) (FR-040) |
| 5 | 011/T001 | front | L | 1.8 | 0.8 | Write test/features/dashboard/fixtures/dashboard_expected.json + a 20-case matrix test … |
| 5 | 011/T002 | front | L | 1.8 | 0.8 | Write tests (month boundary on the 1st, only one/two categories … |
| 5 | 011/T003 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s02_dashboard.png (populated, hidden balances … |
| 5 | 011/T004 | front | M+ | 1.3 | 0.7 | Wire ReceiptTopBar: lock button → 005 (/lock when enabled, PIN setup when not), «ریال | … |
| 5 | 011/T005 | front | M+ | 1.3 | 0.7 | Add a perf + live-update patrol test integration_test/dashboard_test.dart (2,000 seeded … |
| 5 | 011/T006 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by c03 dashboard approval in 004) Implement the dashboard empty state with … |
| 5 | 011/T007 | front | L+ | 2.5 | 1.3 | Write widget + golden tests (count > 0, count 0 hidden), then add the review banner … |
| 5 | 011/T008 | front | L | 1.8 | 0.8 | Add ARB keys notif_<kind>_title/body (fa + en) for review_needed, income_received … |
| 5 | 011/T009 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against m05_notifications_modal.png (items, empty), then … |
| 5 | 011/T010 | front | M | 0.9 | 0.4 | Add the template_updated hook in 006 bundle_service.dart (one notification per … |
| 5 | 011/T011 | front | S+ | 0.3 | 0.1 | Confirm goldens for every S02/M05 state listed in FR-021 and the token guard pass |
| 5 | 011/T012 | front | S | 0.3 | 0.1 | Usability check with 3 teammates for SC-003 and record results in … |

</details>

### Mohammad Amin Bahari — Front (reduced load this sprint) (26 tasks · careful ≈ 41 h · trust ≈ 20 h)

**Owns**: 008 ledger (S04/M06/S05/M07/M08/S06) and the app lock screen (M04). About half a normal load, in one area, starting later (waves 3–5) so nothing upstream waits on him.

**Start with**: 005/T038, 005/T039, 005/T040, 005/T041, 005/T042

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 3 | 005/T038 | front | M | 0.9 | 0.4 | Write test/features/lock/app_lock_controller_test.dart (FakeClock + fake lifecycle) … |
| 3 | 005/T039 | front | M | 0.9 | 0.4 | Write test/features/lock/pin_hasher_test.dart: Argon2id with the research R8 … |
| 3 | 005/T040 | front | M+ | 1.3 | 0.7 | Write golden + widget tests for LockPage (M04): PinDots states, keypad delete … |
| 3 | 005/T041 🔒 | front | M | 0.9 | 0.4 | (Blocked by T001 approval) Implement lib/features/lock/pin_setup_page.dart per c06(a) … |
| 3 | 005/T042 | front | M | 0.9 | 0.4 | Implement lib/features/lock/{pin_hasher.dart,app_lock_controller.dart,lock_page.dart} … |
| 5 | 008/T002 | front | data | 1.5 | 0.8 | Write testdata/money-allocate-vectors.json (≥ 20 cases: odd totals, many parts, zero … |
| 5 | 008/T004 | front | L | 1.8 | 0.8 | Write test/data/local/ledger_queries_test.dart with a 40-case filter matrix (range … |
| 5 | 008/T005 | front | L+ | 2.5 | 1.3 | Write tests, then implement lib/data/local/fts.dart: FTS5 ledger_fts creation in a … |
| 5 | 008/T006 | front | L | 1.8 | 0.8 | Write tests, then implement lib/data/local/balances.dart + … |
| 5 | 008/T007 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s04_ledger_history.png (populated, loading … |
| 5 | 008/T008 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against m06_ledger_filter_modal.png, then implement … |
| 5 | 008/T009 | front | M | 0.9 | 0.4 | Add a perf test integration_test/ledger_perf_test.dart (2,000 seeded rows via … |
| 5 | 008/T010 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against m08_account_picker_modal.png, then implement … |
| 5 | 008/T011 | front | L | 1.8 | 0.8 | Write tests, then implement lib/features/transaction/split_draft.dart (int-only … |
| 5 | 008/T012 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s05_transaction_detail_split.png (single-category … |
| 5 | 008/T013 | front | L+ | 2.5 | 1.3 | Write widget + golden tests against s06_manual_entry.png (clean, filled, validation … |
| 5 | 008/T014 | front | M+ | 1.3 | 0.7 | Patrol E2E integration_test/manual_entry_test.dart: offline expense, income, and … |
| 5 | 008/T015 | front | L+ | 2.5 | 1.3 | Write tests, then implement lib/features/ledger/ledger_search.dart (local FTS search … |
| 5 | 008/T016 | front | L | 1.8 | 0.8 | Write tests (fake API: success, 429, 503, offline; asserts the request body contains … |
| 5 | 008/T017 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T001 approval) Implement the smart-search UI state on S04 per c08(a) … |
| 5 | 008/T018 | front | M+ | 1.3 | 0.7 | Patrol E2E integration_test/nl_search_test.dart against the running stack with seeded … |
| 5 | 008/T019 | front | L | 1.8 | 0.8 | Write tests, then implement lib/features/transaction/delete_flow.dart (soft delete txn … |
| 5 | 008/T020 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by M07 re-approval in 003 T001) Implement the M07 dialog per the re-approved … |
| 5 | 008/T021 🔒 | front | M+ | 1.3 | 0.7 | (Blocked by T001 approval) Implement trash_page.dart per c08(b) (S04 overflow entry … |
| 5 | 008/T022 | front | M | 0.9 | 0.4 | Run the token guard and a static float-money check over … |
| 5 | 008/T024 | front | S | 0.3 | 0.1 | Run quickstart steps 1–6 and record results under "Measured" in … |

</details>

### Roham Izadidoost — AI only (37 tasks · careful ≈ 20 h · trust ≈ 10 h)

**Owns**: All `[ai]` tasks: AI service skeleton, ai schema/storage, 007 AI service (cascade, evals, worker, search). Much of it already exists in his open PRs #2–#29; see [`roham-ai-progress.md`](roham-ai-progress.md). Remaining work is mostly aligning with the shared contracts and finishing data sets.

**Start with**: 001/T008, 001/T009, 001/T057, 001/T060, 001/T061, 001/T062

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 1 | 001/T008 | ai | M | 0.1 | 0.1 | Initialize the uv project in services/ai/pyproject.toml (name smartfinance-ai … |
| 1 | 001/T009 | ai | M | 0.1 | 0.1 | Configure [tool.ruff] (line length 100, rules E,F,I,B,UP,S,ASYNC,RUF, exclude … |
| 1 | 001/T057 | ai | M | 0.5 | 0.2 | Generate and commit the Python stubs plus .pyi in … |
| 1 | 001/T060 | ai | M | 0.9 | 0.4 | Write services/ai/tests/test_diagnostics.py with an in-process grpc.aio server: Ping … |
| 1 | 001/T061 | ai | M | 0.5 | 0.2 | Write services/ai/tests/test_health.py: the grpc.health.v1 check returns SERVING; the … |
| 1 | 001/T062 | ai | M | 0.1 | 0.1 | Write services/ai/tests/test_config.py: defaults from contracts §3 … |
| 1 | 001/T063 | ai | M | 0.1 | 0.1 | Implement services/ai/src/smartfinance_ai/config.py with pydantic-settings (APP_ENV … |
| 1 | 001/T064 | ai | M | 0.5 | 0.2 | Implement services/ai/src/smartfinance_ai/servicers/diagnostics.py … |
| 1 | 001/T065 | ai | M | 0.9 | 0.4 | Implement services/ai/src/smartfinance_ai/health_http.py: a stdlib http.server on … |
| 1 | 001/T082 | ai | data+ | 0.8 | 0.4 | Write services/ai/tests/test_redaction.py loading the same … |
| 1 | 001/T085 | ai | M | 0.5 | 0.2 | Write services/ai/tests/test_logging.py: the JSON line has the contracts §2 fields … |
| 1 | 001/T089 | ai | M | 0.5 | 0.2 | Implement … |
| 1 | 001/T091 | ai | M | 0.5 | 0.2 | Add pytest-cov and a make ai-coverage target failing if src/smartfinance_ai/servicers … |
| 1 | 001/T095 | ai | M | 0.9 | 0.4 | Run semgrep --config p/python --config p/secrets services/ai and fix or justify every … |
| 1 | 002/T006 | ai | M | 0.9 | 0.4 | Add services/ai/src/smartfinance_ai/healthcheck.py (python -m … |
| 2 | 003/T027 | ai | L+ | 0.4 | 0.2 | Extend the AI service's existing storage tests … |
| 2 | 003/T031 | ai | M+ | 0.6 | 0.3 | Align the AI service migrations with data-model §4 (FR-040): add 000N_outbox_events.sql … |
| 2 | 003/T032 | ai | M | 0.1 | 0.1 | Split the AI service database config into SF_AI_MIGRATE_POSTGRES_DSN (owner, migrations … |
| 4 | 007/T003 | ai | data | 0.8 | 0.4 | Write catalog/taxonomy/synonyms.fa.yaml (≥ 3 Persian/English synonyms per leaf, e.g. … |
| 4 | 007/T004 | ai | data | 0.8 | 0.4 | Write services/ai/src/smartfinance_ai/seed/merchants_v1.yaml: ≥ 500 Iranian national … |
| 4 | 007/T005 | ai | data+ | 0.8 | 0.4 | Write golden sets services/ai/evals/data/golden_v1.jsonl (≥ 300 items per research R4 … |
| 4 | 007/T006 | ai | L | 0.3 | 0.1 | Write tests (shared testdata/pii-redaction-vectors.json + scrubber-vectors.json + a ≥ … |
| 4 | 007/T007 | ai | L+ | 0.4 | 0.2 | Write tests, then implement embeddings/bge_m3.py (load the pinned revision from the … |
| 4 | 007/T008 | ai | L | 0.3 | 0.1 | Write tests, then implement gateway/{base.py,openai_compat.py,fake.py,budget.py} … |
| 4 | 007/T009 | ai | L+ | 0.4 | 0.2 | Write tests, then implement cascade/calibration.py (isotonic breakpoints JSON loader + … |
| 4 | 007/T010 | ai | M+ | 0.6 | 0.3 | Implement seed/__main__.py (python -m smartfinance_ai.seed): validate merchants_v1.yaml … |
| 4 | 007/T011 | ai | L+ | 0.4 | 0.2 | Write tests, then implement … |
| 4 | 007/T012 | ai | M | 0.1 | 0.1 | Write services/ai/prompts/classify.v1.toml (system prompt in English with Persian … |
| 4 | 007/T013 | ai | L+ | 0.4 | 0.2 | Write tests (in-process grpc.aio + bufconn-style channel), then implement … |
| 4 | 007/T014 | ai | M+ | 0.2 | 0.1 | Implement the eval harness evals/{runner.py,metrics.py} (accuracy per level … |
| 4 | 007/T016 | ai | M | 0.5 | 0.2 | Add pytest-cov gates for cascade/, privacy/, search/, servicers/ ≥ 80% with HTML output … |
| 4 | 007/T025 | ai | M+ | 0.2 | 0.1 | Write tests (testcontainers RabbitMQ + Postgres), then **change the existing AI worker … |
| 4 | 007/T038 | ai | L+ | 0.4 | 0.2 | Write tests, then implement … |
| 4 | 007/T042 | ai | L | 1.8 | 0.8 | Write tests, then implement search/{jalali_ranges.py,money_phrases.py} (deterministic … |
| 4 | 007/T043 | ai | L+ | 1.3 | 0.7 | Write prompts/search.v1.toml and tests, then implement search/interpreter.py and the … |
| 4 | 007/T045 | ai | data+ | 0.8 | 0.4 | Add make ai-eval-search: run search_golden_v1.jsonl, report category/date/amount … |
| 4 | 007/T049 | ai | M | 0.9 | 0.4 | Write docs/ai/cascade.md: levels, thresholds, calibration method, eval metrics with the … |

</details>

### Mahziar Mirazimi — DevOps (67 tasks · careful ≈ 74 h · trust ≈ 37 h)

**Owns**: 001 Makefile/toolchain/codegen wiring, 002 CI/CD, Compose, images, publish, security scans, and every complex devops task in 003–010 (catalog release, nightly e2e, AI eval CI, staging checks).

**Start with**: 001/T001, 001/T002, 001/T003, 001/T004, 001/T012, 001/T013

<details><summary>All tasks</summary>

| Wave | Task | Domain | Size | Careful h | Trust h | Title |
|---|---|---|---|---:|---:|---|
| 1 | 001/T001 | devops | M | 0.9 | 0.4 | Create the top-level directory skeleton from plan.md "Source Code": services/core/ … |
| 1 | 001/T002 | devops | M | 0.9 | 0.4 | Add .editorconfig at repo root: LF, final newline, UTF-8; 2-space indent for … |
| 1 | 001/T003 | devops | M | 0.9 | 0.4 | Extend .gitignore for Go (/services/core/bin/), Python (.venv/, __pycache__/ … |
| 1 | 001/T004 | devops | M | 0.9 | 0.4 | Add .tool-versions pinning go 1.24+ (minimum), python 3.12, flutter stable (exact … |
| 1 | 001/T012 | devops | data | 1.5 | 0.8 | Write testdata/money-format-vectors.json: ≥ 20 cases of {rials (string int64) … |
| 1 | 001/T013 | devops | data | 1.5 | 0.8 | Write testdata/pii-redaction-vectors.json: ≥ 25 {input, expected} cases covering … |
| 1 | 001/T014 | devops | M | 0.9 | 0.4 | Write scripts/db/bootstrap.sql: create owner roles sf_core and sf_ai (LOGIN, used only … |
| 1 | 001/T015 | devops | M | 0.9 | 0.4 | Write the POSIX sh test scripts/tests/check-toolchain_test.sh (fake tools on a temp … |
| 1 | 001/T016 | devops | M | 0.9 | 0.4 | Implement scripts/check-toolchain.sh reading .tool-versions and comparing go version … |
| 1 | 001/T017 | devops | M | 0.9 | 0.4 | Write the root Makefile with the targets and exit-code contract in … |
| 1 | 001/T018 | devops | M | 0.9 | 0.4 | Add .tools/ download logic to make setup for the pinned openapi-generator-cli 7.x jar … |
| 1 | 001/T019 | devops | M | 0.9 | 0.4 | Add .pre-commit-config.yaml with pinned revs: trailing-whitespace, end-of-file-fixer … |
| 1 | 001/T020 | devops | M+ | 1.3 | 0.7 | Write CONTRIBUTING.md at repo root: prerequisites (mise install), make setup, make … |
| 1 | 001/T053 | devops | M+ | 1.3 | 0.7 | Write scripts/tests/check-generated_test.sh: run make generate twice and assert git … |
| 1 | 001/T055 | devops | M | 0.9 | 0.4 | Write proto/buf.gen.yaml (v2) with **local** plugins only: protoc-gen-go and … |
| 1 | 001/T059 | devops | M+ | 1.3 | 0.7 | Wire make generate (buf generate → go tool wire ./... → Dart client → dart run … |
| 1 | 001/T092 | devops | M | 0.9 | 0.4 | Complete make verify (format-check lint check-generated test) so it runs every story's … |
| 1 | 001/T093 | devops | S | 0.3 | 0.1 | Run the quickstart.md validation end to end from a fresh clone on the SC-002 baseline … |
| 1 | 001/T098 | devops | S | 0.3 | 0.1 | Update CLAUDE.md "Repo state right now" and "Commands" so they list the real make … |
| 1 | 002/T001 | devops | M+ | 1.3 | 0.7 | Create directories deploy/docker/ … |
| 1 | 002/T008 | devops | M | 0.9 | 0.4 | Write scripts/ci/tests/check-commits_test.sh: accepts feat(core): add money allocation … |
| 1 | 002/T009 | devops | M | 0.9 | 0.4 | Implement scripts/ci/check-branch-name.sh (reads $BRANCH_NAME from the environment … |
| 1 | 002/T012 | devops | M | 0.9 | 0.4 | Write .github/CODEOWNERS covering services/core/**, services/ai/**, apps/mobile/** … |
| 1 | 002/T015 | devops | M | 0.9 | 0.4 | Write docs/security/dependency-review.md: scanners and triggers (research R11 table) … |
| 1 | 002/T016 | devops | L+ | 2.5 | 1.3 | Add a "Required checks & branch protection" section to docs/guidelines/git-workflow.md … |
| 1 | 002/T019 | devops | M+ | 1.3 | 0.7 | Write .github/workflows/ci.yml skeleton: triggers pull_request (branches main) + push … |
| 1 | 002/T020 | devops | M+ | 1.3 | 0.7 | Add job governance to ci.yml: passes github.head_ref and the base SHA through env: into … |
| 1 | 002/T021 | devops | M+ | 1.3 | 0.7 | Add job contracts to ci.yml: mise toolchain → make proto-lint, OpenAPI validation, make … |
| 1 | 002/T022 | devops | L+ | 2.5 | 1.3 | Add job backend to ci.yml (if core): services.postgres with ${{ env.POSTGRES_IMAGE }} … |
| 1 | 002/T023 | devops | M+ | 1.3 | 0.7 | Add job ai to ci.yml (if ai): mise → make ai-format-check ai-lint ai-test ai-coverage … |
| 1 | 002/T024 | devops | M+ | 1.3 | 0.7 | Add job mobile to ci.yml (if mobile): mise (Flutter + Java) with pub and Gradle caches … |
| 1 | 002/T025 | devops | M | 0.9 | 0.4 | Add Codecov upload steps to backend, ai, and mobile, guarded by if: env.CODECOV_TOKEN … |
| 1 | 002/T026 | devops | L+ | 2.5 | 1.3 | Add job security to ci.yml with permissions: contents: read, security-events: write … |
| 1 | 002/T028 | devops | M+ | 1.3 | 0.7 | Add jobs workflow-lint (actionlint + zizmor --min-severity medium .github/workflows … |
| 1 | 002/T029 | devops | M+ | 1.3 | 0.7 | Add job ci-ok to ci.yml: needs every job above, if: always(), fails when any needed … |
| 1 | 002/T030 | devops | S | 0.3 | 0.1 | Run the seeded bad-PR matrix from quickstart §3 on throwaway branches … |
| 1 | 002/T031 | devops | M+ | 1.3 | 0.7 | Write deploy/docker/core.Dockerfile (multi-stage per research R7: builder … |
| 1 | 002/T032 | devops | M+ | 1.3 | 0.7 | Write deploy/docker/ai.Dockerfile (builder … |
| 1 | 002/T034 | devops | M | 0.9 | 0.4 | Write deploy/compose/nginx/templates/default.conf.template per research R10 and … |
| 1 | 002/T035 | devops | M+ | 1.3 | 0.7 | Write deploy/compose/compose.yaml per research R9 table: project smartfinance; networks … |
| 1 | 002/T036 | devops | M | 0.9 | 0.4 | Add make stack-up (docker compose … up -d --build --wait --wait-timeout 180) … |
| 1 | 002/T038 | devops | S | 0.3 | 0.1 | Run quickstart §1 on the baseline machine; record time-to-healthy and the port listing … |
| 1 | 002/T041 | devops | M+ | 1.3 | 0.7 | Write .github/workflows/publish.yml: triggers push to main and tags v*.*.*; top-level … |
| 1 | 002/T043 | devops | M+ | 1.3 | 0.7 | Add job apk-release to publish.yml (main only): build the release APK via … |
| 1 | 002/T044 | devops | M+ | 1.3 | 0.7 | Add release-please: .github/workflows/release.yml (SHA-pinned … |
| 1 | 002/T045 | devops | M+ | 1.3 | 0.7 | Write measurement-only deploy/docker/core.single-stage.Dockerfile and … |
| 1 | 002/T046 | devops | S | 0.3 | 0.1 | Merge a trivial change and tag v0.1.0 (via the release PR); verify quickstart §4 (GHCR … |
| 1 | 002/T047 | devops | M+ | 1.3 | 0.7 | Write .github/workflows/nightly.yml (cron 30 2 * * * + workflow_dispatch, contents … |
| 1 | 002/T049 | devops | M+ | 1.3 | 0.7 | Write .github/workflows/labels.yml (workflow_dispatch + push to main touching … |
| 1 | 002/T050 | devops | M+ | 1.3 | 0.7 | Audit every workflow: confirm every uses: is SHA-pinned with a version comment, no ${{ … |
| 1 | 002/T051 | devops | S+ | 0.3 | 0.1 | Run the nightly workflow once manually; commit the first ZAP report to … |
| 1 | 002/T053 | devops | M+ | 1.3 | 0.7 | Run the labels.yml workflow once so labels exist before the Sprint 1 issue export … |
| 1 | 002/T054 | devops | S+ | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md rows #6, #15, #18–#20, #22, #24, #25, #32, #35, #39 … |
| 2 | 003/T002 | devops | M | 0.9 | 0.4 | Add catalog/ and generated seed paths … |
| 2 | 003/T033 | devops | M+ | 1.3 | 0.7 | Add the ai-migrate service to deploy/compose/compose.yaml and MIGRATE_IMAGE to … |
| 2 | 004/T037 | devops | M+ | 1.3 | 0.7 | In the 002 mobile CI job, on PRs that change test/**/goldens/**, upload a goldens-diff … |
| 3 | 005/T002 | devops | M+ | 1.3 | 0.7 | Add make dev-secrets (scripts/dev/gen-secrets.sh) generating an Ed25519 JWT key, OTP … |
| 3 | 005/T044 | devops | M+ | 1.3 | 0.7 | Extend the 002 nightly.yml emulator job: start the stack with APP_ENV=ci and a core … |
| 3 | 006/T002 | devops | M | 0.9 | 0.4 | Implement scripts/catalog/scrub_check.py per FR-040 (Luhn 16-digit, IR+24, Iranian … |
| 3 | 006/T007 | devops | L+ | 2.5 | 1.3 | Add a catalog CI job (runs when catalog/** changes): api catalog validate, scrub-check … |
| 3 | 006/T012 | devops | M | 0.9 | 0.4 | Produce the first signed baseline apps/mobile/assets/catalog/bundle.v1.json through … |
| 3 | 006/T041 | devops | M+ | 1.3 | 0.7 | Write scripts/dev/sms-soak.sh (1,000 synthetic messages, random am force-stop and … |
| 3 | 010/T001 | devops | M | 0.9 | 0.4 | Add ETHERSCAN_API_KEY_FILE, TRONGRID_API_KEY_FILE, provider base URLs … |
| 4 | 007/T002 | devops | M | 0.9 | 0.4 | After the AI service proto stack (PRs #3+) is on main: move … |
| 4 | 007/T015 | devops | M+ | 1.3 | 0.7 | Wire the 002 ai-eval CI job to run make ai-eval (fake LLM) and fail on > 2-point … |
| 4 | 007/T046 | devops | M+ | 1.3 | 0.7 | Add ai-worker (same ai image, python -m smartfinance_ai.worker) to … |
| 4 | 007/T047 | devops | M+ | 1.3 | 0.7 | Bake the pinned multilingual-e5-small revision into deploy/docker/ai.Dockerfile … |

</details>

🔒 = waits on a design approval (see dependency map §3).

## 5. Pairing & handoffs

| Pair | Why |
|---|---|
| Roham ↔ Sadra | The AI service (Roham) and its Go proxy/outbox/RabbitMQ side (Sadra) must agree on the proto and event contracts. |
| Sepehr ↔ Roham | Device cascade (007 front) and server cascade share level names, thresholds, and test vectors. |
| Aria ↔ Mohammad Yavari | Kit goldens are reviewed by the designer before merge. |
| Amirhossein ↔ Mahziar | Secrets, Compose env, and the e2e emulator job for auth. |
| Mohammad Amin ↔ Sepehr | 008 builds on 006/007 outputs (transfers unlink, corrections, picker). |
| Everyone with bank SMS → Sadra | Draft synthetic fixtures for 006 T015–T020. |

## 6. Risks in this split

- **Contract mismatch with Roham's open PRs** (proto service names, taxonomy IDs). Must be settled before 007 work continues; see `roham-ai-progress.md` §3.
- **Sepehr carries the riskiest front work** (Kotlin capture + headless engine in 006). If he falls behind, move 010 front (8 tasks) to Aria.
- **Aria is on the critical path** (004). Front teammates can take isolated `[P]` kit widgets (004 T013–T018) in week 1 if needed.
- **Amirhossein spans two roles** (front + back). His 010 crypto backend already moved to Mohammad Yavari to keep his load even.
- **Mahziar has 67 devops tasks**, many small in 002. Simple ones can move to Mohammad Y./Sadra if CI slips.

## 7. Effort estimates: careful vs trust mode

Two ways to work with an AI coding agent:

- **Careful mode**: the person steers the agent task by task, reads every diff, runs and fixes tests themselves, iterates on designs. Default for code everyone builds on (money kernel, error pipeline, auth, outbox, data model).
- **Trust mode**: the agent works through tasks on its own, asks only when it finds ambiguity, and the person reviews each PR quickly with the five-point check below. Design approvals still come from the human designer (Constitution Art. VII), but can be given in batches.

**Fast-review five-point check (trust mode)**: (1) no float near money; (2) no phone/card/address/token/SMS text in logs or test data; (3) tests assert the task's behavior and were not weakened; (4) request/response shapes match `openapi.yaml`/protos; (5) no secrets committed.

### Calendar time

| Person | Careful (h) | Trust (h) | Careful at 4.5 h/day | Trust at 4.5 h/day |
|---|---:|---:|---:|---:|
| Mohammad Yavari | 56–88 | 26–40 | 12–19 days | 6–9 days |
| Sadra Sefidgari | 56–87 | 26–41 | 12–19 days | 6–9 days |
| Amirhossein Rastegar | 56–87 | 27–42 | 12–19 days | 6–9 days |
| Sepehr Narimani | 72–112 | 34–54 | 16–25 days | 8–12 days |
| Aria Doostkhah | 69–108 | 35–54 | 15–24 days | 8–12 days |
| Mohammad Amin Bahari | 33–52 | 16–26 | 7–11 days | 4–6 days |
| Roham Izadidoost | 16–25 | 8–12 | 4–6 days | 2–3 days |
| Mahziar Mirazimi | 60–93 | 30–46 | 13–21 days | 7–10 days |

At 4.5 focused hours a day, five days a week, trust mode fits most people in **1.5–2.5 weeks** and careful mode in **3–5 weeks**. Waiting on upstream work (001 → 003 → 004) and design approvals adds calendar time on top; the waves in §3 are planned to keep that small.

### How the numbers were made

1. Each task gets a size from its text: **S** (docs, records, runs), **M** (tests only, small implementation), **L** (tests + implementation), **design** (one mockup), **data** (authoring fixtures/seed data). A `+` marks integration-heavy work (Kotlin/native, emulators, Wire, testcontainers, RabbitMQ/outbox, pgvector/LLM, CI workflows, golden tests, crypto encodings), where agents need more human help.
2. Base hours (careful / trust): S 0.5 / 0.2 · M 1.75 / 0.7 · L 3.5 / 1.4 · design 1.1 / 0.25 · data 3.0 / 1.5. Integration-heavy M/L tasks ×1.4 careful and ×1.7 trust (trust mode saves less where the agent gets stuck).
3. Roham's tasks are discounted by what already exists in his PRs: done ×0.15 (alignment only), partial ×0.5.
4. Everything is scaled so Mohammad Yavari's total matches a hand estimate of his 72 tasks (≈ 70 h careful, ≈ 32 h trust); ranges are −20 % / +25 %.
5. These are planning numbers, not commitments. Re-estimate after week 1 using real throughput.

