# Contracts: CI/CD, Containers, Local Environment (002)

No REST or gRPC contracts change in this feature. `services/core/api/openapi.yaml` and `proto/` are untouched. These are the operational contracts other features and the repo admin rely on.

## 1. Required status checks (branch protection on `main`)

| Check name | Job | Runs heavy work when | Always reports |
|---|---|---|---|
| `governance` | branch name + commit headers | always | yes |
| `contracts` | buf lint/breaking, OpenAPI validate, oasdiff, check-generated | `proto/**`, `services/core/api/**`, generated paths | yes |
| `backend` | `make core-format-check core-lint core-test core-coverage core-test-integration` | `services/core/**`, contracts, ci | yes (skipped = pass via `ci-ok`) |
| `ai` | `make ai-format-check ai-lint ai-test` | `services/ai/**`, contracts, ci | yes |
| `mobile` | `make mobile-format-check mobile-lint mobile-test` + debug APK artifact | `apps/mobile/**`, `docs/design-system/fonts/**`, contracts, ci | yes |
| `security` | gitleaks, semgrep, per-ecosystem dep scan | always (scans scope to changed areas) | yes |
| `workflow-lint` | actionlint + zizmor | always | yes |
| `ai-eval` | no-op until feature 007 | `services/ai/**`, `services/ai/prompts/**` | yes |
| `ci-ok` | aggregator; fails if any of the above failed or was cancelled | always | yes |

Branch protection should require **`ci-ok`** plus at least one approving review, code-owner review, linear history, and no force-push.

## 2. Make targets added by 002

| Target | Contract |
|---|---|
| `make stack-up` | Build images, start the full stack, wait until all healthchecks pass (exit non-zero on timeout) |
| `make stack-down` | Stop containers, keep volumes |
| `make stack-reset` | Stop and delete volumes |
| `make stack-logs` / `make stack-ps` | Pass-through |
| `make images` | Build `core` and `ai` images locally, tagged `smartfinance-{core,ai}:dev` |
| `make apk` | Build the debug APK in the mobile build container → `dist/smartfinance-debug.apk` |
| `make contracts-breaking` | buf breaking + oasdiff against `origin/main` (initial-version aware) |
| `make image-size-report` | Build multi-stage and single-stage variants and update the size table in `deploy/docker/README.md` |
| `make ci-governance` | Run the branch + commit checks locally against `origin/main` |

## 3. Images

| Image | Registry path | Entry points | User | Health |
|---|---|---|---|---|
| core | `ghcr.io/eyecatchinglystrong/smartfinance-core` | `/app/api` (default), `/app/worker`, `/app/migrate up` | `nonroot` (65532) | `/app/api healthcheck`, `/app/worker healthcheck` |
| ai | `ghcr.io/eyecatchinglystrong/smartfinance-ai` | `python -m smartfinance_ai` | 10001 | `python -m smartfinance_ai.healthcheck` |

Tags: `<full-sha>` always; `main` on the default branch; `X.Y.Z` and `X.Y` on `vX.Y.Z` tags. Labels: `org.opencontainers.image.{source,revision,created,version,title}`.

New CLI surface for 001 binaries (backend task added here): `api healthcheck` and `worker healthcheck` subcommands. Both exit 0 when healthy, 1 otherwise, and print nothing on success.

## 4. Local stack ports and env

`deploy/compose/.env.example` (committed) keys: `EDGE_PORT=8080`, `PG_PORT=5432`, `REDIS_PORT=6379`, `RMQ_UI_PORT=15672`, `POSTGRES_PASSWORD`, `SF_CORE_PASSWORD`, `SF_CORE_APP_PASSWORD`, `SF_AI_PASSWORD`, `SF_AI_APP_PASSWORD`, `RABBITMQ_DEFAULT_USER`, `RABBITMQ_DEFAULT_PASS`, `CORS_ALLOWED_ORIGINS=` (empty), `APP_ENV=local`, `SENTRY_DSN=`. Every value is a dev-only placeholder such as `dev-only-change-me`.

`deploy/compose/versions.env` (committed): `POSTGRES_IMAGE=pgvector/pgvector:pg16`, `REDIS_IMAGE=redis:7-alpine`, `RABBITMQ_IMAGE=rabbitmq:3.13-management-alpine`, `NGINX_IMAGE=nginx:1.27-alpine`. CI reads the same file (FR-036).

Routing: `edge` `/api/*` → `core-api:8080/*` (prefix stripped); `/` → static web root. Mobile base URL through the edge: `http://10.0.2.2:8080/api`.

Compose also runs `ai-migrate` (one-shot `migrate/migrate` image pinned by digest, role `sf_ai`, `services/ai/migrations/`) before `ai-api` (added by feature 003). Runtime services connect as `sf_core_app` / `sf_ai_app`.

Exposure: only `edge` binds `0.0.0.0`. postgres, redis, and rabbitmq-UI bind `127.0.0.1`. `ai-api`, `core-api`, and `core-worker` publish nothing.

## 5. Labels (`.github/labels.yml`)

| Label | Color | Description |
|---|---|---|
| `front` | `0E7C86` | Flutter app and Kotlin capture adapter |
| `back` | `2A3F9E` | Go core-api / core-worker |
| `devops` | `A8480A` | CI/CD, containers, infra, observability |
| `ai` | `6A3FA0` | Python AI service, prompts, evals |
| `design` | `1F7A4D` | Receipt design system and mockups |
| `feature:001-repo-foundations` … `feature:011-dashboard` | `5E5D53` | Spec-kit feature |
| `type:task` / `type:bug` / `type:spike` | `1E1E1A` / `B3261E` / `F3F1EA` | Issue type |
| `priority:P1` / `P2` / `P3` | `B3261E` / `A8480A` / `5E5D53` | From the user story priority |

## 6. PR template sections

1. Linked task: `specs/NNN-…/tasks.md` `T0xx` and `Closes #…`
2. Domain tag (exactly one)
3. What and why
4. How it was tested (commands + results)
5. Invariants touched (checkboxes INV-1…INV-10)
6. Screenshots (required for `[front]`) and mockup link
7. Checklist: tests first (red → green), `make verify` green, contracts unchanged or updated in plan, no real financial data
