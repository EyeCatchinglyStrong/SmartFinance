# Feature Specification: Cloud Infrastructure, Deployment & Observability

**Feature Branch**: `019-cloud-infra-deploy` (implementation on `sprint5/chore/vps-k8s-deploy`, may split into `sprint5/chore/vps-provisioning`, `sprint5/chore/helm-charts`, `sprint5/chore/cd-deploy`, `sprint5/chore/observability-stack`, `sprint5/chore/db-backups`)

**Created**: 2026-11-15

**Status**: Draft

**Input**: Rubric items deferred on 2026-11-06 (`specs/RUBRIC-COVERAGE.md`): #5 VPS provisioning, #6 deploy + rollback, #23 domain & HTTPS, #33 UFW, #34 HTTPS enforcement, #36 Kubernetes, #37 Prometheus & Grafana, #38 DB backup cron, #40 Loki, plus the dashboard/alert half of #51. Architecture §12 (environments, K8s topology, CI/CD), §13 observability, Q7 (k3s on a VM). Roadmap §7: Sprint 5. Planning decision (2026-11-15): include these as a spec-kit feature now.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: Not applicable — no product UI. Grafana dashboards are operator tooling, not user-facing screens.
- **Human designer approval**: Not applicable.

## Context

Everything runs locally in Compose today, and CI builds and publishes images but deploys nowhere. The course demo and roughly 70 rubric points need a real server: a hardened Linux VPS with a domain and HTTPS, a Kubernetes cluster running the services with ≥ 2 backend replicas, automatic deploy with rollback, metrics, dashboards, alerts, centralized logs, and restorable database backups.

## Clarifications

### Session 2026-11-15

- Q: Which hosting shape? → A: One VPS (Ubuntu 24.04 LTS, ≥ 4 vCPU, 8 GB RAM, 80 GB SSD) running **k3s** single-node (architecture Q7). Docker Engine + Compose and Git are also installed (rubric #5) and used for the backup/restore drill and ad-hoc ops. A second node can join later without chart changes.
- Q: Who provides the VPS and domain? → A: The team (human). Tasks take `VPS_IP`, `DOMAIN`, and the SSH public keys as inputs from `deploy/inventory/production.env` (git-ignored; `.example` committed). Provisioning tasks are blocked until these exist (`agent:needs-human`).
- Q: How is TLS done? → A: Host-level Nginx terminates TLS on 80/443 with Let's Encrypt certificates from **certbot** (renewal via a crontab entry, rubric #23) and proxies to the k3s ingress-nginx controller bound to `127.0.0.1:8443`/`8080` only. HTTP → HTTPS 301; HSTS (`max-age=31536000`) after the first successful renewal test. Hosts: `api.${DOMAIN}`, `admin.${DOMAIN}`, `grafana.${DOMAIN}`.
- Q: Firewall? → A: UFW default deny incoming; allow 22/tcp (rate-limited), 80/tcp, 443/tcp. k3s API (6443), NodePorts, Postgres, Redis, RabbitMQ, and app ports stay closed; verified from outside with `nmap` and `ufw status verbose` output committed to docs.
- Q: What runs in the cluster? → A: Namespace `smartfinance`: core-api (2 replicas, PDB minAvailable 1), core-worker (1), ai-api (2), ai-worker (1), admin-web (2), a pre-upgrade migrations Job, Postgres 16 + pgvector (StatefulSet + PVC), Redis 7, RabbitMQ 3.13 (StatefulSets + PVCs). Namespace `observability`: kube-prometheus-stack (Prometheus, Alertmanager, Grafana, node-exporter, kube-state-metrics), Loki (single-binary, filesystem PVC), Grafana Alloy (log collector; Promtail is end-of-life). Bitnami charts are not used (licensing change); data stores are plain manifests in our chart.
- Q: Secrets? → A: SOPS-encrypted (age) values files in `deploy/helm/secrets/*.enc.yaml`; the age private key lives only on the VPS and in the `production` GitHub environment. KEK, catalog signing key, JWT keys, provider tokens are mounted as files.
- Q: How does CI deploy? → A: On `main` after images publish: SSH (deploy user, forced command allow-list) to the VPS and run `helm secrets upgrade --install --atomic --timeout 10m` for **staging** (namespace `smartfinance-staging`, 1 replica each), run smoke tests, then **production** behind the GitHub `production` environment with a required reviewer. `--atomic` rolls back automatically on failed rollout; a manual `rollback` workflow runs `helm rollback <rev>`. Every step is visible in GitHub Actions and Environments (rubric #6).
- Q: Backups? → A: Host crontab at 02:30 Asia/Tehran runs `scripts/ops/backup-postgres.sh`: `pg_dump -Fc --exclude-table=core.user_keys` per schema via `kubectl exec`, encrypted with `age`, written to `/var/backups/smartfinance/` (outside the DB container and volume), 7-day retention (≥ 3 kept), plus a separate daily key backup of `core.user_keys` encrypted to the KEK holder with 1-day retention (017 research R2). Optional off-site copy to S3-compatible storage. A restore script and a documented drill.
- Q: Alerts go where? → A: Alertmanager → a Telegram (or Bale) bot webhook configured by secret; email as fallback. Rules: API 5xx rate > 2% for 5 min, p95 > 500 ms for 10 min, any DLQ message, outbox lag > 60 s, pod restarts > 3/15 min, disk > 85%, certificate < 14 days, last backup older than 26 h.
- Q: Mobile app endpoint? → A: Release builds use `https://api.${DOMAIN}` via a build flavor; staging flavor uses the staging host. No direct AI host exists (INV-4).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Hardened server with domain and HTTPS (Priority: P1)

**Independent Test**: From outside: `nmap -Pn VPS_IP` shows only 22/80/443; `curl -I http://api.${DOMAIN}` → 301 to https; `curl https://api.${DOMAIN}/live` → 200 with a valid Let's Encrypt chain; `ssh root@VPS_IP` and password SSH both refused.

**Acceptance Scenarios**:

1. **Given** a fresh VPS, **When** `scripts/ops/provision.sh` (idempotent) runs, **Then** packages are updated, timezone is Asia/Tehran, a non-root sudo `deploy` user exists, root login and password auth are disabled, unattended security upgrades, fail2ban, Docker + Compose, Git, and k3s are installed.
2. **Given** UFW, **Then** only 22/80/443 are reachable; database and backend ports are not.
3. **Given** certbot, **Then** certificates for the three hosts are valid, `certbot renew --dry-run` passes from the crontab entry, and expiry dates are visible in docs and a Grafana panel.
4. **Given** cookies set by the API (admin refresh), **Then** they carry `Secure`.

---

### User Story 2 - Services on Kubernetes (Priority: P1)

**Acceptance Scenarios**:

1. **Given** the Helm chart, **Then** Deployments + Services exist for core-api, core-worker, ai-api, ai-worker, admin-web; Ingress routes `api.` → core-api (via `/`), `admin.` → admin-web (and `/api/admin/v1` → core-api).
2. **Given** core-api, **Then** ≥ 2 replicas run on separate pods; killing one keeps `/ready` 200 through the ingress.
3. **Given** a crashing container, **Then** Kubernetes restarts it (liveness `/live`, readiness `/ready`).
4. **Given** NetworkPolicies, **Then** only app pods reach Postgres/Redis/RabbitMQ, ai pods are not reachable from the ingress (INV-4), and core and ai use their own DB roles (INV-5).
5. **Given** `deploy/README.md`, **Then** a teammate can deploy from scratch by following it.

---

### User Story 3 - Automatic deploy with rollback (Priority: P1)

**Acceptance Scenarios**:

1. **Given** a merge to `main`, **Then** images are built and tested (002), staging deploys automatically, smoke tests pass, and production waits for approval.
2. **Given** a release whose pods fail readiness, **Then** `--atomic` rolls back to the previous revision automatically and the workflow fails visibly.
3. **Given** the manual rollback workflow with a revision number, **Then** production returns to that revision.

---

### User Story 4 - Metrics, dashboards, alerts (Priority: P1)

**Acceptance Scenarios**:

1. **Given** Grafana, **Then** the «Node» dashboard shows live CPU, RAM, disk, network from node-exporter.
2. **Given** the «API» dashboard, **Then** request rate, p50/p95/p99 duration, and error rate per route come from core-api's Prometheus metrics (020 T003).
3. **Given** the «Async» and «AI» dashboards, **Then** queue depth, DLQ, outbox lag, AI latency and LLM cost are visible.
4. **Given** an injected 5xx burst on staging, **Then** the error-rate alert fires to the configured chat within 6 minutes.

---

### User Story 5 - Centralized logs (Priority: P2)

**Acceptance Scenarios**:

1. **Given** Grafana Explore on Loki, **Then** logs from every pod are searchable without SSH and filterable by `service`, `level`, and time.
2. **Given** a pod restart, **Then** its earlier logs are still in Loki (PVC-backed, 14-day retention).
3. **Given** any log line, **Then** masked fields stay masked (001 slog redaction; no tokens, phones, PANs).

---

### User Story 6 - Backups and restore (Priority: P1)

**Acceptance Scenarios**:

1. **Given** the crontab, **Then** at least 3 recent encrypted dumps exist in `/var/backups/smartfinance/` outside the DB volume.
2. **Given** `scripts/ops/restore-postgres.sh <file>` on a scratch namespace, **Then** the restore completes and row counts match the source snapshot; the team can do this live for the PO.
3. **Given** a backup older than 26 h, **Then** the backup-freshness alert fires.

### Edge Cases

- Single node down: the service is down (accepted for MVP; documented RTO 1 h via re-provision + restore, RPO 24 h).
- Certificate renewal fails: alert at < 14 days; manual runbook.
- Disk full from logs: Loki retention + compactor; journald capped at 1 GB.
- Migration Job fails: pre-upgrade hook fails the release; `--atomic` rolls back app pods; DB migrations are forward-compatible (expand/contract rule documented).
- GitHub runner can't reach the VPS (Iranian network filtering): deployment runs from a self-hosted runner on the VPS as fallback (documented switch).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `scripts/ops/provision.sh` MUST be idempotent and implement US1 AS1–AS2; `docs/ops/server.md` MUST list server IP, connection method, users, installed versions, and `ufw status verbose` output.
- **FR-002**: Host Nginx + certbot MUST serve the three hosts with HTTP→HTTPS redirect, HSTS, modern TLS (1.2+), and a crontab renewal entry.
- **FR-010**: `deploy/helm/smartfinance` MUST define all workloads, Services, Ingress, PDBs, resource requests/limits, probes, NetworkPolicies, a pre-upgrade migrations Job, and per-environment values (`values-staging.yaml`, `values-production.yaml`).
- **FR-011**: core-api MUST run ≥ 2 replicas in production; ai-api ≥ 2; admin-web ≥ 2.
- **FR-012**: Secrets MUST be SOPS/age-encrypted in git and decrypted only on the VPS / production environment.
- **FR-020**: `.github/workflows/deploy.yml` MUST deploy staging on `main`, run smoke tests, deploy production after approval with `--atomic`, and `rollback.yml` MUST roll back to a given revision.
- **FR-030**: kube-prometheus-stack MUST be installed with node-exporter; ServiceMonitors for core-api, core-worker, ai-api, ai-worker, RabbitMQ (prometheus plugin), Redis and Postgres exporters.
- **FR-031**: Grafana dashboards «Node», «API», «Async», «AI quality & cost», «Backups & TLS» MUST be provisioned from JSON in `deploy/observability/dashboards/`.
- **FR-032**: Alert rules per the clarification MUST be provisioned as PrometheusRules with an Alertmanager receiver from a secret.
- **FR-040**: Loki + Grafana Alloy MUST collect all pod logs with labels `namespace`, `service`, `level`, persist on a PVC, and keep 14 days.
- **FR-050**: Backup and restore scripts, crontab, retention, key-table exclusion, and a restore drill doc MUST exist; a backup-freshness metric MUST be exported (textfile collector).
- **FR-060**: The mobile app MUST have `staging` and `production` flavors with their API base URLs.
- **FR-070**: `docs/ops/runbook.md` MUST cover deploy, rollback, restore, cert renewal, and node loss.

### Key Entities

Not applicable (infrastructure).

## Success Criteria *(mandatory)*

- **SC-001**: External port scan shows only 22, 80, 443 open.
- **SC-002**: SSL Labs grade ≥ A for `api.${DOMAIN}`.
- **SC-003**: A failing release is rolled back automatically within 10 minutes with no manual step.
- **SC-004**: Killing one core-api pod causes 0 failed requests in a 60 s k6 run at 20 VUs.
- **SC-005**: Restore of the latest backup into a scratch namespace completes in < 15 minutes with matching row counts.
- **SC-006**: An injected error burst triggers an alert notification in < 6 minutes.

## Assumptions

- 002 publishes images to GHCR with semver tags; 001 exposes health endpoints and structured logs; 020 adds Prometheus metrics to core-api (dashboards here consume them); 017 defines `core.user_keys` exclusion.
- The team supplies the VPS, domain DNS records, chat webhook, and SSH keys.
