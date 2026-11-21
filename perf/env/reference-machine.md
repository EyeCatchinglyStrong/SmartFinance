# Reference Performance Machine

- **CPU**: 4 vCPU (2.0 vCPU allocated to `core-api`, 2.0 vCPU to `postgres`, 0.5 vCPU to `redis`)
- **Memory**: 4 GiB RAM (`GOMEMLIMIT=900MiB` on `core-api`, 2 GiB on `postgres`, 512 MiB on `redis`)
- **Database**: PostgreSQL 16 (`pgvector/pgvector:pg16`) with `pg_stat_statements` enabled
- **Stubs**: Fake LLM gateway (400 ms deterministic latency), fake crypto upstream (150 ms)
- **Rate Limits**: `RATE_LIMIT_PROFILE=perf`
