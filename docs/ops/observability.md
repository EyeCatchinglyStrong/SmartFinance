# SmartFinance Observability & Metrics

Core comes first, the [AI service](#ai-service) after it.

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

## AI Service

`ai-api` and `ai-worker` serve `GET /metrics` on an internal port of their own,
`SF_AI_METRICS_PORT` (default `9100`, 0 turns it off). A metric stays at 0 in the role that does
not do that work.

| Metric | Type | Labels | Description |
|---|---|---|---|
| `classify_predictions_total` | Counter | `level`, `decision` | Predictions by the cascade level that answered. Shows the LLM share |
| `prediction_confidence` | Histogram | `level` | Calibrated confidence of the predictions |
| `classify_duration_seconds` | Histogram | — | Time of one `Classify` RPC |
| `cascade_level_duration_seconds` | Histogram | `level` | Time one level took for the items of one batch that got to it, failures and timeouts included |
| `cascade_level_failures_total` | Counter | `level`, `reason` | Levels skipped because they failed (`error`) or took too long (`timeout`) |
| `cascade_threshold` | Gauge | `kind` | `auto` and `suggest`, the thresholds this process decides by |
| `pii_gate_hits_total` | Counter | `stage`, `kind` | Texts that still held personal data. Anything outside `stage="voice"` and `stage="skeleton"` is a bug in a scrubber |
| `llm_calls_total` | Counter | `provider`, `outcome` | Provider calls: `success`, `failure`, or `budget_exhausted` with provider `-` |
| `llm_tokens_total` | Counter | `provider`, `kind` | Tokens, `input` and `output` |
| `llm_cost_usd_cents_total` | Counter | `provider` | Estimated spend in whole US cents, from the configured prices |
| `llm_budget_remaining_tokens` | Gauge | — | Tokens left today in this process |
| `classification_log_entries_total` | Counter | `outcome` | Rows of the call log, `written` or `dropped` |
| `dictionary_version` | Gauge | — | Dictionary version this process serves |
| `feedback_outcomes_total` | Counter | `outcome` | What came of submitted feedback |
| `worker_events_total` | Counter | `type`, `outcome` | Events handled by `ai-worker` |
| `consumer_lag_seconds` | Histogram | `type` | Age of an event when `ai-worker` got to it, from when core wrote it into its outbox. Retries are left out |
| `outbox_lag_seconds` | Gauge | — | Age of the oldest event `ai-worker` has committed but not published |
| `template_proposals_total` | Counter | `outcome` | Unknown message formats tried for a template, by what came of it |
| `runtime_config_reloads_total` | Counter | `outcome` | Changes of the runtime config file, `applied` or `rejected` |

`consumer_lag_seconds` only says something while events are handled. A worker that is down or stuck
shows up in the depth of its queue instead.

No label holds anything derived from a merchant, a request, or a user. Tests check that, and that
this table is complete.
