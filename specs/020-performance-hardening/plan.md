# Implementation Plan: Performance Baseline, Load Testing, Optimization & NFRs

**Branch**: `020-performance-hardening` (`sprint5/perf/*`, `sprint5/docs/nfr-and-patterns`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Instrument core-api/worker (Prometheus client_golang middleware with route templates) and fill AI metric gaps; build a k6 suite with synthetic seeders and a reproducible reference environment; record and tag the baseline; profile (pprof, EXPLAIN ANALYZE, pool metrics); land targeted optimizations (Redis cache-aside + ETag for catalog, summary cache, singleflight, N+1 removal, indexes, pool/timeouts/gzip tuning), each measured; write the performance report, NFR doc, and design-patterns doc.

## Technical Context

Go 1.24 (`prometheus/client_golang`, `net/http/pprof` on internal port, `golang.org/x/sync/singleflight`, `benchstat`), Python 3.12 (`prometheus_client`), k6 (JS scenarios, `xk6-dashboard` optional), Postgres `pg_stat_statements` · Testing: metric label tests, query-count tests, cache-invalidation tests, benchmarks · Constraints: no behaviour change; rate-limit semantics preserved.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[back]`, `[ai]`, `[devops]` tasks split |
| Art. II §2 | PASS | No contract change; `ETag`/`If-None-Match`/`304` on catalog GETs already sealed by 006 |
| Art. VI | PASS | Each optimization guarded by tests and measured |
| INV-9 | PASS | Metrics carry no user identifiers |

## Project Structure

```text
services/core/internal/presentation/middleware/metrics.go
services/core/internal/infrastructure/observability/{metrics.go,pprof.go}
services/core/internal/infrastructure/cache/{redis_cache.go,singleflight.go}
services/core/internal/usecase/catalog/cached_*.go
services/core/tests/querycount/*_test.go
services/core/**/bench_test.go
perf/k6/{lib/,scenarios/,seed/,thresholds.js}
perf/env/{compose.perf.yaml,reference-machine.md}
deploy/compose/observability/{prometheus.yml,grafana/}
docs/performance/{baseline.md,report.md,results/<sha>/}
docs/architecture/{nfr.md,design-patterns.md}
```

## Complexity Tracking

None.
