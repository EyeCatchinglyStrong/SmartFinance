# SmartFinance Rubric Coverage Map

Maps each committed rubric metric (`docs/grading-rubric.md`: Mandatory Core + Tracks 1–3) to the spec-kit feature and evidence that delivers it. Track 4 (Product Analytics, SEO & Frontend Architecture) is not committed and is not tracked here.

Last audited: 2026-11-24 (`021/T012`, `main@4de99bf`). Status: **Done** (all DoD bullets met with evidence), **Partial** (core/AI/design slice landed; remaining gap & owner noted), **Planned** (not yet merged; owner noted).

## Mandatory Core

| # | Metric | Pts | Feature(s) | Status | Notes / Evidence / Gaps |
|---|---|:-:|---|---|---|
| 1 | Figma prototype, all major screens | 10 | 021 (T001–T003) | Done | [Figma Prototype](https://www.figma.com/design/EwM78Z9EVxDQzN3sixy4NE/SmartFinance?node-id=0-1&p=f&t=sGuxWWCTgcT9HvaS-0) (`01 · Receipt UI Kit` component sets & tokens, `02 · Mobile Screens` S01–S16, `03 · Interactive Modals` M01–M10, `04 · Component States` c01–c27, `05 · Admin Web Portal` A01–A03/c25–c28, clickable `Mobile E2E` & `Admin Portal` prototype flows) |
| 2 | RBAC (User/Admin, 403) | 8 | 005, 013, 018 | Done | 013 space roles (`SpaceMembershipMiddleware`, `RequireSpaceRole`), 018 admin RBAC (`AdminAuthMiddleware`, `RequireAdminPermission`), & 005 user/guest JWT RBAC (`UserAuthMiddleware`, `jwt/issuer.go`, `auth_otp_controller.go`) |
| 3 | Software architecture | 7 | docs | Done | [`docs/architecture/architecture.md`](../docs/architecture/architecture.md) |
| 4 | Live API docs (Swagger, try-it-out, 200 + 400 examples) | 7 | 001 + 010/013/016/017/018 + 021 T011 | Partial | `services/core/api/openapi.yaml` (`oasdiff`: 0 breaking), 200/4xx examples, local Swagger UI at `/docs` (`internal/presentation/docs/`); Gap: live staging verification (`021/T011`, `Mahziar`) |
| 5 | VPS provisioning | 6 | 019 | Planned | `019` (`scripts/ops/provision.sh`, `Mahziar`) |
| 6 | CI/CD (build, test, deploy, rollback, dashboard) | 6 | 002 + 019 | Partial | `002` CI build/test/lint/eval/security jobs in `.github/workflows/ci.yml`; Gap: staging/prod deploy & rollback (`019`, `Mahziar`) |
| 7 | C4 diagrams | 6 | docs + 021 T004 | Done | Structurizr DSL [`docs/architecture/c4/workspace.dsl`](../docs/architecture/c4/workspace.dsl) (System Context, Container, `core-api` Component) + [`docs/architecture/architecture.md`](../docs/architecture/architecture.md) |
| 8 | Design consistency | 6 | 004 + 012–018 | Done | Receipt Design System (`Ink Receipt System`) strictly applied across all 55 HTML/PNG assets (`S01`–`S16`, `M01`–`M10`, `A01`–`A03`, `c01`–`c28`) in [`docs/design-system/SCREEN_CATALOG.md`](../docs/design-system/SCREEN_CATALOG.md) |
| 9 | Backend unit tests (≥ 70% business, ≥ 15 tests, HTML report) | 5 | 001 + all `[back]` | Done | `services/core/scripts/coverage-gate.sh` (money ≥ 95%, kernel/domain/usecase ≥ 80%, total ≥ 75%) + `services/ai` `pytest` suite |
| 10 | API/integration tests (≥ 70% endpoints; 200/400/401/404/500) | 5 | 001 + 010/013/016/017/018 | Partial | Full HTTP matrices in `crypto_controller_test.go`, `account_controller_test.go`, `spaces_controller_test.go`, `sync_controller_test.go`, `admin_portal_test.go`; Gap: `005`–`008` endpoints (`Amirhossein`/`Sadra`) |
| 11 | E2E frontend flows (≥ 3, screenshots on fail) | 5 | 005, 007–017 | Planned | `apps/mobile` Flutter app & Patrol E2E suite not yet merged (`Aria`/`Sepehr`/`Amirhossein`) |
| 12 | Mocking external services, offline tests < 30 s, fakers | 5 | 001, 006, 010 | Done | Fixture-driven parser tests + `internal/infrastructure/crypto/fake.go` (`tests/integration/crypto/proxy_test.go` < 1 s) |
| 13 | Database design (ERD, PK/FK, 3NF note, scripts) | 5 | 003, 013, 016, 017, 018, 020 | Done | [`docs/architecture/data-model.md`](../docs/architecture/data-model.md) (ERDs, 3NF §5, keys), `docs/architecture/img/data-model-*.png`, migrations `000001`–`000012` |
| 14 | Sequence diagrams (≥ 2, alt flows) | 5 | docs + 021 T005–T006 | Done | [`docs/architecture/architecture.md`](../docs/architecture/architecture.md) §7.0–§7.9 (`alt`/`opt`/`break` error branches & `-)` async arrows) + `make check-diagrams` |
| 15 | PR process & code review | 5 | 002 | Done | `.github/pull_request_template.md`, `CODEOWNERS`, required CI checks, PRs reviewed before merge |
| 16 | Issue tracking (board, assignees, labels, PR links) | 5 | 001–021 + 021 T008 | Done | GitHub Issues `#1`–`#836` + `scripts/planning/github_issues_sync.py` & `jira_sync.py` with `type:*`, `feature:*`, milestones, and Projects board |
| 17 | Reliability & transactions (≥ 2 atomic ops, rollback proof) | 5 | 005, 007, 013, 016, 017, 021 T009–T010 | Done | `UnitOfWork` + `WithIsolation` + `tx_retry.go` (`40001`/`40P01` jitter retry); atomic ops in `013` spaces, `016` sync push, `017` deletion; [`services/core/tests/integration/concurrency_test.go`](../services/core/tests/integration/concurrency_test.go) (1,000 parallel iterations, 0 lost updates) |
| 18 | Dockerization (Dockerfile per service, < 500 MB, .dockerignore, no hard-coded env) | 4 | 002 + 018 | Partial | `core-api`, `core-worker`, `ai-api` Dockerfiles & image-size gate (`scripts/ci/check-image-size.sh`); Gap: `admin-web.Dockerfile` (`018/T034`, `Mahziar`) |
| 19 | Compose (one command; frontend, backend, db, nginx; volumes) | 4 | 002 + 018 + 020 | Partial | `deploy/compose/` + `perf/env/compose.perf.yaml` + `deploy/compose/observability/`; Gap: `admin-web` service in Compose (`018/T034`, `Mahziar`) |
| 20 | Branching strategy (protected main, README) | 4 | 002 + docs | Done | `AGENTS.md`, `docs/guidelines/git-workflow.md`, `sprintN/<type>/<desc>` branches |
| 21 | Project structure & modularity | 4 | 001 | Done | Clean Architecture enforced by AST linter [`services/core/tests/archtest/arch_test.go`](../services/core/tests/archtest/arch_test.go) |
| 22 | Nginx reverse proxy (`/api` → backend, `/` → frontend, no direct backend port) | 3 | 002 + 018 | Partial | `002` edge proxy config; Gap: `/admin/` location (`018/T034`, `Mahziar`) |
| 23 | Domain & HTTPS | 3 | 019 | Planned | Host Nginx + certbot (`019`, `Mahziar`) |
| 24 | Env vars & secrets (.env per service, .env.example) | 3 | 001 + 002 | Done | [`deploy/compose/.env.example`](../deploy/compose/.env.example), `.gitignore`, zero hardcoded secrets |
| 25 | Automated tests in CI | 3 | 002 | Done | `.github/workflows/ci.yml` runs Go tests, AI pytest/evals, catalog/contract checks |
| 26 | Structured logging (JSON, levels, request_id, user_id, masking, stdout) | 3 | 001 | Done | `services/core/internal/presentation/middleware/access_log.go` (JSON stdout, `request_id`, PII masking) |
| 27 | Sentry (stack trace, user id, URL; front and back separate; alerts; demo error) | 3 | 001 | Partial | `services/core/internal/infrastructure/sentry/` landed; Gap: mobile Sentry (`apps/mobile`) |
| 28 | Health/readiness (`/health`, `/ready`, `/live`, muted logs, 200/503) | 3 | 001 | Done | `SystemController` (`/health`, `/ready`, `/live`, `/healthz`, `/readyz` + `cmd/api healthcheck`, `cmd/worker healthcheck`) |
| 29 | Token security (expiry, strong key, revocation) | 3 | 005 + 018 | Partial | `018` Admin JWT (`aud=admin`, refresh rotation + reuse detection) & `005` EdDSA user/guest JWT (`internal/infrastructure/tokens/jwt/issuer.go`, `user_auth.go`); Gap: `005` Redis refresh-token rotation (`T006`) |
| 30 | Password & sensitive data (hashing, encryption at rest) | 3 | 005, 009, 017, 018 | Done | Admin passwords Argon2id + TOTP (`usecase/admin/auth.go`), envelope encryption (`SpaceKeyring`, `UserFieldCipher`), `core.user_keys` crypto-shredding ([`docs/security/data-protection.md`](../docs/security/data-protection.md), [`scripts/db/test_backup_shred.sh`](../scripts/db/test_backup_shred.sh)) |
| 31 | Input validation & injection | 3 | 001 + all | Done | `Receive[T]` validator, `allowlist.go`, RE2-safe lint, GORM parameterized queries |
| 32 | Conventional commits (+ issue refs) | 3 | 002 | Done | Enforced across PR history (`feat:`, `fix:`, `docs:`, `perf:`, `test:`, `chore:` + `Closes #N`) |
| 33 | UFW firewall | 2 | 019 | Planned | `019` (`Mahziar`) |
| 34 | HTTPS enforcement | 2 | 019 | Planned | `019` (`Mahziar`) |
| 35 | CORS policy | 2 | 002 | Partial | Explicit allow-list & preflight (`002`) |

## Track 1: Cloud Infrastructure & Resilience

| # | Metric | Pts | Feature | Status | Notes / Evidence / Gaps |
|---|---|:-:|---|---|---|
| 36 | Kubernetes | 15 | 019 | Planned | `019` (k3s, Helm chart, ≥ 2 replicas, `Mahziar`) |
| 37 | Prometheus & Grafana | 8 | 019 + 020 | Partial | Compose observability profile (`deploy/compose/observability/`) & `:9090/metrics` landed (`020`); Gap: k3s `kube-prometheus-stack` (`019`, `Mahziar`) |
| 38 | DB backup cron | 4 | 019 | Planned | `019` (`Mahziar` / `Sadra`) |
| 39 | Multi-stage Dockerfile (+ documented size difference) | 4 | 002 | Done | Multi-stage Go/Python Dockerfiles + `scripts/ci/check-image-size.sh` |
| 40 | Loki/ELK | 4 | 019 | Planned | `019` (`Mahziar`) |
| 41 | OWASP ZAP scan + committed report | 3 | 002 + 019 | Partial | `docs/security/zap/` rules & README landed; Gap: staging scan report (`019`, `Mahziar`) |
| 42 | Restart policies | 2 | 002 | Done | `restart: always` in Compose |
| 43 | Dependency vuln scanning + review doc | 2 | 002 | Done | CI vulnerability scanning (`govulncheck`, `pip-audit`) |

## Track 2: High-Performance Backend

| # | Metric | Pts | Feature | Status | Notes / Evidence / Gaps |
|---|---|:-:|---|---|---|
| 44 | Backend performance optimization | 15 | 020 | Done | Redis `CatalogCache` + `singleflight` + `ETag`/`304`, `SummaryCache` (60s TTL + push invalidation), N+1 removal in `admin_repository.go`, `000012_perf_indexes`, `GzipJSON` middleware |
| 45 | Design patterns (≥ 3, documented) | 10 | 020 | Done | [`docs/architecture/design-patterns.md`](../docs/architecture/design-patterns.md) (8 patterns with code links & trade-offs) |
| 46 | Baseline benchmark | 8 | 020 | Done | [`docs/performance/baseline.md`](../docs/performance/baseline.md), [`perf/env/compose.perf.yaml`](../perf/env/compose.perf.yaml) |
| 47 | RabbitMQ async (producer/consumer, durable) | 8 | 007 + 016 + 018 | Partial | Core outbox relay (`outbox/relay.go`), durable topology (`rabbitmq/topology.go`), publisher/consumer, `018` `template_proposed_consumer.go`, & AI worker (`services/ai` PR #21); Gap: `007` classify job wiring (`Sadra`) |
| 48 | Load testing (k6, ≥ 50 VUs) | 5 | 020 | Done | [`perf/k6/scenarios/api_load.js`](../perf/k6/scenarios/api_load.js), [`perf/k6/seed/seed.py`](../perf/k6/seed/seed.py) |
| 49 | NFR documentation | 5 | 020 | Done | [`docs/architecture/nfr.md`](../docs/architecture/nfr.md) |
| 50 | Performance report | 5 | 020 | Done | [`docs/performance/report.md`](../docs/performance/report.md), [`perf/report/build.py`](../perf/report/build.py), Go `testing.B` micro-benchmarks |
| 51 | API metrics monitoring | 4 | 020 + 019 | Partial | `observability.Registry`, `:9090/metrics`, `middleware.Metrics`, [`docs/ops/observability.md`](../docs/ops/observability.md), `deploy/compose/observability/` landed; Gap: k3s Grafana alerts (`019`, `Mahziar`) |
| 52 | Coverage reporting (HTML, ≥ 80% critical, Codecov) | 3 | 001 + 002 | Partial | Go `coverage-gate.sh`; AI `make -C services/ai test`: ≥ 80% in total and in each package, HTML artifact in CI, modules below it justified in `services/ai/README.md#test-coverage`. Gap: Codecov refuses the uploads until the repository secret `CODECOV_TOKEN` is set |
| 53 | Test documentation | 3 | 001 | Done | [`docs/testing/strategy.md`](../docs/testing/strategy.md) |
| 54 | Release tags, semver, changelog, image tags aligned | 3 | 002 | Partial | Release workflow in `.github/workflows/` |
| 55 | Rate limiting (429, Redis, headers) | 3 | 005, 010, 013, 016, 017, 018 | Partial | Per-device & per-provider limiters with 429 + `Retry-After` in `005` (`otp/redisstore`, `auth_otp_controller.go`), `010`, `013`, `016`, `017`, `018`; Gap: `005` Redis GCRA limiter (`T007`) |
| 56 | Secure HTTP headers | 2 | 002 + 018 + 019 | Partial | Edge security headers (`002`); Gap: HSTS on TLS (`019`, `Mahziar`) |
| 57 | Error handling w/o leakage | 2 | 001 | Done | RFC 7807 `controllers.RenderProblem` + `middleware/recovery.go` (no stack traces to clients) |
| 58 | DB access restriction | 2 | 001 + 002 + 003 | Done | `scripts/db/bootstrap.sql` (`sf_core`/`sf_ai` owners vs `sf_core_app`/`sf_ai_app` DML-only), verified by `schema_isolation_test.go` |

## Track 3: Applied AI & Search

| # | Metric | Pts | Feature | Status | Notes / Evidence / Gaps |
|---|---|:-:|---|---|---|
| 59 | RAG in product | 10 | 007 + 018 | Partial | The LLM of the cascade gets the nearest labeled merchants from pgvector as evidence (`docs/ai/cascade.md`), and `KnowledgeService.Answer` answers from the help articles (`services/ai`); Gap: `core-api` has no endpoint for `Answer`, and the app no screen |
| 60 | Semantic search (natural-language query) | 8 | 007 + 008 | Partial | `POST /v1/search/interpret` finds categories and merchants by meaning, and the ledger screen uses it; old and new search compared in `docs/ai/semantic-search.md`; Gap: the app ignores the date range, and shows no rows when the answer is a merchant |
| 61 | AI-powered feature | 8 | 007 + 018 | Partial | Every transaction the phone cannot categorize goes through the 4-level cascade (`POST /v1/classify`), and what stays unsure lands in the review queue; `docs/ai/cascade.md` explains the problem it solves and how well; Gap: a recorded run on a phone against the deployed stack |
| 62 | CAPTCHA on abuse-prone endpoints | 3 | 005 | Done | `005` ALTCHA SHA-256 PoW challenge & verification on OTP send (`internal/usecase/auth/captcha_logout.go`, `auth_otp_controller.go`) |

## Summary

- **Audit Date**: 2026-11-24 (`021/T012`)
- **Done**: 28 metrics · **Partial**: 22 metrics · **Planned**: 12 metrics (62 total committed metrics; Track 4 uncommitted).
- **Live Demo Script**: [`docs/demo/rubric-walkthrough.md`](../docs/demo/rubric-walkthrough.md)
