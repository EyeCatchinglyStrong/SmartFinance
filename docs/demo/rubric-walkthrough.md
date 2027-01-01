# SmartFinance Live Demo Script & Rubric Walkthrough (`021/T013`)

This document is the step-by-step live demonstration guide for the Software Engineering Course Evaluation Rubric (`#1`–`#62` across **Mandatory Core** and **Tracks 1–3**).

---

## 1. Pre-Demo Quick Start (Local Stack & Verification)

Run these commands from the repository root before presenting:

```bash
# 1. Verify Go core backend (Clean Architecture, Money Kernel, Spaces, Sync, Account Deletion, Admin Portal, Perf)
cd services/core && go test -race ./...

# 2. Verify Python AI service (Classification Cascade, pgvector Retrieval, RAG, Semantic Search, Template Induction)
cd services/ai && uv run pytest -q

# 3. Verify Taxonomy & Contract Integrity (INV-10)
make catalog-test && make check-generated && make contracts-breaking

# 4. Run Core API locally (Swagger UI at http://localhost:8080/docs, Metrics at :9090/metrics)
make run-core-api
```

---

## 2. Live Demo Flow (Stations 1–6)

### Station 1: Design System & Interactive Prototype (`#1`, `#8`)
1. **Receipt Design System**: Open [docs/design-system/DESIGN.md](../design-system/DESIGN.md) and [docs/design-system/SCREEN_CATALOG.md](../design-system/SCREEN_CATALOG.md).
2. **Interactive HTML Mockups**: Open `docs/design-system/screens/s01_splash_permissions.html` in a browser and click through:
   - Onboarding (`S01`) → Dashboard (`S02`) → Review Queue (`S03`) → Ledger (`S04`) → Split Detail (`S05`)
   - Budget (`S10`) → Shared Spaces (`S11`, `S12`) → Crypto Portfolio (`S08`, `S09`)
   - Settings (`S14`) → Privacy Audit (`S15`) → Crypto-Shredding (`M02`)
   - Web Admin Portal (`A01` → `A02` → `A03`)
3. **Figma Prototype**: Open the Figma link in [README.md](../../README.md) (once `021/T001–T003` are published) to show the component library, 420 px mobile frames, 1440 px desktop admin frames, and clickable user journeys.

### Station 2: Architecture, C4 & Sequence Diagrams (`#3`, `#7`, `#13`, `#14`, `#45`, `#49`)
1. **System Architecture & NFRs**: Show [docs/architecture/architecture.md](../architecture/architecture.md) and [docs/architecture/nfr.md](../architecture/nfr.md).
2. **C4 Model (Structurizr DSL)**: Show [docs/architecture/c4/workspace.dsl](../architecture/c4/workspace.dsl) (System Context, Container, and `core-api` Component views).
3. **Database Design (ERD & 3NF)**: Show [docs/architecture/data-model.md](../architecture/data-model.md), `docs/architecture/img/data-model-*.png`, and migrations `services/core/migrations/000001..000012`.
4. **Sequence Diagrams with Error Branches**: Show `architecture.md` §7.0–§7.9 (`alt`/`opt`/`break` error flows and `-)` async arrows).
5. **Design Patterns**: Show [docs/architecture/design-patterns.md](../architecture/design-patterns.md) (8 patterns: Repository, Unit of Work, Transactional Outbox, Strategy, Chain of Responsibility, Adapter, Circuit Breaker/Singleflight, Cache-Aside).

### Station 3: Clean Architecture, Reliability, Security & Testing (`#2`, `#9`, `#10`, `#12`, `#17`, `#21`, `#30`, `#31`, `#52`, `#53`, `#58`)
1. **Architecture Guard & Coverage Gate**:
   ```bash
   cd services/core
   go test -v ./tests/archtest/...
   ./scripts/coverage-gate.sh
   ```
2. **Transaction Isolation & 1,000-Iteration Concurrency Test (`#17`)**:
   - Show `services/core/internal/infrastructure/persistence/tx_retry.go` (`WithIsolation`, SQLSTATE `40001`/`40P01` retry) and `docs/architecture/backend-architecture.md`.
   - Show/run `services/core/tests/integration/concurrency_test.go` (competing sync pushes & settlement confirmations, 0 lost updates).
3. **RBAC & Admin Portal Security (`#2`, `#30`)**:
   - Show `services/core/internal/presentation/controllers/v1/admin_portal_test.go` (route-table RBAC: 401 unauthenticated, 403 `role=user` / missing `catalog_publisher`, 423 lockout, TOTP step-up, INV-9 zero-PII scan).
4. **Crypto-Shredding & Backup Safety (`#30`)**:
   - Show [docs/security/data-protection.md](../security/data-protection.md) and `scripts/db/test_backup_shred.sh` (`pg_dump --exclude-table=core.user_keys` → delete user → restore → 0 decryptable `*_enc` fields).
5. **Offline Provider Mocking (`#12`)**:
   ```bash
   cd services/core && go test -v ./tests/integration/crypto/...
   ```

### Station 4: Live API, Swagger Docs & Async Messaging (`#4`, `#26`, `#28`, `#47`, `#55`, `#57`)
1. **Swagger UI & OpenAPI**: Open `http://localhost:8080/docs` (with `APP_ENV=dev` or `local`) and show `/v1/crypto/*`, `/v1/spaces/*`, `/v1/sync/*`, `/v1/me`, and `/admin/v1/*` with 200 and 4xx examples.
2. **Health & Readiness (`#28`)**:
   ```bash
   curl -i http://localhost:8080/live
   curl -i http://localhost:8080/ready
   curl -i http://localhost:8080/health
   ```
3. **RabbitMQ Outbox & Broker (`#47`)**:
   - Show `services/core/internal/infrastructure/outbox/relay.go` (`FOR UPDATE SKIP LOCKED`), `rabbitmq/topology.go` (durable exchange + 10s/1m/10m retry queues + DLQ), and `services/core/cmd/worker/template_proposed_consumer.go`.

### Station 5: Performance, Caching, Observability & Benchmarks (`#44`, `#46`, `#48`, `#50`, `#51`)
1. **Metrics Endpoint (`#51`)**: `curl -s http://localhost:9090/metrics | head -n 30` and [docs/ops/observability.md](../ops/observability.md).
2. **Redis Cache-Aside, Singleflight, ETag/304, Gzip, Indexes (`#44`)**:
   - Show `services/core/internal/infrastructure/cache/{catalog_cache.go,summary_cache.go}`, `middleware/gzip.go`, `migrations/000012_perf_indexes.up.sql`.
3. **k6 Load Suite & Micro-Benchmarks (`#46`, `#48`, `#50`)**:
   - Show `perf/env/compose.perf.yaml`, `perf/k6/scenarios/api_load.js`, [docs/performance/baseline.md](../performance/baseline.md), and [docs/performance/report.md](../performance/report.md).
   ```bash
   cd services/core && go test -bench=. ./internal/kernel/money/... ./internal/usecase/sync/... ./internal/usecase/admin/...
   ```

### Station 6: Applied AI & Search Engineering (`#59`, `#60`, `#61`)
1. **4-Level Hybrid Classification Cascade (`#61`)**:
   - Show `services/ai/src/smartfinance_ai/pipeline/` (Cache → Dictionary → pgvector kNN Retrieval → LLM Gateway with isotonic calibration & provenance `INV-6`).
2. **RAG & Semantic Search (`#59`, `#60`)**:
   - Show `services/ai/src/smartfinance_ai/knowledge/` (`KnowledgeService`, `pgvector` retrieval, few-shot LLM classifier, `InterpretLedgerQuery`).
   - Run `cd services/ai && uv run pytest -q`.

---

## 3. Complete Rubric Lookup Table (`#1`–`#62`)

| # | Metric | Pts | Where to Show / Command | Current Readiness |
|---:|---|---:|---|---|
| 1 | Figma prototype | 10 | [Figma Prototype](https://www.figma.com/design/EwM78Z9EVxDQzN3sixy4NE/SmartFinance?node-id=0-1&p=f&t=sGuxWWCTgcT9HvaS-0) + `docs/design-system/screens/*.html` | Ready |
| 2 | RBAC (User/Admin, 403) | 8 | `admin_portal_test.go`, `spaces_controller_test.go` | Ready (core); `005` user OTP pending |
| 3 | Software architecture | 7 | `docs/architecture/architecture.md` | Ready |
| 4 | Live API docs (Swagger) | 7 | `http://localhost:8080/docs`, `services/core/api/openapi.yaml` | Ready locally; staging `019` pending |
| 5 | VPS provisioning | 6 | `019` (`scripts/ops/provision.sh`) | Pending (`019` Mahziar) |
| 6 | CI/CD pipeline | 6 | `.github/workflows/*.yml` | Partial (`002` CI ready; `019` CD pending) |
| 7 | C4 diagrams | 6 | `docs/architecture/c4/workspace.dsl` + `architecture.md` | Ready (DSL); PNG export via Docker |
| 8 | Design consistency | 6 | `docs/design-system/DESIGN.md`, `SCREEN_CATALOG.md` | Ready |
| 9 | Unit tests (backend) | 5 | `make core-test` & `./services/core/scripts/coverage-gate.sh` | Ready |
| 10 | API / integration tests | 5 | `go test ./internal/presentation/controllers/v1/...` | Ready for `010/013/016/017/018` |
| 11 | E2E frontend flows | 5 | `005`, `007`–`017` Patrol tests | Pending (`apps/mobile` unmerged) |
| 12 | Mocking external services | 5 | `go test ./tests/integration/crypto/...` (`fake.go`) | Ready |
| 13 | Database design | 5 | `docs/architecture/data-model.md`, `migrations/000001..000012` | Ready |
| 14 | Sequence diagrams | 5 | `docs/architecture/architecture.md` §7.0–§7.9 | Ready |
| 15 | PR process & code review | 5 | `.github/pull_request_template.md`, `CODEOWNERS` | Ready |
| 16 | Issue tracking | 5 | GitHub Issues `#1`–`#836` + `scripts/planning/` | Ready |
| 17 | Reliability & transactions | 5 | `unit_of_work.go`, `tx_retry.go`, `concurrency_test.go` | Ready |
| 18 | Dockerization | 4 | Dockerfiles (`core-api`, `core-worker`, `ai`) | Partial (`002` ready; `admin-web` `018` pending) |
| 19 | Docker Compose | 4 | `deploy/compose/` | Partial |
| 20 | Branching strategy | 4 | `AGENTS.md`, `docs/guidelines/git-workflow.md` | Ready |
| 21 | Project structure | 4 | `go test ./tests/archtest/...` | Ready |
| 22 | Nginx reverse proxy | 3 | `002` / `018` Nginx config | Partial |
| 23 | Domain & HTTPS | 3 | `019` | Pending (`019` Mahziar) |
| 24 | Env vars & secrets | 3 | `deploy/compose/.env.example`, `.gitignore` | Ready |
| 25 | Automated CI tests | 3 | `.github/workflows/ci.yml` | Ready |
| 26 | Structured logging | 3 | `middleware/access_log.go` | Ready |
| 27 | Sentry error tracking | 3 | `internal/infrastructure/sentry/` | Partial (back ready; mobile pending) |
| 28 | Health/readiness endpoints | 3 | `/health`, `/ready`, `/live` | Ready |
| 29 | Token security | 3 | `005` (`jwt/issuer.go`) + `018` (`admin_auth_controller.go`) | Partial (`018` ready; `005` pending) |
| 30 | Password & sensitive data | 3 | `docs/security/data-protection.md`, `test_backup_shred.sh`, Argon2id | Ready |
| 31 | Input validation & SQLi | 3 | `Receive[T]`, `allowlist.go`, GORM parameterized queries | Ready |
| 32 | Conventional commits | 3 | `git log --oneline -n 20` | Ready |
| 33 | UFW firewall | 2 | `019` | Pending (`019` Mahziar) |
| 34 | HTTPS enforcement | 2 | `019` | Pending (`019` Mahziar) |
| 35 | CORS policy | 2 | `002` / `018` | Partial |
| 36 | Kubernetes | 15 | `019` | Pending (`019` Mahziar) |
| 37 | Prometheus & Grafana | 8 | `deploy/compose/observability/` + `019` | Partial (metrics/profile ready; k3s `019` pending) |
| 38 | DB backup cron | 4 | `019` | Pending (`019` Mahziar) |
| 39 | Multi-stage Dockerfile | 4 | `002` + `scripts/ci/check-image-size.sh` | Ready |
| 40 | Loki / ELK | 4 | `019` | Pending (`019` Mahziar) |
| 41 | OWASP ZAP scan | 3 | `docs/security/zap/` + `019` | Partial |
| 42 | Restart policies | 2 | `deploy/compose/` | Ready |
| 43 | Dependency vuln scan | 2 | `.github/workflows/` (`govulncheck`, `pip-audit`) | Ready |
| 44 | Backend perf optimization | 15 | `catalog_cache.go`, `summary_cache.go`, `gzip.go`, `000012_perf_indexes` | Ready |
| 45 | Design patterns | 10 | `docs/architecture/design-patterns.md` | Ready |
| 46 | Baseline benchmark | 8 | `docs/performance/baseline.md`, `perf/env/compose.perf.yaml` | Ready |
| 47 | RabbitMQ async | 8 | `outbox/relay.go`, `rabbitmq/`, `template_proposed_consumer.go` | Ready (core + AI) |
| 48 | Load testing (k6) | 5 | `perf/k6/scenarios/api_load.js`, `perf/k6/seed/seed.py` | Ready |
| 49 | NFR documentation | 5 | `docs/architecture/nfr.md` | Ready |
| 50 | Performance report | 5 | `docs/performance/report.md`, `perf/report/build.py` | Ready |
| 51 | API metrics monitoring | 4 | `:9090/metrics`, `observability.Registry`, `docs/ops/observability.md` | Ready (API metrics); Grafana `019` pending |
| 52 | Coverage reporting | 3 | `services/core/scripts/coverage-gate.sh`, `make -C services/ai test` | Partial (Go and AI ready; `CODECOV_TOKEN` is missing) |
| 53 | Test documentation | 3 | `docs/testing/strategy.md` | Ready |
| 54 | Release tags & semver | 3 | `.github/workflows/` | Partial |
| 55 | Rate limiting | 3 | `crypto_controller.go`, `admin_auth_controller.go`, `spaces`, `sync` | Partial (`005` Redis limiter pending) |
| 56 | Secure HTTP headers | 2 | `002` / `018` / `019` | Partial |
| 57 | Error handling (RFC 7807) | 2 | `controllers.RenderProblem`, `middleware/recovery.go` | Ready |
| 58 | DB access restriction | 2 | `scripts/db/bootstrap.sql`, `schema_isolation_test.go` | Ready |
| 59 | RAG in product | 10 | `services/ai/src/smartfinance_ai/knowledge/` | Partial (the cascade uses it; no endpoint for questions in `core-api` yet) |
| 60 | Semantic search | 8 | `services/ai` `InterpretLedgerQuery` | Partial (live in the ledger; the app ignores dates and merchant results) |
| 61 | AI-powered feature | 8 | `services/ai` 4-level cascade + `018` template induction | Ready; explained and measured in `docs/ai/cascade.md` |
| 62 | CAPTCHA | 3 | `005` | Pending (`005` Amirhossein) |
