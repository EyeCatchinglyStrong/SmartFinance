# Data Model: 020

No schema changes beyond indexes found by profiling (each added by its own migration with EXPLAIN evidence). Redis keys: `catalog:templates:v{n}:{since}`, `catalog:taxonomy:v{n}`, `dashboard:summary:{user_id}:{ym}` (60 s). Postgres extension `pg_stat_statements` enabled in the perf environment and staging only.
