---

description: "Task list for 020-performance-hardening"
---

# Tasks: Performance Baseline, Load Testing, Optimization & NFRs

**Input**: `specs/020-performance-hardening/`. Contract change: catalog GETs gain `ETag`/`If-None-Match`/`304` (additive).

**Prerequisites**: 001/002 Compose stack, 005 auth (device tokens), 006 catalog, 007 classify + fake LLM, 010 crypto fakes; 013/016 endpoints added to the suite when merged; 019 consumes the metrics.

**Tests**: Required (metric label tests, query-count tests, cache tests, benchmarks).

**Sprint**: 5 (T001–T003 may start in Sprint 4 so 019 dashboards and the baseline are ready early). Branches `sprint5/perf/<area>` from fresh `main`.

## Design Gate

Not applicable — no user-facing screens.

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: User Story 1 - Metrics (Priority: P1) 🎯 MVP

- [x] T001 [P] [back] Write `docs/architecture/nfr.md` first draft from architecture §5 QA-1…QA-8: targets for performance, availability, scalability, security/privacy, reliability/fault tolerance, each with measurement method and evidence location (finalized in T020) (rubric #49)
- [x] T002 [P] [back] Write tests (route template labels, no raw IDs, `unmatched` fallback, status classes), then implement `presentation/middleware/metrics.go` and `infrastructure/observability/metrics.go` (HTTP, DB pool, Redis, outbox pending/lag, gRPC client) on an internal `:9090` listener with optional pprof (FR-001, SC-005, research R1)
- [x] T003 [back] Wire metrics into core-api and core-worker composition roots, add a cardinality test that runs the API test suite and asserts every `route` label value is a template, and document the metric list in `docs/ops/observability.md` (FR-001, rubric #51; consumed by 019 T019)
- [x] T004 [P] [ai] Fill AI metric gaps on `:9100` (classify latency histogram per level, LLM calls/cost counters in integer cents, consumer lag, PII gate hits) with tests (FR-002)
- [x] T005 [P] [devops] Add a Compose observability profile (`deploy/compose/observability/`: Prometheus scraping internal ports, Grafana with the 019 API dashboard JSON) via `make dev-up PROFILE=obs`

---

## Phase 2: User Story 2 - Baseline and load tests (Priority: P1)

- [x] T006 [devops] Create the reference environment `perf/env/compose.perf.yaml` (CPU/memory limits, fake LLM 400 ms, fake crypto 150 ms, `RATE_LIMIT_PROFILE=perf`, `pg_stat_statements`) and `perf/env/reference-machine.md` (research R2)
- [x] T007 [devops] Write seeders `perf/k6/seed/` (1,000 devices with pre-minted tokens via a perf-only CLI subcommand, 200 users × 2,000 replica rows, 50 spaces × 2,000 expenses; synthetic only) and k6 scenarios for catalog templates, taxonomy, classify, crypto balances (+ sync push, dashboard summary, spaces detail behind feature flags until 013/016 merge) with thresholds from the NFRs; `make perf-seed`, `make perf-run VUS=…` (FR-010, rubric #48, research R3)
- [x] T008 [devops] Run the baseline at 10/50/100/200 VUs × 3 repetitions + 30-min soak at 50 VUs on the reference environment; store results under `docs/performance/results/<sha>/`, capture CPU/RAM from Prometheus, write `docs/performance/baseline.md` (p50/p95/p99, RPS, errors, resources, charts) and tag the commit `perf-baseline` (FR-011, rubric #46, SC-001)
- [x] T009 [P] [back] Write a conformance test that the catalog GETs honour the already-sealed `ETag` / `If-None-Match` / `304` contract (006); record current behaviour in `baseline.md` (no contract change)
- [x] T010 [back] Profile under 100 VUs: pprof CPU/heap per endpoint, `pg_stat_statements` top-10, `EXPLAIN (ANALYZE, BUFFERS)` of the slowest queries, pool wait metrics; write the bottleneck list into `baseline.md` (rubric #48 bottlenecks, research R7)

---

## Phase 3: User Story 3 - Optimize (Priority: P1)

Each task lands as its own PR with before/after numbers from `make perf-compare` in the description (FR-020).

- [x] T011 [US3] [back] Write tests (hit, miss, version bump on publish deletes keys, 304 on matching `If-None-Match`, singleflight collapses 100 concurrent misses into 1 load), then implement Redis cache-aside + ETag for `GET /v1/catalog/templates` and `/v1/catalog/taxonomy` (`infrastructure/cache/`, research R4) (rubric #44, SC-003)
- [x] T012 [US3] [back] Write query-count tests, then remove N+1 in spaces detail, admin templates, and sync pull (joined aggregates/preloads) (FR-021, research R6)
- [x] T013 [US3] [back] Add indexes found in T010 as separate migrations with EXPLAIN before/after recorded in the report
- [x] T014 [P] [US3] [back] Write tests (TTL, invalidation in the push after-commit hook), then add the 60 s Redis cache for `GET /v1/dashboard/summary` (research R5)
- [x] T015 [P] [US3] [back] Server tuning with evidence: pgx pool sizing, HTTP timeouts, gzip for JSON > 1 KB, `automaxprocs`, `GOMEMLIMIT` (research R8)
- [x] T016 [P] [US3] [ai] Profile the AI service under the T008 k6 suite (py-spy flame graphs, per-level latency from T004 metrics) and optimize its hot path (e.g. embedding batching, connection reuse to pgvector, HNSW `ef_search` tuning) with before/after latency; does not wait for core profiling (T010)
- [x] T017 [P] [back] Go micro-benchmarks (`testing.B`) for `kernel/money.Allocate`, LWW compare, skeleton PII gate, large JSON encoding; `benchstat` before/after in the report (FR-031)

---

## Phase 4: User Story 4 - Report and documentation (Priority: P2)

- [x] T018 [devops] Implement `perf/report/build.py` (uv, matplotlib) producing comparison charts and tables between two SHAs; `make perf-compare A=… B=…` (research R9)
- [x] T019 [back] Run the after-suite (same matrix as T008) and write `docs/performance/report.md`: per-endpoint before/after, response time vs load charts, resource usage, bottlenecks fixed, remaining risks, NFR pass/fail table; confirmation run on staging (019) (rubric #50, SC-002–SC-004)
- [x] T020 [back] Finalize `docs/architecture/nfr.md` with measured values and links to evidence (rubric #49, SC-004)
- [x] T021 [P] [back] Write `docs/architecture/design-patterns.md`: Repository + Repository Factory, Unit of Work, Transactional Outbox, Strategy (OTP/crypto/LLM providers), Chain of Responsibility (cascade), Adapter (ports), Circuit Breaker/timeouts, Singleflight, Cache-aside — problem, where (file links), why, trade-offs (rubric #45)
- [x] T022 [P] [back] Update `README.md` links and `specs/RUBRIC-COVERAGE.md` rows #44, #45, #46, #48, #49, #50, #51 with evidence

---

## Dependencies & Execution Order

```text
Docs:    T001 (any time)
Metrics: T002 → T003 ; T004 (AI, independent) ; T005 (any time)
Load:    T006 → T007 → T008 (tag perf-baseline) → T009–T010 → T011–T015, T017 (parallel PRs)
AI perf: T016 after T008 (profiles the AI service itself; does not wait for T010)
Report:  T018 (any time) ; T019 after T011–T017 → T020–T022
```

No optimization PR (T011–T016) merges before T008's baseline is committed and tagged.

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| Endpoints from 007, 010, 013, 016 in the k6 suite | several | Scenarios behind feature flags; run what exists, add the rest as features merge (T007 already says so). |
| Staging for the confirmation run (T019) | 019 devops | The reference environment is local Compose; staging is a confirmation only. |

## Notes

- Issue export labels: per tag + `feature:020-performance-hardening`; milestone `020 performance-hardening`.
- All load-test data is synthetic; staging runs never touch production.

> **T016 as built.** The k6 suite has no scenario for Classify, and it would only see core-api. So `perf/ai/load.py` plays the users against `ai-api` itself, with a fake LLM and synthetic merchants, and measures the old and the new code the same way. It also samples the threads from inside the process, because `py-spy` needs root on a Mac. Embedding batching and `ef_search` were looked at and left alone. Numbers and reasons: [`docs/performance/ai-service.md`](../../docs/performance/ai-service.md).
