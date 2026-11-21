# Quickstart & Validation: Cloud Infra & Deploy (019)

```bash
cp deploy/inventory/production.env.example deploy/inventory/production.env   # fill VPS_IP, DOMAIN, keys (human)
ssh deploy@$VPS_IP 'sudo bash -s' < scripts/ops/provision.sh                  # idempotent
nmap -Pn $VPS_IP                                                               # 22,80,443 only (SC-001)
curl -I http://api.$DOMAIN                                                     # 301 → https
gh workflow run deploy.yml -f env=staging -f tag=vX.Y.Z
```
1. Grafana `https://grafana.$DOMAIN` → «Node», «API», «Async», «AI», «Backups & TLS» dashboards live.
2. `kubectl -n smartfinance delete pod -l app=core-api --wait=false` during a k6 run → 0 errors (SC-004).
3. Deploy a release with a broken readiness probe to staging → auto rollback (SC-003).
4. `scripts/ops/restore-postgres.sh latest --namespace restore-drill` → row counts match (SC-005).

## Measured
(SC-002 SSL Labs grade, SC-003, SC-005, SC-006)
