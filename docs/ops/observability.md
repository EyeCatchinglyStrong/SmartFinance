# SmartFinance Core Observability & Metrics

## Internal Metrics Endpoint

Both `core-api` and `core-worker` expose Prometheus text format (`0.0.4`) on an **internal** HTTP listener configured by `METRICS_ADDR` (default `:9090`), never routed through public Nginx or Ingress:

- `GET /metrics` — Prometheus exposition endpoint
- `GET /debug/pprof/*` — Go `net/http/pprof` handlers, disabled by default and enabled only when `PPROF_ENABLED=true`

## Exported Metrics

| Metric | Type | Labels | Description |
|---|---|---|---|
| `http_requests_total` | Counter | `method`, `route`, `status_class` | Total HTTP requests handled by `core-api` |
| `http_request_duration_seconds` | Histogram | `method`, `route`, `status_class` | HTTP request latency (buckets: `0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10`) |
| `db_pool_open_connections` | Gauge | — | Current open connections in the PostgreSQL pool |
| `db_pool_in_use_connections` | Gauge | — | Current in-use connections in the PostgreSQL pool |
| `db_pool_idle_connections` | Gauge | — | Current idle connections in the PostgreSQL pool |
| `redis_commands_total` | Counter | `op`, `status` | Total Redis commands executed |
| `outbox_pending_events` | Gauge | — | Pending outbox events awaiting relay |
| `outbox_lag_seconds` | Gauge | — | Age in seconds of the oldest pending outbox event |
| `grpc_client_requests_total` | Counter | `method`, `code` | Total gRPC client calls to `ai-api` |
| `grpc_client_duration_seconds` | Histogram | `method`, `code` | gRPC client call latency in seconds |

## Cardinality Rules

- `route` is always populated from Gin's `c.FullPath()` template (e.g. `/v1/spaces/:id/settlements`), never the raw request path or entity IDs.
- Unmatched routes (`404` / `405` with empty `c.FullPath()`) collapse to `route="unmatched"`.
- `status_class` collapses HTTP status codes into `2xx`, `3xx`, `4xx`, `5xx`.
