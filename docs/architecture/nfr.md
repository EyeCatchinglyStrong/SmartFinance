# Non-Functional Requirements (NFR) & Evidence

| NFR | Target | Evidence / Mechanism |
|---|---|---|
| Catalog GET p95 latency | < 50 ms (304/cached) | [catalog_cache.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache/catalog_cache.go), [catalog_cache_test.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache/catalog_cache_test.go) |
| Dashboard summary p95 latency | < 80 ms | [summary_cache.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache/summary_cache.go) |
| Payload compression | Gzip for JSON > 1 KB | [gzip.go](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware/gzip.go) |
| Query efficiency | Zero N+1, indexed scans | [000012_perf_indexes.up.sql](file:///home/antigravity/EyeCatchinglyStrong/SmartFinance/services/core/migrations/000012_perf_indexes.up.sql) |
| Core unit/arch/race suite | 100% pass (`go test -race`) | `make core-test` |
