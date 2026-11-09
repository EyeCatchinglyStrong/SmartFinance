# Quickstart & Validation: CI/CD, Containers, Local Environment (002)

Contracts: [contracts/README.md](contracts/README.md).

## Prerequisites

Feature 001 merged. Docker with Compose v2.24+. A GitHub repo admin is available to apply branch protection.

## 1. Local stack (US2, SC-003)

```bash
cp deploy/compose/.env.example deploy/compose/.env
time make stack-up                      # exits 0 only when every healthcheck passes; < 3 min after first build
curl -s localhost:8080/api/readyz           # {"status":"ready","checks":{"database":"ok","ai":"ok"}}
curl -sI localhost:8080/api/healthz | grep -iE 'x-content-type-options|x-frame-options|referrer-policy|server'
#   nosniff / DENY / no-referrer present; "Server: nginx" without a version
curl -s -o /dev/null -w '%{http_code}\n' -X OPTIONS -H 'Origin: https://evil.example' localhost:8080/api/healthz   # 403
docker compose -p smartfinance ps --format '{{.Name}} {{.Ports}}'
#   only edge on 0.0.0.0; postgres/redis/rabbitmq on 127.0.0.1; ai-api, core-api, core-worker: no ports
docker compose -p smartfinance kill core-api && sleep 10 && make stack-ps   # core-api back to healthy
make stack-reset && make stack-up       # clean start
curl -s localhost:8080/ | grep -i smartfinance            # static web root
docker compose -p smartfinance port core-api 8080 || echo "not published (expected)"
```

## 2. Images (US3, SC-004)

```bash
make image-size-report   # updates deploy/docker/README.md (multi-stage vs single-stage)
make images
docker image ls smartfinance-core:dev --format '{{.Size}}'      # well under 40 MB (compressed is smaller still)
docker run --rm smartfinance-core:dev id 2>&1 || true           # no shell: fails, which is expected for distroless
docker inspect smartfinance-ai:dev --format '{{.Config.User}}'  # 10001
make apk && ls -la dist/smartfinance-debug.apk
```

## 3. PR pipeline (US1, SC-001, SC-002)

Open these PRs from `sprint1/test/ci-seeds-*` branches and confirm the result:

| PR content | Expected |
|---|---|
| Edit `docs/README.md` only | All checks pass in < 3 min; service jobs show "skipped" and `ci-ok` passes |
| Edit `services/core/**` only | `backend` runs; `ai` and `mobile` skipped |
| Remove `message` from `PingResponse` | `contracts` fails: buf names the field |
| Remove `request_id` from the `Problem` required list | `contracts` fails: oasdiff reports the breaking change |
| Edit a generated file by hand | `contracts` fails with a diff |
| Branch `feature/foo` | `governance` fails with the expected pattern |
| Commit `Update stuff` | `governance` fails |
| Add `AKIA` + 16 chars fake key to a file | `security` (gitleaks) fails, value redacted |
| Downgrade a Go dependency to a version with a known reachable vuln | `security` (govulncheck) fails |

## 4. Publish (US3)

Merge a trivial PR. In the run for `publish.yml`, check:
- the job summary lists image sizes;
- GHCR shows `smartfinance-core:<sha>` and `:main`;
- `gh attestation verify oci://ghcr.io/eyecatchinglystrong/smartfinance-core:<sha> -R EyeCatchinglyStrong/SmartFinance` succeeds;
- the Trivy SARIF appears under Security → Code scanning.

Push tag `v0.1.0`, and `:0.1.0` and `:0.1` appear.

## 5. Governance and workflow safety (US4, US5, SC-005)

```bash
make ci-governance
actionlint && uvx zizmor .github/workflows    # 0 findings
gh label list | grep -E '^(front|back|devops|ai|design)\b'
```

Open "New issue" and "New PR" in GitHub: the forms and template appear, and code owners are requested for touched paths.
