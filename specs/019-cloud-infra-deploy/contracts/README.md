# Contracts: Cloud Infra & Deploy (019)

No REST/gRPC changes. Operational interfaces:

| Interface | Consumers |
|---|---|
| `deploy/inventory/production.env` keys: `VPS_IP`, `DOMAIN`, `ACME_EMAIL`, `DEPLOY_SSH_PUBKEYS`, `ALERT_WEBHOOK_URL` (secret) | provision + edge scripts |
| `sf-deploy deploy <staging|production> <semver>` / `rollback <env> <revision>` | `deploy.yml`, `rollback.yml` |
| Chart values: `image.tag`, `replicas.*`, `resources.*`, `ingress.hosts.*`, `secrets.*` (file mounts) | all environments |
| Metrics names consumed by dashboards: `http_server_request_duration_seconds` (histogram, labels `route`, `method`, `status`), `http_server_requests_total`, `outbox_pending`, `outbox_lag_seconds`, `rabbitmq_queue_messages{queue}`, AI `classify_latency_seconds`, `llm_cost_usd_cents_total` | 020 instrumentation, 007 AI metrics |
