# Sprint 1 Rubric Coverage Map

Maps each committed rubric metric (`docs/grading-rubric.md`: Mandatory Core + Tracks 1–3) to the spec-kit feature that delivers it. Track 4 (Product Analytics, SEO & Frontend Architecture) is not committed and is not tracked here.

Updated as each feature's spec and tasks are written. Status: **Planned** (feature + task IDs exist), **Partial** (some definition-of-done bullets missing, gap noted), **Deferred** (decided out of Sprint 1 planning, 2026-11-06), **Open** (no owner yet).

## Mandatory Core

| # | Metric | Pts | Feature(s) | Status | Notes / gaps |
|---|---|:-:|---|---|---|
| 1 | Figma prototype, all major screens | 10 | 021 (T001–T003) | Planned | HTML/PNG mockups approved (catalog); Figma library, all frames, clickable journeys, and README link planned in 021 |
| 2 | RBAC (User/Admin, 403) | 8 | 005, 013, 018 | Planned | 005 user/admin + 403 tests; 013 space roles (404/403); 018 admin portal with a route-table RBAC test |
| 3 | Software architecture | 7 | docs | Done | `docs/architecture/architecture.md` |
| 4 | Live API docs (Swagger, try-it-out, 200 + 400 examples) | 7 | 001 + every API feature (013, 016, 017, 018) + 021 T011 | Planned | New tags `spaces`, `sync`, admin, and account deletion merged into openapi.yaml (oasdiff: 0 breaking); every op needs 200 + 4xx examples; 021 verifies Swagger on staging |
| 5 | VPS provisioning | 6 | 019 | Planned | `scripts/ops/provision.sh`, `docs/ops/server.md` (needs VPS from the team) |
| 6 | CI/CD (build, test, deploy, rollback, dashboard) | 6 | 002 + 019 | Planned | Build/test/publish in 002; staging auto-deploy, production approval, `helm --atomic` rollback, rollback workflow in 019 |
| 7 | C4 diagrams | 6 | docs + 021 T004 | Planned | Structurizr DSL Context/Container/Component + exports in 021 |
| 8 | Design consistency | 6 | 004 | Done | Receipt Design System (`Ink Receipt System`) strictly applied across all 16 screens, 10 interactive modals, 3 web admin screens, and c01–c08 component states in `docs/design-system/SCREEN_CATALOG.md`; 0 px corners, desk `#2A2926`, paper `#F3F1EA`, semantic ink stamps, and thermal receipt typography enforced |
| 9 | Backend unit tests (≥ 70% business, ≥ 15 tests, HTML report) | 5 | 001 + all `[back]` | Planned | 001 gate: business packages ≥ 80%, HTML coverage artifact |
| 10 | API/integration tests (≥ 70% endpoints; 200/400/401/404/500) | 5 | 001 + 005–011 | Planned | Each API feature adds endpoint tests for those status codes |
| 11 | E2E frontend flows (≥ 3, screenshots on fail) | 5 | 005, 007–017 | Planned | Patrol on emulator: onboarding & permissions (005), OTP sign-in (005), review queue triage (007), ledger filtering & manual entry (008), soft-delete undo & trash (008), NL semantic search (008), crypto balance view & add wallet (010), dashboard net worth calculation & review banner (011) |
| 12 | Mocking external services, offline tests < 30 s, fakers | 5 | 001, 006, 010 | Done | 006 adds offline, fixture-driven parser tests: every template carries synthetic fixtures that run locally with no network or device (FR-040), and the device runs a bundle's own fixtures before activating it. External crypto blockchain & rate providers (Etherscan, Esplora, TronGrid, CoinGecko, Nobitex) isolated behind domain ports with httptest and fixture-driven fake providers (`internal/infrastructure/crypto/fake.go`); all offline unit & proxy integration tests pass in < 1 s (`tests/integration/crypto/proxy_test.go`) |
| 13 | Database design (ERD, PK/FK, 3NF note, scripts) | 5 | 003 | Done | `docs/architecture/data-model.md` (3 Mermaid ERDs, 3NF §5, keys); PNG exports in `docs/architecture/img/data-model-*.png`; core migrations in `services/core/migrations/` (000001–000006); taxonomy seed pipeline; round-trip & privacy tests pass |
| 14 | Sequence diagrams (≥ 2, alt flows) | 5 | docs + 021 T005–T006 | Planned | Add alt/error branches to §7 and new login, sync, deletion, induction diagrams |
| 15 | PR process & code review | 5 | 002 | Planned | Template, CODEOWNERS, required checks, branch protection doc |
| 16 | Issue tracking (board, assignees, labels, PR links) | 5 | export step + 021 T008 | Partial | 440 Sprint 1 issues exported; 021 exports 012–021 with type labels, milestones, and the board; team assigns people |
| 17 | Reliability & transactions (≥ 2 atomic ops, rollback proof) | 5 | 005, 007, 013, 016, 021 T009–T010 | Planned | UoW + outbox; OTP verify, classify job, space expense write, sync push batch; isolation levels + concurrency tests in 021 |
| 18 | Dockerization (Dockerfile per service, < 500 MB, .dockerignore, no hard-coded env) | 4 | 002 | Planned | |
| 19 | Compose (one command; frontend, backend, db, nginx; volumes) | 4 | 002 + 018 | Planned | 018 replaces the placeholder web root with the admin web build |
| 20 | Branching strategy (protected main, README) | 4 | 002 + docs | Planned | README links to git-workflow |
| 21 | Project structure & modularity | 4 | 001 | Planned | |
| 22 | Nginx reverse proxy (`/api` → backend, `/` → frontend, no direct backend port) | 3 | 002 | Planned | |
| 23 | Domain & HTTPS | 3 | 019 | Planned | Host Nginx + certbot (crontab renewal), three hosts |
| 24 | Env vars & secrets (.env per service, .env.example) | 3 | 001 + 002 | Planned | |
| 25 | Automated tests in CI | 3 | 002 | Planned | |
| 26 | Structured logging (JSON, levels, request_id, user_id, masking, stdout) | 3 | 001 (+005 adds user_id) | Planned | |
| 27 | Sentry (stack trace, user id, URL; front and back separate; alerts; demo error) | 3 | 001 | Planned | Mobile Sentry added to 001; alert rule + demo error in 001 polish |
| 28 | Health/readiness (`/health`, `/ready`, `/live`, muted logs, 200/503) | 3 | 001 | Planned | Rubric paths added as aliases |
| 29 | Token security (expiry, strong key, revocation) | 3 | 005 | Planned | |
| 30 | Password & sensitive data (hashing, encryption at rest) | 3 | 005, 009, 017 | Planned | No user passwords (OTP); OTP codes hashed; admin passwords Argon2id (018); card data masked; 017 writes `docs/security/data-protection.md` and keeps DEKs out of backups |
| 31 | Input validation & injection | 3 | 001 + all | Planned | Receive[T] validation, GORM parameterized queries; payload tests in 005 |
| 32 | Conventional commits (+ issue refs) | 3 | 002 | Planned | Governance job |
| 33 | UFW firewall | 2 | 019 | Planned | UFW 22/80/443 only; `ufw status verbose` committed |
| 34 | HTTPS enforcement | 2 | 019 | Planned | HTTP→HTTPS 301, HSTS, Secure cookies test |
| 35 | CORS policy | 2 | 002 | Planned | Explicit allow-list, methods, headers, preflight |

## Track 1: Cloud Infrastructure & Resilience

| # | Metric | Pts | Feature | Status |
|---|---|:-:|---|---|
| 36 | Kubernetes | 15 | 019 | Planned (k3s, Helm chart, ≥ 2 core-api replicas, Ingress, README) |
| 37 | Prometheus & Grafana | 8 | 019 | Planned (kube-prometheus-stack, node-exporter, 5 dashboards) |
| 38 | DB backup cron | 4 | 019 | Planned (daily encrypted pg_dump cron outside the DB volume, 7-day retention, restore drill) |
| 39 | Multi-stage Dockerfile (+ documented size difference) | 4 | 002 | Planned |
| 40 | Loki/ELK | 4 | 019 | Planned (Loki + Grafana Alloy, 14-day PVC retention) |
| 41 | OWASP ZAP scan + committed report | 3 | 002 + 019 | Planned (nightly baseline against Compose stack) |
| 42 | Restart policies | 2 | 002 | Planned (`restart: always`) |
| 43 | Dependency vuln scanning + review doc | 2 | 002 | Planned |

## Track 2: High-Performance Backend

| # | Metric | Pts | Feature | Status |
|---|---|:-:|---|---|
| 44 | Backend performance optimization | 15 | 020 | Planned (Redis cache-aside + ETag, N+1 removal, indexes, tuning; before/after per PR) |
| 45 | Design patterns (≥ 3, documented) | 10 | 020 | Done (`docs/architecture/design-patterns.md`, 8 patterns with code links and trade-offs) |
| 46 | Baseline benchmark | 8 | 020 | Planned (`perf-baseline` tag, ≥ 4 endpoints × 4 load levels, CPU/RAM/RPS) |
| 47 | RabbitMQ async (producer/consumer, durable) | 8 | 007 + 016 + 018 | Partial | Core half is built and tested. The outbox relay (`FOR UPDATE SKIP LOCKED`, at-least-once, 7-day pruning, graceful drain) is in [`outbox/`](../services/core/internal/infrastructure/outbox/relay.go); the durable topic exchange, retry queues (10 s, 1 min, 10 min) and DLQ after 5 attempts are declared in [`rabbitmq/topology.go`](../services/core/internal/infrastructure/rabbitmq/topology.go); the confirm-based [`publisher.go`](../services/core/internal/infrastructure/rabbitmq/publisher.go) and the retrying [`consumer.go`](../services/core/internal/infrastructure/rabbitmq/consumer.go) run in `core-worker`. Evidence: [relay against Postgres](../services/core/tests/integration/outbox_relay_test.go), [SKIP LOCKED race](../services/core/tests/integration/outbox_skip_locked_test.go), [broker test with a RabbitMQ container](../services/core/tests/integration/rabbitmq_broker_test.go) (delivery, retry, DLQ, unroutable, outage); design in [007 research R5](007-classification-cascade/research.md). Gap: the classify-job consumers (007 T021, T022) and the AI-side outbox worker (007 T025) are not built, so no end-to-end job flow yet (T023). Note: 006 SMS ingestion runs locally on the device and uses no broker (INV-1) |
| 48 | Load testing (k6, ≥ 50 VUs) | 5 | 020 | Planned (k6 10–200 VUs + 30-min soak at 50 VUs, bottleneck list) |
| 49 | NFR documentation | 5 | 020 | Partial (`docs/architecture/nfr.md` first draft; measured values finalized in T020) |
| 50 | Performance report | 5 | 020 | Planned (`docs/performance/report.md`) |
| 51 | API metrics monitoring | 4 | 020 (metrics) + 019 (dashboard, alerts) | Partial (`observability.Registry`, `:9090/metrics`, `middleware.Metrics`, `docs/ops/observability.md` landed; Grafana dashboard in 019) |
| 52 | Coverage reporting (HTML, ≥ 80% critical, Codecov) | 3 | 001 + 002 | Partial | Go side is in place: [`coverage-gate.sh`](../services/core/scripts/coverage-gate.sh) enforces floors (money ≥ 95%, kernel/domain/usecase ≥ 80%, total ≥ 75%), runs as the "Coverage gate" step in [`ci.yml`](../.github/workflows/ci.yml) and writes `coverage.html` as a build artifact; floors and exclusions are documented in [`docs/testing/strategy.md`](../docs/testing/strategy.md). Gaps: AI-service `pytest-cov` gates for `cascade/`, `privacy/`, `search/`, `servicers/` (007 T016) and a Codecov upload are not done |
| 53 | Test documentation | 3 | 001 | Planned (`docs/testing/strategy.md`) |
| 54 | Release tags, semver, changelog, image tags aligned | 3 | 002 | Planned (release-please + publish semver tags) |
| 55 | Rate limiting (429, Redis, headers) | 3 | 005, 010 | Partial | Implemented per-provider token buckets and per-device rate limiting (30 req/h for balances, 60 req/h for prices) on crypto routes returning RFC 7807 429 Too Many Requests with Retry-After and RateLimit-* headers (FR-013, `crypto_controller.go`); 005 adds OTP rate limits; 013 (join), 016 (push), 017 (deletion), 018 (admin login, skeletons) add theirs |
| 56 | Secure HTTP headers | 2 | 002 | Planned (HSTS only once TLS exists) |
| 57 | Error handling w/o leakage | 2 | 001 | Planned |
| 58 | DB access restriction | 2 | 001 + 002 + 003 | Done | Strict owner vs runtime role split in `scripts/db/bootstrap.sql` (`sf_core`/`sf_ai` owners vs `sf_core_app`/`sf_ai_app` runtime DML only); search_path set per role; public schema revoked; schema isolation and append-only audit_log enforced and verified in `tests/integration/schema_isolation_test.go` and `core_constraints_test.go` |

## Track 3: Applied AI & Search

| # | Metric | Pts | Feature | Status | Notes |
|---|---|:-:|---|---|---|
| 59 | RAG in product | 10 | 007 (+ 018 template induction) | Planned | Two RAG paths: retrieved merchants as few-shot context in the classifier (Roham PR #16) and the help assistant answering from docs with citations (`KnowledgeService.Answer`, Roham PR #24); plus NL ledger search. Evidence so far is design only: [FR-031/FR-032/FR-038](007-classification-cascade/spec.md), [research R2, R3 and R8](007-classification-cascade/research.md), and the seeded taxonomy data at [`services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json`](../services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json). The retrieval stage, prompt file and eval baseline (007 T011, T012, T014) are not on `main` yet; add test and eval links when they land |
| 60 | Semantic search (natural-language query) | 8 | 007 (backend) + 008 (S04 UI) | Planned | Natural-language ledger search: scrubbed query (`POST /v1/search/interpret`) → pgvector semantic retrieval + LLM → structured `LedgerFilter` applied on device (c08 approved mockup in `docs/design-system/SCREEN_CATALOG.md` with smart search chips, offline FTS5 local fallback, and 30-day trash). Evidence so far is design only: user story and acceptance scenarios in [007 spec](007-classification-cascade/spec.md) (FR-038; the ≥ 30-query search golden set is 007 T005), [research R7/R8](007-classification-cascade/research.md) and the approved c08 mockup; `InterpretLedgerQuery`, `usecase/classify/search.go` (007 T013, T044) and the search golden set (T005) are not on `main` yet |
| 61 | AI-powered feature | 8 | 007 (+ 018 AI regex proposals) | Planned | Hybrid cascade + review queue. Evidence so far is design only: [spec](007-classification-cascade/spec.md) (cache → dictionary → retrieval → LLM with calibrated confidence, FR-030 to FR-042), [plan](007-classification-cascade/plan.md), [research R1-R4](007-classification-cascade/research.md) and the [taxonomy](../catalog/taxonomy/v1.yaml) the cascade classifies into. The cascade, eval harness (`make ai-eval`, accuracy and ECE gates) and the review-queue UI are not on `main` yet; add the eval report and test links when they land |
| 62 | CAPTCHA on abuse-prone endpoints | 3 | 005 | Planned | OTP send; server-side verification; fallback when the provider is down |

## Deferred total

Update 2026-11-15: every item deferred on 2026-11-06 now has a feature: #5, #6 (deploy), #23, #33, #34, #36, #37, #38, #40 → 019; #44, #45, #46, #48, #49, #50, #51 → 020 (dashboards/alerts in 019). Cross-cutting gaps found in the alignment check (#1 Figma, #7 C4 tool files, #14 alternative flows, #16 board for new tasks, #17 isolation level, #4 live Swagger) → 021. Nothing in Mandatory Core or Tracks 1–3 is unowned. Track 4 remains uncommitted.
