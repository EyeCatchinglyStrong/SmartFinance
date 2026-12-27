# DevOps Post-Demo Hardening & Non-Blocking Follow-Ups

- **Tracking GitHub Issue:** [#866](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/866)
- **Source PRs:** `#857`, `#859`, `#861`, `#863`
- **Status:** Planned for post-demo / pre-production hardening (none of these block the midterm demo).

---

## From PR #857 — Compose Stack & Dockerfiles

- [ ] **Mount `deploy/compose/secrets/` into `core-api` and `core-worker`** once JWT middleware (#856) is wired (`scripts/dev/gen-secrets.sh` already generates the files).
- [x] **Align `APP_ENV` vs `SF_AI_ENVIRONMENT` for production** (the AI service now takes `production`; `prod` still works): `services/core/bootstrap/config.go` expects `production`, while `services/ai/src/smartfinance_ai/config.py` expects `prod`. Fine for `local` and `staging`, but will fail Pydantic validation if `APP_ENV=production`.
- [ ] **Append rather than replace `NO_PROXY` when `STACK_NO_PROXY` is set**: setting `STACK_NO_PROXY` currently overrides the internal bypass list (`postgres,redis,rabbitmq,ai-service,core-api,localhost,127.0.0.1`).
- [ ] **Core image size**: `smartfinance-core` is ~72MB uncompressed (vs 40MB spec target) because `api`, `worker`, and `migrate` share one image. Consider splitting or trimming post-demo.
- [ ] **Remove temporary `GRANT CREATE ON DATABASE` for `sf_ai`** in `deploy/compose/postgres/01-bootstrap.sh` once #853 is closed.

---

## From PR #859 — `scripts/demo/smoke-check.sh`

- [ ] **macOS compatibility for timing**: `date +%s%N` is GNU/Linux-only; add a fallback if operators run smoke checks from macOS.
- [ ] **Pure integer regex in check 6**: replace `test("^[0-9]+$") and tonumber>0` with `test("^[1-9][0-9]*$")` to avoid float conversion in `jq` (INV-7 hygiene).

---

## From PR #861 — `.github/workflows/images.yml`

- [ ] **Validate `inputs.tag` format** in `workflow_dispatch` before writing to `$GITHUB_OUTPUT`.
- [ ] **Replace stand-in workflow with full publish pipeline** (#170: tests, Trivy/SBOM scans, attestations, multi-arch if needed).
- [ ] **Post-merge org/repo check**: confirm `GITHUB_TOKEN` has package write permissions and run `workflow_dispatch` with `tag: dev` after #857 merges.

---

## From PR #863 — Demo Server Kit

- [ ] **Preserve existing server DB/RabbitMQ passwords in `scripts/demo/deploy.sh`**: `deploy.sh` currently overwrites `$REMOTE_DIR/deploy/compose/.env` from the deployer's local `.env`. If a second teammate deploys with different random passwords from `make dev-secrets`, DB/RabbitMQ auth will break against existing volumes. Patch only deploy-controlled keys (`IMAGE_TAG`, `IMAGE_REGISTRY`, `EDGE_BIND`, `EDGE_PORT`, `APP_ENV`, `STACK_*`) in place when `.env` already exists on the server.
- [ ] **Deduplicate `Strict-Transport-Security` header**: both host nginx (`deploy/edge-nginx/smartfinance.conf.template`) and container edge nginx (`deploy/compose/nginx/templates/default.conf.template` when `X-Forwarded-Proto: https`) emit HSTS.
- [ ] **Add `gettext-base` to `PACKAGES` in `scripts/ops/provision.sh`** so `envsubst` is guaranteed present on minimal Ubuntu 24.04 cloud images.
- [ ] **Use `systemctl reload-or-restart nginx`** in `scripts/ops/setup-edge-nginx.sh` in case nginx is not running yet.
