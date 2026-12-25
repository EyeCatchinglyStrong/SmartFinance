---

description: "Task list for 002-ci-cd-local-env"
---

# Tasks: CI/CD, Containers, Local Environment & Repo Governance

**Input**: Design documents from `specs/002-ci-cd-local-env/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/README.md, quickstart.md. Feature 001 merged (Makefile targets, `.tool-versions`, `scripts/db/bootstrap.sql`, healthy services).

**Tests**: Required (Constitution Art. VI). Script logic gets shell tests first. Workflows and infrastructure are proven by the seeded bad-PR matrix and the quickstart checks.

**Organization**: Grouped by user story. Exactly one domain tag per task.

**Implementation branch**: `sprint1/chore/ci-cd-local-env` from fresh `main`.

## Design Gate *(required before `[front]` work)*

Not applicable. No user-facing screen.

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [ ] T001 [devops] Create directories `deploy/docker/`, `deploy/compose/{postgres,nginx/templates,nginx/html}/`, `scripts/ci/tests/`, `.github/{workflows,ISSUE_TEMPLATE}/`, `docs/security/zap/`
- [x] T002 [P] [devops] Add root `.dockerignore` excluding `.git`, `**/.env`, `**/node_modules`, `**/.venv`, `**/__pycache__`, `**/.dart_tool`, `**/build`, `.tools/`, `.agents/`, `dist/`, `**/coverage*`, `**/htmlcov` (FR-024)
- [ ] T003 [P] [devops] Add `deploy/compose/versions.env` with `POSTGRES_IMAGE=pgvector/pgvector:pg16@sha256:<digest>`, `REDIS_IMAGE=redis:7-alpine@sha256:<digest>`, `RABBITMQ_IMAGE=rabbitmq:3.13-management-alpine@sha256:<digest>`, `NGINX_IMAGE=nginx:1.27-alpine@sha256:<digest>`, `MIGRATE_IMAGE=migrate/migrate:v4@sha256:<digest>`, with digests resolved by `docker buildx imagetools inspect` at implementation time (FR-026, FR-036)
- [x] T004 [P] [devops] Add `deploy/compose/.env.example` with the keys in contracts §4, all values `dev-only-change-me` style placeholders, and confirm `.env` is git-ignored (FR-034, rubric #24)

---

## Phase 2: Foundational

- [ ] T005 [back] Add `healthcheck` subcommands to `services/core/cmd/api/main.go` (GET `http://127.0.0.1:${HTTP_ADDR port}/healthz`, 2 s timeout, exit 0/1, silent on success) and `services/core/cmd/worker/main.go` (exit 0 if the process's internal liveness flag is set), with tests in `services/core/cmd/api/healthcheck_test.go` (contracts §3)
- [x] T006 [P] [ai] Add `services/ai/src/smartfinance_ai/healthcheck.py` with `services/ai/tests/test_healthcheck.py`. Deviation: it is a `healthcheck` subcommand (`python -m smartfinance_ai healthcheck`), matching `migrate` / `seed` / `report`, and there is no internal HTTP health port — `ai-service` already answers the standard gRPC health protocol, so the probe is a Check call on loopback, and `ai-worker` serves nothing to call, so `--worker` reads a heartbeat file the consume loop refreshes while the AMQP connection is up. 2 s timeout, exit 0/1, silent on success.

**Checkpoint**: All binaries can self-check without a shell.

---

## Phase 3: User Story 4 - Repo rules make reviews consistent (Priority: P2, built first because US1's governance job uses its scripts)

**Goal**: Templates, CODEOWNERS, labels, governance scripts, Dependabot, security docs (FR-050–FR-059).

**Independent Test**: quickstart §5.

### Tests for User Story 4

- [ ] T007 [P] [US4] [devops] Write `scripts/ci/tests/check-branch-name_test.sh`: accepts `sprint1/feat/core-otp-provider`, `sprint12/chore/ci-cd-local-env`, `main`, `hotfix/x`, `dependabot/go_modules/services/core/x`; rejects `feature/foo`, `sprint1/feature/x`, `Sprint1/feat/x`, `sprint1/feat/Foo_Bar`, `feat/sprint1/x` (FR-008)
- [x] T008 [P] [US4] [devops] Write `scripts/ci/tests/check-commits_test.sh`: accepts `feat(core): add money allocation`, `chore(ci): release 0.2.0`, `fix(app)!: drop legacy route`, `docs: update adr index`; rejects `Update stuff`, `feat(deps): x` (scope not approved), `feat(core): Add x` (capitalized), headers > 72 chars; skips merge commits (FR-008, research R6)

### Implementation for User Story 4

- [x] T009 [US4] [devops] Implement `scripts/ci/check-branch-name.sh` (reads `$BRANCH_NAME` from the environment, never from argv interpolation) and `scripts/ci/check-commits.sh` (reads subjects from `git log --no-merges --format=%s "$BASE..HEAD"`), plus the `make ci-governance` target and a `commit-msg` stage hook in `.pre-commit-config.yaml`
- [ ] T010 [P] [US4] [devops] Write `.github/pull_request_template.md` with the six sections and checklist in contracts §6 (FR-050)
- [x] T011 [P] [US4] [devops] Write issue forms `.github/ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml}` (each with a required domain dropdown `front|back|devops|ai|design`, a feature dropdown `001`–`011`, a spec task ID field `T###`, and acceptance criteria) and `config.yml` (blank issues disabled) (FR-050)
- [x] T012 [P] [US4] [devops] Write `.github/CODEOWNERS` covering `services/core/**`, `services/ai/**`, `apps/mobile/**`, `proto/**` + `services/core/api/**` (back + consuming team), `.github/**` + `deploy/**` + `Makefile` + `scripts/**` (devops), `docs/design-system/**` (design), `specs/**` + `docs/architecture/**` (all leads), using placeholder teams `@EyeCatchinglyStrong/{backend,ai,frontend,devops,design}-team` (FR-050)
- [ ] T013 [P] [US4] [devops] Write `.github/labels.yml` with every label, color, and description in contracts §5 (FR-051)
- [ ] T014 [P] [US4] [devops] Write `.github/dependabot.yml`: weekly Saturday 06:00 Asia/Tehran; ecosystems `gomod` (`/services/core`, prefix `chore(core)`), `uv` (`/services/ai`, `chore(ai)`), `pub` (`/apps/mobile`, `chore(app)`), `github-actions` (`/`, `chore(ci)`), `docker` (`/deploy/docker`, `chore(ci)`); one group per ecosystem; open-PR limit 3 (FR-054, research R12)
- [x] T015 [P] [US4] [devops] Write `docs/security/dependency-review.md`: scanners and triggers (research R11 table), severity policy, triage steps, suppression format with owner + expiry date (`.trivyignore`, `osv-scanner.toml`, `pip-audit --ignore-vuln`, govulncheck has no suppression → fix or document), and an empty "Reviewed findings" log table (FR-058, rubric #43)
- [ ] T016 [US4] [devops] Add a "Required checks & branch protection" section to `docs/guidelines/git-workflow.md`: require `ci-ok`, 1 approving review, code-owner review, dismiss stale approvals, linear history, no force-push or deletion on `main`, squash or rebase merge only, applied by a repo admin; and add a short "Branching & merging" section to root `README.md` linking to it (FR-056, FR-059, rubric #15, #20)

**Checkpoint**: Repo meta files exist. Governance scripts pass their tests.

---

## Phase 4: User Story 1 - Every pull request is checked automatically (Priority: P1) 🎯 MVP

**Goal**: `ci.yml` with path-aware jobs and the `ci-ok` aggregator (FR-001–FR-010, FR-052, FR-053, FR-055, FR-060–FR-063).

**Independent Test**: quickstart §3 seeded bad-PR matrix: all blocked, docs-only PR green in < 3 min.

### Tests for User Story 1

- [ ] T017 [P] [US1] [devops] Write `scripts/ci/tests/contracts-breaking_test.sh` using a temp git repo: no `openapi.yaml` on base → exit 0 with "initial version"; field removed from a required list → non-zero; added optional field → 0 (research R5)

### Implementation for User Story 1

- [ ] T018 [US1] [devops] Implement `scripts/ci/contracts-breaking.sh` (buf breaking against `.git#branch=main,subdir=proto` with an initial-version check; oasdiff `breaking --fail-on ERR` against `git show origin/main:services/core/api/openapi.yaml`) and the `make contracts-breaking` target
- [ ] T019 [US1] [devops] Write `.github/workflows/ci.yml` skeleton: triggers `pull_request` (branches `main`) + `push` (branches `main`); top-level `permissions: contents: read`; `concurrency` per research R14; job `changes` with SHA-pinned `dorny/paths-filter` outputs `core|ai|mobile|contracts|ci` (contracts or ci true ⇒ all); every `actions/checkout` with `persist-credentials: false` and `fetch-depth: 0` where git history is needed; `timeout-minutes` on every job (FR-001, FR-002, FR-009, FR-060, FR-061)
- [x] T020 [US1] [devops] Add job `governance` to `ci.yml`: passes `github.head_ref` and the base SHA through `env:` into `scripts/ci/check-branch-name.sh` and `check-commits.sh`; skips the branch check on `push` events (FR-008, FR-062)
- [x] T021 [US1] [devops] Add job `contracts` to `ci.yml`: mise toolchain → `make proto-lint`, OpenAPI validation, `make contracts-breaking`, `make check-generated`; on failure, print `git diff --stat` and upload the diff as an artifact (FR-006)
- [ ] T022 [US1] [devops] Add job `backend` to `ci.yml` (if `core`): `services.postgres` with `${{ env.POSTGRES_IMAGE }}` loaded from `deploy/compose/versions.env` in a prior step, healthcheck options, bootstrap SQL step, then `make core-format-check core-lint core-test core-coverage core-test-integration` with `CORE_DATABASE_URL`; upload `coverage.out`, `coverage.html`, and JUnit XML (`gotestsum --junitfile`) as artifacts; write the coverage summary to `$GITHUB_STEP_SUMMARY` (FR-003, FR-007, FR-036)
- [x] T023 [US1] [devops] Add job `ai` to `ci.yml` (if `ai`): mise → `make ai-format-check ai-lint ai-test ai-coverage`; upload `htmlcov/` and `coverage.xml` + JUnit XML (FR-004, FR-007)
- [x] T024 [US1] [devops] Add job `mobile` to `ci.yml` (if `mobile`): mise (Flutter + Java) with pub and Gradle caches → `make mobile-format-check mobile-lint mobile-test` (`flutter test --coverage`) → `flutter build apk --debug` → upload `build/app/outputs/flutter-apk/app-debug.apk` and `coverage/lcov.info` (+ HTML via `genhtml`) as artifacts (FR-005, FR-007)
- [x] T025 [US1] [devops] Add Codecov upload steps to `backend`, `ai`, and `mobile`, guarded by `if: env.CODECOV_TOKEN != ''` with the token mapped from secrets into `env` (so fork PRs skip cleanly), with flags `core`, `ai`, `mobile` (FR-007, rubric #52)
- [ ] T026 [US1] [devops] Add job `security` to `ci.yml` with `permissions: contents: read, security-events: write`: gitleaks with `--redact` on the PR diff range; semgrep `p/golang p/python p/secrets` with SARIF upload; `govulncheck ./...` when `core`; `scripts/ci/dep-scan-python.sh` (uv export → pip-audit JSON → fail on HIGH+ with fix) when `ai`; osv-scanner on `apps/mobile/pubspec.lock` when `mobile` (FR-052, FR-053, FR-055)
- [ ] T027 [P] [US1] [devops] Implement `scripts/ci/dep-scan-python.sh` with a test fixture lock in `scripts/ci/tests/dep-scan-python_test.sh` (one known-vulnerable pinned package → non-zero) (FR-053)
- [x] T028 [US1] [devops] Add jobs `workflow-lint` (actionlint + `zizmor --min-severity medium .github/workflows`, both pinned) and `ai-eval` (no-op step printing "eval suite arrives in feature 007", runs only if `ai`) to `ci.yml` (FR-010, FR-063)
- [x] T029 [US1] [devops] Add job `ci-ok` to `ci.yml`: `needs` every job above, `if: always()`, fails when any needed job's result is `failure` or `cancelled`, passes on `success` or `skipped` (FR-010, research R1)
- [ ] T030 [US1] [devops] Run the seeded bad-PR matrix from quickstart §3 on throwaway branches `sprint1/test/ci-seed-<n>`; record each PR link and outcome in `specs/002-ci-cd-local-env/quickstart.md` under "Seed results"; close the PRs (SC-001, SC-002)

**Checkpoint**: PRs are gated. Branch protection can be turned on (T016 settings).

---

## Phase 5: User Story 2 - One command starts the backend stack locally (Priority: P1)

**Goal**: Compose stack with Nginx edge (FR-030–FR-036).

**Independent Test**: quickstart §1.

### Implementation for User Story 2

- [ ] T031 [US2] [devops] Write `deploy/docker/core.Dockerfile` (multi-stage per research R7: builder `golang:1.24-bookworm@sha256:…` with `CGO_ENABLED=0 -trimpath -ldflags "-s -w -X main.version=${VERSION}"` building `api`, `worker`, `migrate`; final `gcr.io/distroless/static-debian12:nonroot@sha256:…` with `/app/{api,worker,migrate}`, `/app/migrations`, `USER nonroot`, `ENTRYPOINT ["/app/api"]`; OCI labels from build args) (FR-020, FR-023, FR-025, FR-026)
- [ ] T032 [P] [US2] [devops] Write `deploy/docker/ai.Dockerfile` (builder `ghcr.io/astral-sh/uv:python3.12-bookworm-slim@sha256:…` with `uv sync --frozen --no-dev --no-editable`; runtime `python:3.12-slim-bookworm@sha256:…`, venv copied, `USER 10001`, `HEALTHCHECK CMD python -m smartfinance_ai.healthcheck`, `CMD ["python","-m","smartfinance_ai"]`, OCI labels) (FR-021, FR-023, FR-025, FR-026)
- [ ] T033 [US2] [devops] Write `deploy/compose/postgres/01-bootstrap.sh`, which runs `scripts/db/bootstrap.sql` with `psql -v sf_core_password="$SF_CORE_PASSWORD" -v sf_core_app_password="$SF_CORE_APP_PASSWORD" -v sf_ai_password="$SF_AI_PASSWORD" -v sf_ai_app_password="$SF_AI_APP_PASSWORD"` (passwords never echoed)
- [ ] T034 [US2] [devops] Write `deploy/compose/nginx/templates/default.conf.template` per research R10 and FR-032/FR-033: `listen 80`, `server_tokens off`, `/api/` → `http://core-api:8080/` (prefix stripped, `X-Request-Id` passed or set from `$request_id`), `/` → `/usr/share/nginx/html`, security headers with `always`, HSTS only when `$https = on`, CORS `map` on `${CORS_ALLOWED_ORIGINS}` with 204 preflight for allowed origins (explicit methods, headers, max-age 600) and 403 for others, `client_max_body_size 1m`, JSON access log without query strings; plus `deploy/compose/nginx/html/index.html` (static placeholder, no external assets)
- [ ] T035 [US2] [devops] Write `deploy/compose/compose.yaml` per research R9 table: project `smartfinance`; networks `edge` and `backend`; volumes `pgdata`, `redisdata`, `rmqdata`; image tags from `versions.env`; `core-migrate` (`/app/migrate up` as `sf_core`, `restart: "no"`) and `ai-migrate` (`migrate/migrate` image from `versions.env`, `services/ai/migrations` mounted read-only, as `sf_ai`) gated on postgres `service_healthy`; `ai-api` gated on `ai-migrate` completing; runtime services connect as `sf_core_app` / `sf_ai_app`; `core-api` and `core-worker` gated on `core-migrate` `service_completed_successfully` and redis/rabbitmq healthy; `ai-api` with **no** `ports`; `edge` on both networks; healthchecks per contracts §3; `restart: always` on every long-running service; host ports bound to `127.0.0.1` except edge (FR-030, FR-031, FR-032, rubric #19, #42)
- [ ] T036 [US2] [devops] Add `make stack-up` (`docker compose … up -d --build --wait --wait-timeout 180`), `stack-down`, `stack-reset` (`down -v`), `stack-logs`, `stack-ps`, and `images` targets to the root `Makefile` (FR-035, contracts §2)
- [ ] T037 [US2] [devops] Update `docs/architecture/architecture.md` §12.1 (Local row) from `restart: unless-stopped` to `restart: always`, and add a "Local stack" section to `CONTRIBUTING.md` (stack commands, ports, `.env` copy step, how to reset)
- [ ] T038 [US2] [devops] Run quickstart §1 on the baseline machine; record time-to-healthy and the port listing in `specs/002-ci-cd-local-env/quickstart.md` under "Measured" (SC-003)

**Checkpoint**: `make stack-up` gives a healthy stack, and only the edge is exposed.

---

## Phase 6: User Story 3 - Merges to main publish scanned images (Priority: P2)

**Goal**: Images published with scan, size gate, SBOM, provenance, and semver releases (FR-040–FR-046, FR-022).

**Independent Test**: quickstart §2 and §4.

### Tests for User Story 3

- [ ] T039 [P] [US3] [devops] Write `scripts/ci/tests/image-size-gate_test.sh` with a stubbed `docker buildx imagetools inspect` JSON: 39 MB → pass, 41 MB → fail with the size in the message (FR-042)

### Implementation for User Story 3

- [x] T040 [US3] [devops] Implement `scripts/ci/image-size-gate.sh <image-ref> <max-mb>` (sums compressed layer sizes from the manifest; prints a Markdown row for the job summary)
- [x] T041 [US3] [devops] Write `.github/workflows/publish.yml`: triggers `push` to `main` and tags `v*.*.*`; top-level `contents: read`; job `images` (matrix `core`, `ai`) with `packages: write`, `id-token: write`, `attestations: write`, `security-events: write`; `docker/metadata-action` tags and labels per research R8; build with `load: true` → Trivy (CRITICAL with fix ⇒ fail; full SARIF uploaded) → size gate (core 40 MB) → push with `provenance: mode=max`, `sbom: true` → `actions/attest-build-provenance`; GHCR login with `GITHUB_TOKEN`; concurrency never cancels (FR-040–FR-043)
- [ ] T042 [P] [US3] [front] Write `deploy/docker/mobile-build.Dockerfile` on `ghcr.io/cirruslabs/flutter:<pinned>@sha256:…` that runs `flutter pub get` and `flutter build apk --${BUILD_MODE}` and exports the APK through a `scratch` stage for `docker buildx build --output type=local,dest=dist`; add `make apk` (FR-022)
- [x] T043 [US3] [devops] Add job `apk-release` to `publish.yml` (main only): build the release APK via `deploy/docker/mobile-build.Dockerfile` (`BUILD_MODE=release`, unsigned) and upload it as an artifact with `retention-days: 30` (FR-044)
- [x] T044 [US3] [devops] Add release-please: `.github/workflows/release.yml` (SHA-pinned `googleapis/release-please-action`, `contents: write`, `pull-requests: write` only in that job), `release-please-config.json` (`release-type: simple`, changelog sections feat/fix/perf/refactor/docs), `.release-please-manifest.json` starting at `0.1.0`, empty `CHANGELOG.md` header (FR-045, rubric #54)
- [ ] T045 [P] [US3] [devops] Write measurement-only `deploy/docker/core.single-stage.Dockerfile` and `ai.single-stage.Dockerfile`, the `make image-size-report` target, and `deploy/docker/README.md` with marker comments for the generated table plus an explanation of each stage (FR-046, rubric #39)
- [ ] T046 [US3] [devops] Merge a trivial change and tag `v0.1.0` (via the release PR); verify quickstart §4 (GHCR tags, attestation verify, SARIF in code scanning) and record links in quickstart.md "Measured" (SC-004, SC-006)

**Checkpoint**: Every merge publishes traceable images. Releases are versioned.

---

## Phase 7: User Story 5 - CI itself is safe and maintainable (Priority: P3)

**Goal**: Workflow hardening verified, plus nightly security scans (FR-057, FR-060–FR-063).

**Independent Test**: quickstart §5. actionlint + zizmor report 0 findings.

- [ ] T047 [US5] [devops] Write `.github/workflows/nightly.yml` (cron `30 2 * * *` + `workflow_dispatch`, `contents: read`): (a) `make stack-up`, then the ZAP API scan on `/api/docs/openapi.yaml` and the ZAP baseline on `/`, with `.zap/rules.tsv`, HTML + Markdown reports uploaded; (b) full govulncheck, pip-audit, and osv-scanner over all lockfiles; (c) Android emulator integration tests (`reactivecircus/android-emulator-runner`, API 26 and 34) running `apps/mobile/integration_test/` (FR-005, FR-053, FR-057)
- [ ] T048 [P] [US5] [devops] Write `.zap/rules.tsv` (start empty except documented false positives) and `docs/security/zap/README.md` explaining how to read reports and the per-sprint commit rule (FR-057)
- [ ] T049 [P] [US5] [devops] Write `.github/workflows/labels.yml` (`workflow_dispatch` + push to `main` touching `.github/labels.yml`; SHA-pinned `EndBug/label-sync` with `delete-other-labels: false`; `issues: write` in the job only) (FR-051)
- [ ] T050 [US5] [devops] Audit every workflow: confirm every `uses:` is SHA-pinned with a version comment, no `${{ github.event.* }}` appears inside `run:`, there is no `pull_request_target`, and per-job permissions match FR-061; run `actionlint` and `zizmor` locally until clean, then run the `agentic-actions-auditor` skill and `fp-check` on any findings (FR-060–FR-063, SC-005)

---

## Phase 8: Polish & Cross-Cutting

- [ ] T051 [devops] Run the nightly workflow once manually; commit the first ZAP report to `docs/security/zap/2026-MM-DD.md`, and fix or justify every High finding in `docs/security/dependency-review.md` (rubric #41)
- [ ] T052 [P] [devops] Update `CLAUDE.md` "Commands" with `make stack-*`, `make images`, `make apk`, `make contracts-breaking`, `make ci-governance`
- [ ] T053 [devops] Run the `labels.yml` workflow once so labels exist before the Sprint 1 issue export; replace CODEOWNERS placeholders once the team gives GitHub handles (open a `type:task` issue if handles are still missing)
- [ ] T054 [P] [devops] Update `specs/RUBRIC-COVERAGE.md` rows #6, #15, #18–#20, #22, #24, #25, #32, #35, #39, #41–#43, #52, #54, #56 from Planned to Done with links to the evidence (workflow runs, reports, README sections)

---

## Phase 9: Sprint 1 Review Remediation (`docs/reviews/sprint1-comprehensive-review.md`)

- [x] T055 [P] [US1] [devops] Run `gofmt -s -w` on all 16 unformatted Go files in `services/core/`, enable `gofmt`/`goimports` formatters in `services/core/.golangci.yml`, make CI format check blocking in `.github/workflows/ci.yml`, add `services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json` to `Makefile` `check-generated`, and update `scripts/agent/bootstrap.sh` fallback to `golangci-lint` v2 (Review M-4, M-6)

---

## Dependencies & Execution Order

- Setup → Foundational (T005 and T006 need 001's binaries) → US4 → US1 → US2 → US3 → US5 → Polish.
- US1 depends on US4 (governance scripts T009) and 001's `make` targets.
- US2's Dockerfiles (T031, T032) are also used by US3; US3 depends on T031/T032.
- T047 (nightly ZAP) depends on US2 (stack). T047(c) depends on 001 T070 (emulator test).
- T053 is needed before the Sprint 1 GitHub issue export **only if** the export does not create labels itself (it does; see the export step).

```text
Setup → Foundational → US4 → US1 ──→ US5 → Polish
                         └→ US2 → US3 ─┘
```

### Parallel Opportunities

- T002–T004; T007–T008; T010–T015 (all different files).
- US2 Dockerfiles (T031, T032) and US3 mobile Dockerfile (T042, `[front]`) in parallel.
- Within US1, T027 alongside the ci.yml jobs (different files).

## Parallel Example: User Story 4

```bash
Task: "T010 PR template"   Task: "T011 issue forms"   Task: "T012 CODEOWNERS"
Task: "T013 labels.yml"    Task: "T014 dependabot.yml" Task: "T015 dependency-review.md"
```

## Implementation Strategy

1. **MVP**: Setup → Foundational → US4 → US1, so PRs are gated. Turn on branch protection right away.
2. US2: local stack (unblocks 005+ backend/mobile integration).
3. US3: publish and releases.
4. US5 + Polish: nightly scans, ZAP report, rubric map update.

## Notes

- One GitHub issue per task at export: labels `devops`/`back`/`ai`/`front` + `feature:002-ci-cd-local-env`, milestone `002 ci-cd-local-env`.
- Never print secrets in logs. Use `env:` mapping and `::add-mask::` for any derived secret.
