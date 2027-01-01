# Contracts: Performance (020)

| Contract | Change | Status |
|---|---|---|
| `GET /v1/catalog/templates`, `GET /v1/catalog/taxonomy` | None: `If-None-Match`, `ETag`, `304` are already sealed by 006; 020 implements the caching behind them | conformance test T009 |
| Metric names/labels | listed in `specs/019-cloud-infra-deploy/contracts/README.md` | shared with 019 dashboards |
| Internal ports | core-api/core-worker `:9090` (`/metrics`, `/debug/pprof` when enabled); ai-api/ai-worker `:9100` (`SF_AI_METRICS_PORT`) | not exposed by Nginx/Ingress |
