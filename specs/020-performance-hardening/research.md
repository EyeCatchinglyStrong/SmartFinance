# Research: Performance (020)

- **R1 Metrics middleware**: Gin middleware using `c.FullPath()` (route template) as the `route` label; empty path → `unmatched`. Histogram buckets `[.005,.01,.025,.05,.1,.25,.5,1,2.5,5,10]`. Served on `:9090/metrics` (internal, not exposed by Nginx or Ingress). pprof on the same internal port behind `PPROF_ENABLED`.
- **R2 Reference environment**: `perf/env/compose.perf.yaml` overlays the dev stack with `cpus`/`mem_limit` per service (core-api 1 CPU/512 MiB, Postgres 2 CPU/2 GiB…), fake LLM fixed 400 ms, fake crypto providers 150 ms, `RATE_LIMIT_PROFILE=perf`. Machine profile written in `reference-machine.md`; k6 runs on the same host with `--cpus` reserved.
- **R3 Seed data**: SQL/Go seeders generating 1,000 devices, 200 users with 2,000 replica transactions each, 50 spaces with 2,000 expenses, bundle v42 with 18 templates — all synthetic. Device tokens pre-minted by a perf-only CLI subcommand using the dev signing key.
- **R4 Catalog caching**: cache-aside in Redis with key `catalog:templates:v{version}:{since}` and `catalog:taxonomy:v{version}`; `ETag` = bundle SHA-256 / taxonomy version; `If-None-Match` → 304 without body. Publish (006/018) deletes keys and bumps version; singleflight per key on miss.
- **R5 Summary cache**: `dashboard:summary:{user}:{ym}` 60 s TTL, deleted in the sync push transaction's after-commit hook.
- **R6 N+1 candidates**: spaces detail (members + balances + shares), admin templates (stats per template), sync pull UNION view; fix with joined aggregates/preloads; guard with a `gorm` callback counting queries per request in tests.
- **R7 Indexes**: use `pg_stat_statements` top-10 by total time during the 100-VU run; `EXPLAIN (ANALYZE, BUFFERS)` before/after recorded.
- **R8 Server tuning**: pgx pool `max_conns` = 4 × CPU, `ReadHeaderTimeout` 5 s, `WriteTimeout` per route group, gzip for JSON > 1 KB (`gin-contrib/gzip`), `GOMAXPROCS` from cgroup (`automaxprocs`), `GOMEMLIMIT` 80% of limit.
- **R9 Reporting**: k6 `--summary-export` + `handleSummary` → JSON/CSV; a small Python script (`perf/report/build.py`, run with `uv`) renders charts (matplotlib PNG) and Markdown tables comparing two SHAs.
