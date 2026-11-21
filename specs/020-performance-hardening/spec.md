# Feature Specification: Performance Baseline, Load Testing, Optimization & NFRs

**Feature Branch**: `020-performance-hardening` (implementation: `sprint5/perf/core-metrics-baseline` [back], `sprint5/perf/load-testing` [devops], `sprint5/perf/core-optimizations` [back], `sprint5/docs/nfr-and-patterns` [back])

**Created**: 2026-11-15

**Status**: Draft

**Input**: Rubric items deferred on 2026-11-06: #44 backend performance optimization (15), #45 design patterns (10), #46 baseline benchmark (8), #48 load testing (5), #49 NFR documentation (5), #50 performance report (5), #51 API & application metrics (instrumentation half; dashboards/alerts in 019). Architecture §5 quality attributes (QA-1…QA-8), §14 scaling. Roadmap §7: Sprint 5.

## Design Readiness *(required for user-facing work)*

- Not applicable — no user-facing UI.

## Context

The rubric rewards measured improvement: a recorded baseline before optimizing, load tests at ≥ 50 concurrent users, documented bottlenecks, targeted fixes (Redis caching, query/index work, N+1 removal), and a before/after report. It also asks for written NFRs with verification methods and a design-patterns rationale. The architecture already states quality targets; this feature turns them into measured facts.

## Clarifications

### Session 2026-11-15

- Q: Which endpoints are measured? → A: Six key endpoints: `GET /v1/catalog/templates` (hot, cacheable), `GET /v1/catalog/taxonomy`, `POST /v1/classify` (AI path, fake LLM), `POST /v1/crypto/balances` (fake providers), `POST /v1/sync/push` (500 records, 016), `GET /v1/dashboard/summary` (016), and `GET /v1/spaces/{id}` (013) when those features exist. The minimum rubric set (≥ 3) is the first four, available before Sprint 4 features land.
- Q: Where are tests run? → A: Baseline and comparisons on one **reference environment**: the Compose stack on a fixed machine profile (documented CPU/RAM, `--cpus` limits per container) so runs are comparable; a confirmation run on staging (019). External providers and the LLM are fakes with fixed latency (e.g. LLM 400 ms) so results measure our code.
- Q: What is "before"? → A: The commit tagged `perf-baseline` (after metrics instrumentation, before any optimization task). Every later run records its commit SHA.
- Q: Load profile? → A: k6 scenarios at 10, 50, 100, 200 VUs (ramping, 5 min steady each), plus a 30-min soak at 50 VUs. Device-token auth precomputed for 1,000 synthetic devices.
- Q: Targets (NFRs)? → A: From architecture QA table: catalog GET p95 < 50 ms; dashboard summary p95 < 300 ms; classify interactive p95 < 1.5 s (with fake LLM latency); crypto cached p95 < 150 ms; sync push (500) p95 < 400 ms; error rate < 0.5% at 100 VUs; core-api memory < 256 MiB per pod at 100 VUs.
- Q: How are CPU/RAM measured? → A: Prometheus (cAdvisor/kube metrics on staging; `docker stats` exporter on Compose) captured over each run and exported into the report.
- Q: Which design patterns are documented? → A: At least: Repository + Repository Factory, Unit of Work, Transactional Outbox, Strategy (OTP providers, crypto providers, LLM gateway), Chain of Responsibility (classification cascade), Adapter (ports/adapters), Circuit Breaker / timeout, Request coalescing (singleflight), Cache-aside. Each with the problem it solves here, code links, and trade-offs.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - API metrics (Priority: P1) 🎯 MVP

**Acceptance Scenarios**:

1. **Given** core-api, **Then** `/metrics` (internal port, not routed by Nginx) exposes request duration histograms and request counters by route template, method, status; DB pool, Redis, outbox, and gRPC client metrics; Go runtime metrics.
2. **Given** core-worker and the AI services, **Then** they expose their queue/consumer and latency metrics on internal ports.
3. **Given** the Compose stack, **Then** a local Prometheus + Grafana profile (`make dev-up PROFILE=obs`) shows the API dashboard from 019.

---

### User Story 2 - Baseline and load tests (Priority: P1)

**Acceptance Scenarios**:

1. **Given** `make perf-baseline`, **Then** k6 runs all scenarios on the reference environment and writes `docs/performance/results/<sha>/` (k6 JSON summary, CSV, resource usage) and the baseline report with p50/p95/p99, RPS, error rate, CPU, RAM per endpoint.
2. **Given** 50+ VUs, **Then** the report lists observed bottlenecks with evidence (pprof CPU/heap profiles, `EXPLAIN ANALYZE`, pool wait metrics).
3. **Given** runs at 10/50/100/200 VUs, **Then** a comparison chart of response time vs load is committed.

---

### User Story 3 - Optimize and prove it (Priority: P1)

**Acceptance Scenarios**:

1. **Given** catalog endpoints, **Then** responses are cached in Redis (cache-aside, versioned keys) with `ETag`/`If-None-Match` → 304, and p95 drops measurably.
2. **Given** heavy queries (spaces detail, sync pull, summary, admin templates), **Then** N+1 patterns are removed (verified by a query-count test) and missing indexes are added (EXPLAIN before/after in the report).
3. **Given** hot misses, **Then** singleflight coalesces concurrent fills; pgx pool, HTTP server timeouts, and gzip are tuned with evidence.
4. **Given** the after-run, **Then** `docs/performance/report.md` compares before/after per endpoint with charts and states which NFRs are met.

---

### User Story 4 - NFR and design-pattern documentation (Priority: P2)

**Acceptance Scenarios**:

1. **Given** `docs/architecture/nfr.md`, **Then** it defines measurable targets for performance, availability, scalability, security/privacy, reliability/fault tolerance, each with how it is measured and where the evidence is.
2. **Given** `docs/architecture/design-patterns.md`, **Then** ≥ 3 (target 9) patterns are explained with code references and rationale.

### Edge Cases

- Rate limiters would throttle load tests: the reference environment raises limits through config (`RATE_LIMIT_PROFILE=perf`), never by code changes; a separate test proves 429 behaviour still works.
- Cache staleness after a bundle publish: versioned cache keys (bundle version in key) + delete on publish; test covers publish → next GET returns new version.
- Measurement noise: each scenario runs 3 times; report median of p95s and the spread.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: core-api MUST expose Prometheus metrics (`http_server_request_duration_seconds` histogram with buckets 5 ms–10 s, `http_server_requests_total`, `db_pool_*`, `redis_*`, `outbox_pending`, `outbox_lag_seconds`, `grpc_client_*`) on an internal port; route labels MUST use templates, not raw paths (no IDs in labels).
- **FR-002**: core-worker, ai-api, ai-worker MUST expose equivalent metrics on internal ports (AI already has some from 007; fill gaps).
- **FR-010**: `perf/k6/` MUST contain scenarios, synthetic data seeders, device-token pre-generation, and `make perf-*` targets; outputs stored per commit SHA.
- **FR-011**: A `perf-baseline` git tag MUST mark the baseline commit; the baseline report MUST be committed before optimization tasks merge.
- **FR-020**: Optimizations MUST each land as a separate PR with a before/after measurement in its description.
- **FR-021**: Query-count tests MUST guard the fixed N+1 paths.
- **FR-030**: `docs/performance/report.md`, `docs/architecture/nfr.md`, `docs/architecture/design-patterns.md` MUST be written and linked from `README.md` and `specs/RUBRIC-COVERAGE.md`.
- **FR-031**: Go micro-benchmarks (`testing.B`) MUST exist for allocation, LWW comparison, skeleton PII gate, and JSON encoding of large responses, with `benchstat` comparisons in the report.

### Key Entities

Not applicable.

## Success Criteria *(mandatory)*

- **SC-001**: Baseline report committed with ≥ 4 endpoints × 4 load levels, CPU/RAM, RPS.
- **SC-002**: ≥ 50 VUs sustained for 30 min with error rate < 0.5% after optimization.
- **SC-003**: p95 of `GET /v1/catalog/templates` improves by ≥ 50% vs baseline; at least two other endpoints improve by ≥ 20%.
- **SC-004**: All NFR targets in the clarification are met or documented with a reason and follow-up.
- **SC-005**: 0 raw IDs in metric label values (cardinality test).

## Assumptions

- 001/002 Compose stack, 005 auth, 006 catalog, 007 classify with fake LLM, 010 crypto with fake providers exist; 013/016 endpoints join the suite when merged; 019 dashboards consume these metrics.
