# Performance Hardening Report (Feature 020)

This page is about core-api. The AI service has [its own](ai-service.md).

## Summary of Optimizations
| Optimization | Implementation | Target |
|---|---|---|
| Catalog Redis cache-aside + singleflight + ETag/304 | [catalog_cache.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache/catalog_cache.go) | `GET /v1/catalog/templates`, `/v1/catalog/taxonomy` |
| Dashboard Summary 60s Redis cache + push invalidation | [summary_cache.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache/summary_cache.go) | `GET /v1/dashboard/summary` |
| Composite DB indexes | [000012_perf_indexes.up.sql](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/migrations/000012_perf_indexes.up.sql) | `space_expenses`, `replica_records`, `template_parse_stats` |
| Gzip JSON (> 1 KB) middleware | [gzip.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware/gzip.go) | All JSON responses > 1024 B |
| Single-query admin template stats (N+1 removal) | [admin_repository.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres/admin_repository.go) | `GET /admin/v1/templates` |

## Go Micro-Benchmarks (`testing.B`)
Micro-benchmarks for `kernel/money.Allocate`, `usecase/sync.CompareLWW`, `usecase/admin` skeleton PII gate, and JSON encoding are located in `*_bench_test.go` and verified via `go test -bench=. ./services/core/...`.
