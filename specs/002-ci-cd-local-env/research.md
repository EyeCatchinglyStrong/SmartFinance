# Research: CI/CD, Containers, Local Environment & Repo Governance (002)

## R1. Workflow layout

- **Decision**: Five workflow files:
  - `ci.yml` (PR + push to main): jobs `changes`, `governance`, `contracts`, `backend`, `ai`, `mobile`, `security`, `workflow-lint`, `ai-eval`, plus a final `ci-ok` aggregator.
  - `publish.yml` (push to main + tags `v*.*.*`).
  - `nightly.yml` (cron 02:30 UTC + manual): emulator integration tests, full dependency scan, full semgrep.
  - `labels.yml` (manual dispatch + on change to `.github/labels.yml`).
  - `.github/dependabot.yml`.
- **Rationale**: One PR workflow keeps a single run page per PR. The `ci-ok` aggregator means branch protection can require one stable check name, while each job name still shows up for readers. Skipped jobs count as success in the aggregator.
- **Alternatives**: One workflow per service (more files, duplicated change detection). Reusable workflows (useful later for deploy; overkill for 7 jobs now).

## R2. Change detection

- **Decision**: `dorny/paths-filter` (SHA-pinned) in the `changes` job outputs `core`, `ai`, `mobile`, `contracts`, `ci` booleans. A change to `contracts` or `ci` forces all service jobs to run (generated code and the Makefile affect everyone). Service jobs use `if: needs.changes.outputs.<area> == 'true'` at the job level, and `ci-ok` treats `skipped` as pass.
- **Alternatives**: GitHub native `paths:` filters (a skipped workflow leaves required checks pending forever, which blocks merges).

## R3. Toolchain setup in CI

- **Decision**: Read versions from `.tool-versions` with `jdx/mise-action` (installs Go, Python, Flutter, buf, golangci-lint, Java, uv exactly as pinned). Caches: Go build + mod cache keyed on `services/core/go.sum`; uv cache keyed on `services/ai/uv.lock`; pub cache keyed on `apps/mobile/pubspec.lock`; Gradle cache keyed on wrapper + build files.
- **Rationale**: One source of versions for laptops and CI (001 FR-003). No version drift between `setup-go`, `setup-python`, and so on.
- **Alternatives**: Separate `actions/setup-*` per tool (versions duplicated in YAML).

## R4. Integration test database in CI

- **Decision**: The backend job uses a `services:` container `pgvector/pgvector:pg16` (same tag as Compose, read from `deploy/compose/versions.env`, which a step exports to `$GITHUB_ENV`), then runs `scripts/db/bootstrap.sql` and `make core-test-integration` with `TESTCONTAINERS` disabled, using `CORE_DATABASE_URL` instead. Locally, the tests still use testcontainers.
- **Rationale**: Service containers start faster than testcontainers-in-Actions and share the pinned tag (FR-036). The integration helper picks the external URL when `CORE_DATABASE_URL` is set.
- **Alternatives**: Docker Compose in CI (slower start; fine for nightly).

## R5. Contract breaking checks

- **Decision**: `buf breaking proto --against "https://github.com/${{ github.repository }}.git#branch=main,subdir=proto"` (via `.git#branch=main` after `fetch-depth: 0`). OpenAPI: `git show origin/main:services/core/api/openapi.yaml > /tmp/base.yaml`; if the file doesn't exist on main → pass with a notice ("initial version"); else `oasdiff breaking /tmp/base.yaml services/core/api/openapi.yaml --fail-on ERR`. The same logic lives in `make contracts-breaking`, so it runs locally too.
- **Rationale**: Matches CLAUDE.md commands; handles the first-contract edge case.

## R6. Governance checks

- **Decision**: A small POSIX script, `scripts/ci/check-branch-name.sh`, plus `commitlint`-style validation done by a shell script `scripts/ci/check-commits.sh` (regex `^(feat|fix|docs|spec|refactor|test|chore|perf|build|ci|revert)(\((core|ai|app|proto|spec|docs|ci)\))?(!)?: [a-z].{0,70}$`, header ≤ 72). It runs over `git log --format=%s origin/main..HEAD`, excluding merge commits. Branch name and commit subjects come from `env:` (FR-062). `dependabot/**` branches skip the branch check only.
- **Rationale**: No Node toolchain needed just for commitlint. Same scripts run locally in pre-commit `commit-msg` stage.
- **Note**: The Conventional Commit types list is the CC 1.0 common set. Scopes are the repo's approved list.

## R7. Container images

- **Decision**:
  - **core**: `golang:1.24-bookworm` builder with `CGO_ENABLED=0`, `-trimpath -ldflags "-s -w -X main.version=$VERSION"`, three binaries → `gcr.io/distroless/static-debian12:nonroot`. Entrypoint `/app/api` by default; Compose overrides it with `/app/worker` and `/app/migrate up`. Migrations are copied to `/app/migrations`. Healthcheck: distroless has no shell, so `api` has a `healthcheck` subcommand (`/app/api healthcheck` → GET `localhost:8080/healthz`) that Compose's `healthcheck` uses.
  - **ai**: `ghcr.io/astral-sh/uv:python3.12-bookworm-slim` builder (`uv sync --frozen --no-dev --no-editable`) → `python:3.12-slim-bookworm` runtime with the venv copied, user `10001`, `HEALTHCHECK` via `python -m smartfinance_ai.healthcheck` (GET to the internal health port).
  - **mobile-build**: `ghcr.io/cirruslabs/flutter:<pinned>` with an Android SDK; `flutter build apk --debug|--release`; output copied out with `docker buildx build --output type=local`.
- **Rationale**: Distroless static is ~2 MB base; three static Go binaries keep it well under 40 MB (FR-042). One core image for three entry points matches `architecture.md` §12.2 and keeps tags in sync.
- **Alternatives**: Alpine (musl surprises, shell present). Separate images per Go binary (triple scan/publish cost for the same code).

## R8. Build, scan, publish

- **Decision**: `docker/setup-buildx-action` + `docker/build-push-action` with `cache-from/to: type=gha`, `provenance: mode=max`, `sbom: true`. Order: build and load locally → `aquasecurity/trivy-action` scan (`severity: CRITICAL`, `ignore-unfixed: true`, `exit-code: 1`, plus a SARIF report of all severities uploaded via `github/codeql-action/upload-sarif`) → push. `docker/metadata-action` computes tags (`type=sha,format=long`, `type=raw,value=main,enable={{is_default_branch}}`, `type=semver,pattern={{version}}`, `type=semver,pattern={{major}}.{{minor}}`) and OCI labels. `actions/attest-build-provenance` for attestations. A size gate step reads the compressed size from `docker buildx imagetools inspect --format '{{json .Manifest}}'` (sum of layer sizes) and fails over 40 MB for core.
- **Image names**: `ghcr.io/eyecatchinglystrong/smartfinance-core`, `ghcr.io/eyecatchinglystrong/smartfinance-ai` (GHCR requires lowercase).

## R9. Local Compose

- **Decision**: `deploy/compose/compose.yaml` with the `smartfinance` project name, two networks (`edge` for nginx ↔ core-api only; `backend` internal for everything else, `internal: true` not used so images can pull, but the AI service is on `backend` only, with no `ports:`), named volumes `pgdata`, `rmqdata`, `redisdata`. Image tags and host ports come from `deploy/compose/versions.env` + `.env` (from `.env.example`). Services:

| Service | Image | Host port | Health |
|---|---|---|---|
| postgres | `pgvector/pgvector:pg16` | `127.0.0.1:${PG_PORT:-5432}` | `pg_isready` |
| redis | `redis:7-alpine` | `127.0.0.1:${REDIS_PORT:-6379}` | `redis-cli ping` |
| rabbitmq | `rabbitmq:3.13-management-alpine` | `127.0.0.1:${RMQ_UI_PORT:-15672}` | `rabbitmq-diagnostics -q ping` |
| core-migrate | core (`/app/migrate up`) | none | completes successfully |
| core-api | core | none (via edge) | `/app/api healthcheck` |
| core-worker | core (`/app/worker`) | none | `/app/worker healthcheck` (process alive) |
| ai-api | ai | **none** | `python -m smartfinance_ai.healthcheck` |
| edge | `nginx:1.27-alpine` | `${EDGE_PORT:-8080}` → container 80 | `wget -qO- localhost/api/healthz` |

- Postgres init: mount `scripts/db/bootstrap.sql` into `/docker-entrypoint-initdb.d/00-bootstrap.sql`, and pass role passwords via `psql` variables from env (`SF_CORE_PASSWORD`, `SF_AI_PASSWORD`) through a tiny wrapper `01-bootstrap.sh`.
- `make stack-up` = `docker compose -f deploy/compose/compose.yaml --env-file deploy/compose/versions.env --env-file deploy/compose/.env up -d --build --wait`.

## R10. Nginx edge

- **Decision**: `deploy/compose/nginx/templates/default.conf.template`: `listen 80`; `server_tokens off`; `location /api/ { proxy_pass http://core-api:8080/; }` (prefix stripped); `location / { root /usr/share/nginx/html; }` serving `deploy/compose/nginx/html/index.html` (static placeholder: "SmartFinance API — admin web coming later"); `restart: always` on every long-running service; pass `X-Request-Id` through (or set `$request_id` if absent); headers from FR-033 (`add_header ... always`); CORS: `map $http_origin $cors_ok` against `CORS_ALLOWED_ORIGINS` (template rendered by the nginx image's `envsubst` templates feature), empty by default, so no `Access-Control-Allow-Origin` is ever sent; OPTIONS preflight from non-allowed origins → 403; `client_max_body_size 1m`; JSON access log without bodies or query strings.

## R11. Security scanning

| Scan | Tool | When | Fails on |
|---|---|---|---|
| Secrets | `gitleaks/gitleaks-action` (or the CLI pinned via mise), `--redact` | every PR + push | any finding |
| Go deps | `govulncheck ./...` | core changes + nightly | any called vuln (govulncheck reports reachable only) |
| Python deps | `uv export --frozen --no-hashes \| pip-audit -r /dev/stdin --strict` | ai changes + nightly | vuln with fix, severity ≥ HIGH (filter via `--format json` + jq) |
| Dart deps | `google/osv-scanner-action` on `apps/mobile/pubspec.lock` | mobile changes + nightly | HIGH+ with fix |
| SAST | `semgrep scan --config p/golang --config p/python --config p/secrets --sarif` | code changes | ERROR severity |
| Images | Trivy | publish | CRITICAL with fix |
| Workflows | `actionlint` + `zizmor --min-severity medium` | `.github/**` changes and every PR (cheap) | any |

## R12. Dependabot

- **Decision**: `.github/dependabot.yml`, `interval: weekly` (Saturday, Asia/Tehran), `groups` per ecosystem with `patterns: ["*"]`, `commit-message.prefix: "chore"` with `include: scope` → for example `chore(deps): …`. **Problem**: `deps` is not an approved scope. Fix: set `prefix` per ecosystem: gomod → `chore(core)`, pip → `chore(ai)`, pub → `chore(app)`, github-actions + docker → `chore(ci)`. The governance regex then accepts them (FR-054).
- `uv`: Dependabot supports `package-ecosystem: "uv"` (GA 2025). Directory `/services/ai`.

## R13. Repo templates and labels

- **Decision**: `.github/pull_request_template.md`; `.github/ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml,config.yml}` (issue forms with a required domain dropdown → applies the label); `.github/CODEOWNERS` with team placeholders; `.github/labels.yml` synced by `EndBug/label-sync` (SHA-pinned, `delete-other-labels: false`). Domain label colors are taken from the Receipt stamp inks so issue boards match the design language: front = teal `0E7C86`, back = blue `2A3F9E`, devops = amber `A8480A`, ai = purple `6A3FA0`, design = green `1F7A4D`.
- The issue export step at the end of Sprint 1 planning (speckit-taskstoissues) depends on these labels existing. Until 002 is implemented, the export creates them itself from this file.

## R14. Workflow hardening

- All `uses:` pinned to a 40-char SHA with a `# vX.Y.Z` comment; Dependabot keeps them fresh.
- `permissions: contents: read` at the top. Per-job extras: publish → `packages: write`, `id-token: write`, `attestations: write`, `security-events: write`; security → `security-events: write`.
- `persist-credentials: false` on every `actions/checkout`.
- `concurrency: group: ci-${{ github.workflow }}-${{ github.ref }}`, `cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}`.
- No `pull_request_target`. Fork PRs get read-only tokens and no secrets by default.
- `timeout-minutes` on every job (default 20, mobile 30).

## R15. Releases and changelog

- **Decision**: `googleapis/release-please-action` (SHA-pinned) with `release-type: simple`, one version for the monorepo, `CHANGELOG.md` at the root, and `changelog-sections` mapping CC types. Release commits use `chore(ci): release X.Y.Z`, which the governance regex accepts. The tag `vX.Y.Z` triggers `publish.yml` semver tags.
- **Alternatives**: `git-cliff` + manual tags (more manual steps). semantic-release (Node toolchain).

## R16. OWASP ZAP

- **Decision**: In `nightly.yml`, run `make stack-up`, then `zaproxy/action-api-scan` (SHA-pinned) with `format: openapi`, target `http://localhost:8080/api/docs/openapi.yaml`, and `zaproxy/action-baseline` on `http://localhost:8080/`. Rules config `.zap/rules.tsv` marks known false positives (with a reason). Both write HTML + Markdown reports as artifacts. `allow_issue_writing: false` (no auto issues). The sprint-end copy goes to `docs/security/zap/YYYY-MM-DD.md` via a `[devops]` task.

## R17. Image size comparison

- **Decision**: `deploy/docker/core.single-stage.Dockerfile` and `ai.single-stage.Dockerfile` (not published) exist only to measure. `make image-size-report` builds both variants and writes a Markdown table (`docker image inspect --format '{{.Size}}'`) to `deploy/docker/README.md` between marker comments.
