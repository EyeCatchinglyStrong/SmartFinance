---

description: "Task list for 019-cloud-infra-deploy"
---

# Tasks: Cloud Infrastructure, Deployment & Observability

**Input**: `specs/019-cloud-infra-deploy/`

**Prerequisites**: 001 (health endpoints, slog JSON with redaction), 002 (Dockerfiles, GHCR publish with semver, Compose, Nginx config, bootstrap SQL), 017 (`core.user_keys` table), 020 T003 (core-api Prometheus metrics) for the API dashboard.

**Human inputs (blocking, tag `agent:needs-human`)**: VPS purchase and IP, domain + DNS A records for `api.`, `admin.`, `grafana.`, ACME email, SSH public keys, alert chat webhook, age keys for leads.

**Tests**: Required (script tests, chart tests, rule tests, staging smoke, restore drill).

**Sprint**: 5. Branches `sprint5/chore/<area>` from fresh `main`.

## Design Gate

Not applicable — no user-facing screens.

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [ ] T001 [devops] Add `deploy/inventory/production.env.example`, `.sops.yaml` (age recipients placeholders), git-ignore rules for decrypted files and `production.env`, and `docs/ops/server.md` skeleton; open an Agent Inbox request for the human inputs listed above
- [ ] T002 [P] [devops] CI job `chart-ci.yml`: `shellcheck` + `bats` for `scripts/ops/`, `helm lint`, `helm unittest`, `kubeconform` (k8s 1.31 schemas), `promtool check rules` + `promtool test rules`, and a kind-cluster install smoke of the chart with fake secrets

---

## Phase 2: User Story 1 - Hardened server, domain, HTTPS (Priority: P1) 🎯 MVP

- [ ] T003 [US1] [devops] Write `bats` tests (in an `ubuntu:24.04` container) for each guard, then implement `scripts/ops/provision.sh` calling `harden-ssh.sh`, `setup-ufw.sh`, `install-k3s.sh`: apt upgrade, Asia/Tehran timezone, `deploy` sudo user with keys, root + password SSH disabled, fail2ban, unattended-upgrades, Docker Engine + Compose plugin, Git, journald cap 1 GB, k3s with Traefik disabled (FR-001, research R1–R2)
- [ ] T004 [US1] [devops] (Blocked by human inputs) Run provisioning on the VPS; commit `ufw status verbose`, `nmap` output, versions, and connection instructions to `docs/ops/server.md` (rubric #5, #33, SC-001)
- [ ] T005 [US1] [devops] Implement `setup-edge-nginx.sh` + `deploy/edge-nginx/smartfinance.conf`: webroot ACME, certbot for three hosts, crontab renewal with reload hook, HTTP→HTTPS 301, HSTS, Mozilla intermediate TLS, OCSP stapling, `X-Forwarded-Proto`, proxy to ingress on 127.0.0.1; record expiry dates and SSL Labs grade in `docs/ops/server.md` (FR-002, rubric #23, #34, SC-002, research R3)
- [ ] T006 [P] [US1] [back] Write a test that cookies set by core-api (admin refresh, any future cookie) carry `Secure` when `X-Forwarded-Proto=https` or `APP_ENV=production`, and fix if not (rubric #34)

---

## Phase 3: User Story 2 - Kubernetes (Priority: P1)

- [ ] T007 [US2] [devops] Write `helm unittest` cases (replica counts per env, probes on `/live` `/ready`, PDBs, resource limits, file-mounted secrets, no `latest` tags), then create `deploy/helm/smartfinance` workloads: core-api, core-worker, ai-api, ai-worker, admin-web Deployments + Services (FR-010, FR-011, rubric #36)
- [ ] T008 [US2] [devops] Add data-store templates: Postgres (pgvector) StatefulSet + PVC + bootstrap Job (002 `bootstrap.sql`, owner/runtime roles), Redis StatefulSet (AOF), RabbitMQ StatefulSet with `rabbitmq_prometheus` (research R4)
- [ ] T009 [US2] [devops] Add the pre-upgrade migrations Job (core `migrate` + AI runner, owner roles) and document the expand/contract rule in `docs/ops/runbook.md` (research R7)
- [ ] T010 [US2] [devops] Add ingress-nginx (Helm, NodePort on localhost) and Ingress objects for `api.` and `admin.` (with `/api/admin/v1` → core-api), plus NetworkPolicies: default deny, ingress-nginx → core-api/admin-web only, core → ai gRPC, app pods → data stores, ai pods unreachable from ingress (INV-4); unit tests for the policies
- [ ] T011 [US2] [devops] SOPS/age secrets: `deploy/helm/secrets/{staging,production}.enc.yaml` with placeholders, helm-secrets wiring, file mounts for KEK, catalog signing key, JWT keys, provider tokens (FR-012, research R5)
- [ ] T012 [US2] [devops] Write `deploy/README.md`: cluster bootstrap from zero, install order (ingress → observability → data → app), values per env, common kubectl commands (rubric #36 README)
- [ ] T013 [US2] [devops] Resilience check on staging: k6 20 VUs for 60 s while deleting one core-api pod → 0 failed requests; record in quickstart "Measured" (SC-004)

---

## Phase 4: User Story 3 - CD with rollback (Priority: P1)

- [ ] T014 [US3] [devops] Implement `/usr/local/bin/sf-deploy` wrapper (installed by provisioning) and the forced-command `authorized_keys` entry for the CI key (research R6)
- [ ] T015 [US3] [devops] Write `.github/workflows/deploy.yml`: on `main` after `publish`, deploy staging via SSH with `--atomic`, run smoke tests (`scripts/ops/smoke.sh`: `/ready`, catalog GET, fake-provider OTP send), then production behind the `production` environment with a required reviewer; summary with deployed revision in `$GITHUB_STEP_SUMMARY` (FR-020, rubric #6)
- [ ] T016 [P] [US3] [devops] Write `.github/workflows/rollback.yml` (`workflow_dispatch` env + revision → `sf-deploy rollback`) and a staging test release with a broken readiness probe proving automatic rollback (SC-003)
- [ ] T017 [P] [US3] [front] Add mobile `staging`/`production` flavors with API base URLs (`flavors.dart`, Gradle product flavors) and CI build of both (FR-060)

---

## Phase 5: User Story 4 - Metrics, dashboards, alerts (Priority: P1)

- [ ] T018 [US4] [devops] Install kube-prometheus-stack (`deploy/observability/kube-prometheus-stack.values.yaml`: retention 15 d, PVC, Grafana admin from secret, node-exporter textfile collector dir) and ServiceMonitors for core-api, core-worker, ai-api, ai-worker, RabbitMQ, Redis exporter, postgres-exporter (FR-030, rubric #37, research R8)
- [ ] T019 [US4] [devops] Provision dashboards as JSON: «Node» (CPU, RAM, disk, network), «API» (RPS, p50/p95/p99, error rate per route), «Async» (queue depth, DLQ, outbox pending/lag), «AI quality & cost», «Backups & TLS» (last backup age, cert expiry via blackbox exporter) (FR-031, rubric #37, #51)
- [ ] T020 [US4] [devops] Write `promtool` rule tests, then add PrometheusRules (5xx > 2% 5 m, p95 > 500 ms 10 m, DLQ > 0, outbox lag > 60 s, restarts > 3/15 m, disk > 85%, cert < 14 d, backup age > 26 h) and an Alertmanager webhook receiver from secret; staging fire drill with an injected 5xx burst (FR-032, rubric #51, SC-006)

---

## Phase 6: User Story 5 - Centralized logs (Priority: P2)

- [ ] T021 [US5] [devops] Install Loki (single-binary, filesystem PVC, 14-day retention, compactor) and Grafana Alloy DaemonSet parsing JSON logs into `service`/`level` labels; Grafana data source + a «Logs» dashboard with service/level filters; verify logs survive pod restart and a masked-field spot check (FR-040, rubric #40)

---

## Phase 7: User Story 6 - Backups and restore (Priority: P1)

- [x] T022 [US6] [devops] Write `bats` tests with a local Postgres container, then implement `backup-postgres.sh` (per-schema `pg_dump -Fc`, `--exclude-table=core.user_keys`, age encryption, 7-day retention, textfile metric) and `backup-keys.sh` (1-day retention), installed with a 02:30 Asia/Tehran crontab entry (FR-050, rubric #38, research R9)
- [ ] T023 [US6] [devops] Implement `restore-postgres.sh` (decrypt, `pg_restore --clean --if-exists`, confirmation prompt for non-scratch targets) and `docs/ops/backups.md` drill; run the drill on staging and record duration and row counts (SC-005)

---

## Phase 8: Polish

- [x] T024 [devops] Write `docs/ops/runbook.md` (deploy, rollback, restore, cert renewal failure, node loss with RTO 1 h / RPO 24 h, self-hosted runner fallback) and `docs/ops/observability.md` (FR-070)
- [ ] T025 [P] [devops] Update `specs/RUBRIC-COVERAGE.md` rows #5, #6, #23, #33, #34, #36, #37, #38, #40, #51 from Deferred to Planned/Done with evidence links, and architecture §12 with the implemented topology
- [ ] T026 [P] [devops] Run the OWASP ZAP baseline (002) against `https://api.${DOMAIN}` on staging and commit the report

---

## Dependencies & Execution Order

```text
T001–T002 → US1 (T003 → T004 [human inputs] → T005; T006 any time)
US2 (T007–T012) can start on kind in CI before the VPS exists → T013 on staging
US3 (T014–T016) after T004 + T007; T017 any time
US4 (T018–T020) after T007 (+ 020 T003 for API panels)
US5 (T021) after T018
US6 (T022–T023) after T008 (+ 017 T005 for the key table)
Polish last
```

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| Team inputs (VPS, domain, keys, webhook) | humans | Everything except T004/T005 runs in CI on a kind cluster first (T002, T007–T012, T018–T022 against kind). |
| 020 T003 metrics for the API dashboard | 020 back | Build the dashboard JSON against the metric names in `contracts/README.md`; panels fill in once metrics ship. |

## Notes

- Issue export labels: `devops` (+ `front`/`back` for T006/T017) + `feature:019-cloud-infra-deploy`; milestone `019 cloud-infra-deploy`.
- No real user data on staging; seed only synthetic fixtures.
