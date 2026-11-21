# SmartFinance Non-Functional Requirements (NFR)

> **Status**: First draft (020/T001). Measured baseline and post-optimization values will be populated in `020/T020` after running `perf/k6/` against `perf/env/compose.perf.yaml`.
> **Source**: Derived from [`docs/architecture/architecture.md`](architecture.md) QA-1–QA-10 and [`specs/020-performance-hardening/spec.md`](../../specs/020-performance-hardening/spec.md).

---

## 1. Performance (QA-7)

| ID | Requirement | Target | Measurement Method | Evidence Location |
|---|---|---|---|---|
| NFR-PERF-01 | Dashboard monthly summary (`GET /v1/dashboard/summary`) | p95 < 300 ms at 100k MAU equivalent load | `k6` load suite (`perf/k6/`) + `http_request_duration_seconds` on `:9090/metrics` | `docs/performance/baseline.md`, `docs/performance/report.md` (T020) |
| NFR-PERF-02 | Interactive SMS classification (`POST /v1/classify`) | p95 < 1.5 s end-to-end | `k6` load suite with fake LLM (400 ms) + `grpc_client_duration_seconds` | `docs/performance/baseline.md`, `docs/performance/report.md` (T020) |
| NFR-PERF-03 | Catalog conditional GET (`GET /v1/catalog/templates`, `taxonomy`) | 304 Not Modified on matching `If-None-Match` (< 20 ms p95) | `k6` + conformance test (`020/T009`) | `services/core/internal/presentation/controllers/v1/`, `docs/performance/report.md` |
| NFR-PERF-04 | Shared spaces detail & sync pull (`GET /v1/spaces/{id}`, `/v1/sync/pull`) | Bounded query count (no N+1) | GORM query-counter test (`020/T012`) + `EXPLAIN (ANALYZE, BUFFERS)` | `docs/performance/report.md` (T012, T013) |
| NFR-PERF-05 | Sustained soak stability | Zero OOM / goroutine leak over 30 min at 50 VUs | `k6` 30-min soak + Prometheus `db_pool_*`, `pprof` heap | `docs/performance/baseline.md` (T008) |

---

## 2. Availability & Deployability (QA-6, QA-9)

| ID | Requirement | Target | Measurement Method | Evidence Location |
|---|---|---|---|---|
| NFR-AVAIL-01 | Graceful degradation during LLM provider outage | Circuit breaker opens ≤ 30 s; classify RPC error rate < 1 % | Chaos/fault-injection test against `ai-api` + `grpc_client_requests_total` | `services/ai/`, `docs/ops/observability.md` |
| NFR-AVAIL-02 | Readiness & rolling pod replacement (`core-api`) | New pod `/readyz` healthy ≤ 30 s; zero failed requests beyond in-flight | `GET /readyz` + Kubernetes termination grace / graceful `srv.Shutdown` | `services/core/cmd/api/main.go`, `services/core/internal/presentation/controllers/` |
| NFR-AVAIL-03 | Worker liveness & drain | Outbox relay drains cleanly on `SIGTERM` (≤ 10 s) | `worker healthcheck` heartbeat + `cmd/worker/main.go` shutdown path | `services/core/cmd/worker/main.go` |

---

## 3. Scalability (QA-7)

| ID | Requirement | Target | Measurement Method | Evidence Location |
|---|---|---|---|---|
| NFR-SCAL-01 | Reference concurrency envelope | Stable throughput at 10 / 50 / 100 / 200 VUs on constrained reference stack (`core-api`: 1 CPU / 512 MiB, Postgres: 2 CPU / 2 GiB) | `perf/env/compose.perf.yaml` + `make perf-run VUS=…` | `perf/env/reference-machine.md`, `docs/performance/report.md` |
| NFR-SCAL-02 | Metrics cardinality bound | Zero unbounded labels (only Gin `c.FullPath()` templates or `unmatched`, and `2xx`–`5xx` `status_class`) | Automated route cardinality test (`metrics_cardinality_test.go`) | `services/core/internal/presentation/routes/metrics_cardinality_test.go` |
| NFR-SCAL-03 | Connection pool & runtime tuning | `max_conns = 4 × CPU`, `GOMAXPROCS` cgroup-aware, `GOMEMLIMIT` 80 % of container limit | `db_pool_*` gauges + `pprof` CPU/heap profiles | `docs/performance/report.md` (T015) |

---

## 4. Security & Privacy (QA-1, QA-8, INV-1, INV-2, INV-8, INV-9)

| ID | Requirement | Target | Measurement Method | Evidence Location |
|---|---|---|---|---|
| NFR-SEC-01 | Zero PII in server storage, logs, Sentry, and LLM calls (QA-1) | **0** Luhn card numbers, IBANs (`IR`+24 digits), phone numbers, or raw SMS bodies | Automated PII scanner + `redaction_test.go` + `sentry_test.go` | `services/core/internal/infrastructure/crypto/redact_test.go`, `sentry_test.go` |
| NFR-SEC-02 | Account deletion & crypto-shredding SLA (QA-8) | Local key destroyed immediately; server rows purged ≤ 24 h; backup free-text unreadable immediately (`pg_dump --exclude-table=core.user_keys`), all traces ≤ 7 days | `scripts/db/test_backup_shred.sh` CI job + integration tests | `docs/security/data-protection.md`, `scripts/db/test_backup_shred.sh` |
| NFR-SEC-03 | Request body & proxy hardening | 1 MiB `MaxBytesReader` (RFC 7807 `413`), `SetTrustedProxies(nil)`, strict `json.Decoder` | `routes_test.go`, `receive_test.go` | `services/core/internal/presentation/routes/routes_test.go` |
| NFR-SEC-04 | Read-only crypto & admin isolation (INV-8, INV-9) | Zero private keys/seed phrases accepted; zero per-user financial content on `/admin/v1/*` | Address validator tests + INV-9 contract scan | `services/core/internal/infrastructure/crypto/address/` |

---

## 5. Reliability & Fault Tolerance (QA-3, QA-4, QA-5, QA-10)

| ID | Requirement | Target | Measurement Method | Evidence Location |
|---|---|---|---|---|
| NFR-REL-01 | Durable message & event delivery (QA-3) | **0** lost messages in 1,000-message soak; transactional outbox + RabbitMQ DLQ | Outbox relay unit tests + RabbitMQ broker integration test | `services/core/internal/infrastructure/outbox/`, `rabbitmq/` |
| NFR-REL-02 | Transaction isolation & concurrency safety (rubric #17) | Zero lost updates on sync push and settlement confirmation (`REPEATABLE READ` + `RunInTx` retry `40001`/`40P01` ≤ 3 times) | `tx_retry_test.go` + `concurrency_test.go` (1,000 parallel iterations) | `services/core/internal/infrastructure/persistence/tx_retry.go`, `docs/architecture/backend-architecture.md` §6.5 |
| NFR-REL-03 | Classification quality & cost guardrails (QA-4, QA-5, QA-10) | Accuracy ≥ 90 %; auto-accepted precision ≥ 97 %; LLM call rate ≤ 10 %; cost ≤ \$0.01/onboarding | CI eval harness (`evals/`) + daily budget breaker | `services/ai/` eval reports |
