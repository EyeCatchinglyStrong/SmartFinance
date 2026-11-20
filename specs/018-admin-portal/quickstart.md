# Quickstart & Validation: Admin Portal (018)

```bash
make dev-up
docker compose exec core-api /app/api admin grant --phone +989120000000 --email operator@example.com   # prints one-time password + TOTP URI once
make core-test core-test-integration   # admin auth, RBAC route table, drafts, publish parity, INV-9 scan
make ai-test                           # PII gate red-team, clustering, proposal validation
make admin-web-test                    # widget/golden + Playwright smoke
```
1. Open `http://localhost/admin/` → A01 login with the test TOTP → change password → A02.
2. Seed 3 synthetic devices' skeletons for a new format → proposal appears → accept → draft → test → publish with TOTP → device fetches bundle N+1.
3. A03 shows aggregates for 24 h / 7 d / 30 d.
4. User token on `/api/admin/v1/templates` → 403.

## Measured
(SC-002, SC-005)
