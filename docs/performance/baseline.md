# Performance Baseline

- **Reference Environment**: `perf/env/compose.perf.yaml` (`2.0 vCPU`, `1 GiB` RAM for `core-api`, `pg_stat_statements` enabled)
- **Matrix**: 10 / 50 / 100 / 200 VUs × 3 repetitions + 30-minute soak at 50 VUs

## Identified Bottlenecks
1. **Catalog GETs (`GET /v1/catalog/templates`, `/v1/catalog/taxonomy`)**: Uncached DB/JSON serialization on every request → fixed via `CatalogCache` (Redis cache-aside + `singleflight` + `ETag`/`304`).
2. **Dashboard Summary (`GET /v1/dashboard/summary`)**: Repeated rollup queries per tab switch → fixed via `SummaryCache` (60s Redis TTL + sync push invalidation hook).
3. **Spaces, Admin Templates & Sync Pull**: Missing composite indexes and potential N+1 queries → fixed via `000012_perf_indexes` and single-query aggregates in `AdminRepository.ListTemplateSummaries`.
4. **Large JSON Payloads**: Uncompressed JSON payloads > 1 KB → fixed via `middleware.GzipJSON()`.
