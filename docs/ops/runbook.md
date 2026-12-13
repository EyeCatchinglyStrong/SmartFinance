# SmartFinance Operations Runbook (019 T024, FR-070)

**Recovery Objectives**: **RTO ≤ 1 hour**, **RPO ≤ 24 hours** (daily encrypted backups at 02:30 `Asia/Tehran`).

---

## 1. Standard Deployment

1. Merge PR to `main` (human review by `@myavarih` required).
2. `publish` workflow builds and pushes `ghcr.io/eyecatchinglystrong/smartfinance-{core,ai}:<tag>`.
3. Staging deploys automatically via `deploy.yml` (`helm upgrade --atomic` or `scripts/demo/deploy.sh`) and runs smoke checks (`/readyz`, taxonomy, templates, classify, crypto prices, feedback).
4. Production deploys only after staging smoke passes and a required reviewer approves the `production` GitHub Environment.

### Expand/Contract Migration Rule (019 T009)
- Every schema migration must be **backward-compatible** with the currently running app version (`expand` first: add nullable columns/tables; deploy new app; `contract` old columns in a subsequent release).
- Never run destructive `DROP COLUMN` / `ALTER TYPE` in the same release as code that still reads the old schema; `--atomic` rollback cannot undo destructive DDL.

---

## 2. Rollback

### Kubernetes (Helm)
- Automatic: `helm upgrade --atomic --timeout 5m` rolls back automatically if readiness probes fail.
- Manual via GitHub Actions: run `rollback.yml` (`workflow_dispatch`) with `env` (`staging` or `production`) and target `revision`.
- Manual via SSH:
  ```bash
  ssh deploy@<VPS_IP> sf-deploy rollback production <revision>
  ```

### Compose Demo Stack
```bash
prev=$(ssh deploy@<VPS_IP> cat /opt/smartfinance/.deployed-tag.prev)
scripts/demo/deploy.sh demo "$prev"
```

---

## 3. PostgreSQL Restore

See [backups.md](backups.md) for full details. Quick recovery into production (requires explicit confirmation):

```bash
export AGE_IDENTITY=/root/.config/sops/age/keys.txt
# 1. Scale app deployments to 0 to prevent writes during restore
kubectl -n smartfinance scale deploy core-api core-worker ai-api ai-worker --replicas=0
# 2. Restore core, ai, and (if needed) user_keys
scripts/ops/restore-postgres.sh /var/backups/smartfinance/postgres/core-<TS>.dump.age "$PROD_DB_URL"
scripts/ops/restore-postgres.sh /var/backups/smartfinance/postgres/ai-<TS>.dump.age "$PROD_DB_URL"
# 3. Scale workloads back up and run smoke check
kubectl -n smartfinance scale deploy core-api core-worker ai-api ai-worker --replicas=2
scripts/demo/smoke-check.sh "https://api.${DOMAIN}"
```

---

## 4. TLS Certificate Renewal Failure

1. Check `certbot.timer` and renewal logs on the VPS:
   ```bash
   sudo systemctl status certbot.timer
   sudo journalctl -u certbot.service -n 50 --no-pager
   ```
2. Verify port 80 is reachable and `/var/www/certbot` webroot is served by host nginx (`nginx -t`).
3. Force a dry-run then real renewal:
   ```bash
   sudo certbot renew --dry-run
   sudo certbot renew --force-renewal
   sudo systemctl reload nginx
   ```
4. Confirm expiry with `echo | openssl s_client -connect api.${DOMAIN}:443 -servername api.${DOMAIN} 2>/dev/null | openssl x509 -noout -dates`.

---

## 5. Total Node Loss Recovery (RTO ≤ 1 h, RPO ≤ 24 h)

1. Provision a fresh Ubuntu 24.04 VPS and update DNS A records for `api.`, `admin.`, `grafana.`.
2. Run `sudo SSH_PUBKEY=... scripts/ops/provision.sh` and `sudo API_HOST=... ACME_EMAIL=... scripts/ops/setup-edge-nginx.sh`.
3. Bootstrap k3s / Helm stack in install order: `ingress-nginx` → `kube-prometheus-stack` + Loki → data stores (`postgres`, `redis`, `rabbitmq`) → `smartfinance` app chart.
4. Restore latest off-host encrypted backup from `core-<TS>.dump.age`, `ai-<TS>.dump.age`, and `user_keys-<TS>.dump.age`.
5. Run `scripts/demo/smoke-check.sh` and verify Grafana alerts are green.

---

## 6. CI / Self-Hosted Runner Fallback

If GitHub-hosted runners cannot reach the VPS (e.g. network filtering or SSH egress restriction):
1. Register an ephemeral self-hosted runner on an approved bastion host with label `deploy-fallback`.
2. Trigger `deploy.yml` or run `scripts/demo/deploy.sh` / `sf-deploy` directly from an operator workstation with the `deploy` SSH key.
3. Record the manual deploy tag and timestamp in the incident log.
