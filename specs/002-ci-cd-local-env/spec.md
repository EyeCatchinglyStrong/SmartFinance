# Feature Specification: CI/CD, Containers, Local Environment & Repo Governance

**Feature Branch**: `002-ci-cd-local-env` (implementation on `sprint1/chore/ci-cd-local-env`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "CI/CD pipeline setup and linter setup in CI, plus repo governance and security scanning. CD scope is build and push images only (no deploy). Includes containers and a local Compose environment."

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: Not applicable — no user-facing behavior.
- **Receipt design-system elements used**: Not applicable
- **Design-system additions required**: None
- **Human designer approval**: Not applicable
- **Approver and date**: Not applicable
- **Approval evidence**: Not applicable

## Context

Feature 001 makes every check runnable locally through `make` targets. This feature runs those same checks automatically on every pull request, builds container images for every service, gives every engineer one command to start the full backend stack locally, and sets repo rules (templates, code owners, labels, secret and dependency scanning) so reviews are consistent. Deployment to a server or cluster is a later feature. Here, "CD" means images are built, scanned, and published on every merge to `main`.

Users: all engineers (PR authors and reviewers), the DevOps owner, and course graders who look for CI evidence.

## Clarifications

### Session 2026-11-06

Resolved with project defaults (from the Sprint 1 planning session, `architecture.md` §12, and the rubric):

- Q: Where are images published? → A: GitHub Container Registry (GHCR) under the repo owner, tagged with the full git SHA and `main`; release tags `vX.Y.Z` also get the semver tag. No deploy step.
- Q: What does "dockerize the frontend" mean for a mobile app? → A: A container that builds the Android APK reproducibly. CI uploads the debug APK as a workflow artifact on every PR and the release APK (unsigned) on `main`. No mobile image is pushed to the registry.
- Q: Does local Compose include a reverse proxy? → A: Yes. An Nginx edge in front of core-api adds security headers and a CORS policy, matching the later VPS layout. HTTPS is out of scope locally.
- Q: Which checks block a merge? → A: All PR jobs in FR-010 are required. The AI-eval gate is only declared here; feature 007 adds the eval suite.
- Q: Who reviews? → A: At least 1 approving human review per PR, with code owners per area (`architecture.md` §12.3 policy).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every pull request is checked automatically (Priority: P1)

A PR author opens a pull request and, within minutes, sees separate pass/fail checks for backend, AI service, mobile app, contracts, and security. Only the checks for parts they changed do heavy work. A failure links straight to the failing step.

**Why this priority**: The rubric's CI items and the constitution's quality gates (Art. VI §2) depend on it, and every later feature merges through it.

**Independent Test**: Open three PRs: docs only, backend only, and one that breaks a proto field. Check which jobs run, how long they take, and that the proto PR is blocked.

**Acceptance Scenarios**:

1. **Given** a PR that changes only `services/core/`, **When** CI runs, **Then** backend lint, tests, integration tests, and archtest run; AI and mobile jobs report success without doing heavy work; contract and security jobs always run.
2. **Given** a PR that removes a field from a published proto message or REST schema, **When** CI runs, **Then** the contract job fails and names the breaking change.
3. **Given** a PR whose committed generated code is stale, **When** CI runs, **Then** the generated-code check fails and shows the diff.
4. **Given** a PR whose branch name does not match `sprint<N>/<type>/<short-description>` or whose commits are not Conventional Commits with an approved scope, **When** CI runs, **Then** the governance job fails with the expected pattern.
5. **Given** a PR from a fork, **When** CI runs, **Then** no repository secrets are exposed and no publish step runs.
6. **Given** any job fails, **When** the author opens the check, **Then** the failing step's name and log are shown, and test and coverage reports are attached as artifacts.

---

### User Story 2 - One command starts the backend stack locally (Priority: P1)

An engineer runs one command and gets PostgreSQL (with the vector extension), Redis, RabbitMQ, the migration job, core-api, core-worker, and the AI service, all healthy, with core-api reachable through the local Nginx edge.

**Why this priority**: Backend, AI, and mobile engineers all need a running backend from feature 005 on. CI integration tests reuse the same definitions.

**Independent Test**: On a machine with only Docker, run the stack start command, wait for it to report healthy, then hit `/readyz` through the edge and call the AI Ping through core.

**Acceptance Scenarios**:

1. **Given** Docker is installed, **When** the engineer runs the stack-up command, **Then** all services start in dependency order (database → migrations → APIs) and report healthy within 3 minutes on the SC-002 baseline machine from feature 001.
2. **Given** the stack is running, **When** the engineer requests `/api/readyz` through the edge, **Then** it returns ready with database and AI both `ok`.
3. **Given** a service process crashes, **When** it exits, **Then** it restarts automatically (`unless-stopped`) without manual action.
4. **Given** the stack is running, **When** the engineer inspects the published ports, **Then** only the edge (HTTP) and optional admin UIs for RabbitMQ and the database (bound to localhost) are exposed; the AI service ports are not exposed to the host.
5. **Given** the engineer runs the stack-down command with the reset option, **Then** all data volumes are removed and the next start is clean.

---

### User Story 3 - Merges to main publish scanned images (Priority: P2)

When a PR merges to `main`, CI builds a small multi-stage image for core-api/core-worker/core-migrate and for the AI service, scans them for known vulnerabilities, and publishes them tagged by commit. A release tag publishes semver tags too.

**Why this priority**: Unblocks a later deploy feature and earns the rubric's Docker and multi-stage items. Nothing runs these images in production yet.

**Independent Test**: Merge a trivial change. Check that the registry shows new images tagged with the commit SHA, that their size is reported in the job summary, and that a vulnerability report is attached.

**Acceptance Scenarios**:

1. **Given** a merge to `main`, **When** the publish workflow runs, **Then** images `core` (one image, three entry points) and `ai` are pushed with tags `<full-sha>` and `main`.
2. **Given** an image has a vulnerability of severity CRITICAL with an available fix, **When** it is scanned, **Then** the publish job fails before pushing.
3. **Given** a git tag `vX.Y.Z` is pushed, **When** the publish workflow runs, **Then** the same images also get tags `X.Y.Z` and `X.Y`.
4. **Given** the publish job finishes, **Then** its summary lists each image's compressed size, and the core image is under 40 MB.
5. **Given** any image, **When** inspected, **Then** it runs as a non-root user, has no shell or package manager in the final stage for Go, and carries OCI labels for source repo, revision, and creation time.

---

### User Story 4 - Repo rules make reviews consistent (Priority: P2)

A contributor opening an issue or PR gets a template asking for the linked spec task, domain tag, testing evidence, and invariant check. Code owners are requested automatically by area. Labels exist for every domain tag and feature. Secrets and vulnerable dependencies are caught before merge.

**Why this priority**: Covers rubric items for PR process, issue tracking, and dependency scanning, and prepares the GitHub issue export at the end of Sprint 1 planning.

**Independent Test**: Open a new PR and issue in the GitHub UI, check the templates and auto-requested reviewers, and push a commit containing a fake secret pattern on a test branch.

**Acceptance Scenarios**:

1. **Given** a new PR, **When** it is opened, **Then** the description is pre-filled with sections: linked task (`specs/NNN/tasks.md` ID + issue), domain tag, what/why, tests run, invariants touched (INV-1…10), screenshots for `[front]`.
2. **Given** a PR that touches `services/core/**`, **Then** the backend code owners are requested; likewise for AI, mobile, devops/CI, contracts, and design paths.
3. **Given** the repository, **Then** labels exist for `front`, `back`, `devops`, `ai`, `design`, one `feature:NNN-name` label per Sprint 1 feature, `type:bug|task|spike`, and `priority:P1|P2|P3`, created from a committed definition file.
4. **Given** a commit containing a high-entropy secret or a known token pattern, **When** CI runs, **Then** the secret-scan job fails and names the file and line (not the secret value).
5. **Given** a dependency with a known vulnerability in Go, Python, or Dart lockfiles, **When** CI runs, **Then** the dependency-scan job reports it, and it fails the PR for severity HIGH or above with a fix available.
6. **Given** dependency updates are available, **Then** an automated weekly update PR is opened per ecosystem (Go modules, uv/pip, pub, GitHub Actions, Docker base images), grouped to at most one PR per ecosystem per week.

---

### User Story 5 - CI itself is safe and maintainable (Priority: P3)

The DevOps owner can trust that workflows can't be hijacked: actions are pinned, permissions are least-privilege, untrusted input never reaches a shell, and the workflow files pass an automated security audit.

**Why this priority**: Prevents supply-chain and injection issues (rubric security items), but it hardens rather than enables features.

**Independent Test**: Run the workflow security linters locally and in CI against `.github/workflows/`. Inspect the token permissions shown in a run.

**Acceptance Scenarios**:

1. **Given** any workflow, **Then** every third-party action is pinned to a full commit SHA with a version comment.
2. **Given** any workflow, **Then** top-level `permissions` is read-only by default, and only the publish job gets `packages: write`.
3. **Given** a workflow that uses PR titles, branch names, or commit messages, **Then** they are passed through environment variables, never interpolated directly into `run:` scripts.
4. **Given** the workflow directory, **When** the workflow linter and security auditor run, **Then** both report zero findings.

### Edge Cases

- A PR changes only `docs/` or `specs/`: heavy jobs skip, but required checks still report success so the PR can merge.
- `main` has no prior proto or OpenAPI version yet (the first contract PR): breaking checks pass with an "initial version" note instead of failing.
- The image registry or the vulnerability database is unreachable: the publish job fails and retries once. PR jobs that do not publish are not blocked by registry outages.
- A dependency mirror is slow or blocked from Iran-hosted runners: jobs use GitHub-hosted runners, and caches are keyed on lockfile hashes so repeat runs avoid downloads.
- A flaky integration test: it is not auto-retried. Failures surface so flakiness gets fixed.
- An engineer's machine already uses port 5432 or 8080: Compose ports are configurable through a committed `.env.example`.
- Two PRs push at once: concurrency groups cancel superseded runs on the same branch, but never on `main`.

## Requirements *(mandatory)*

### Functional Requirements

**PR pipeline**

- **FR-001**: CI MUST run on every pull request to `main` and every push to `main`, calling the same `make` targets defined by feature 001 (no duplicated check logic in workflow files).
- **FR-002**: CI MUST detect which areas changed (`services/core`, `services/ai`, `apps/mobile`, `proto` + `services/core/api`, `.github` + `deploy` + `Makefile`) and skip heavy work for unchanged areas while still reporting each required check.
- **FR-003**: The backend job MUST run format check, lint, unit tests with coverage, archtest, and integration tests against service containers for PostgreSQL 16 (with pgvector).
- **FR-004**: The AI job MUST run ruff format check, ruff lint, mypy strict, and pytest with coverage.
- **FR-005**: The mobile job MUST run `dart format` check, `flutter analyze`, the design-token guard, `flutter test` with coverage, and build a debug APK uploaded as an artifact. Emulator integration tests run on `main` and nightly, not on every PR.
- **FR-006**: The contracts job MUST run `buf lint`, `buf breaking` against `main`, OpenAPI validation, `oasdiff breaking` against `main`'s `openapi.yaml`, and the generated-code drift check.
- **FR-007**: Coverage reports (HTML + machine-readable) MUST be uploaded as artifacts, summarized in the job summary, and uploaded to Codecov when a `CODECOV_TOKEN` secret is configured (rubric #52). The job MUST fail if a service is below the floors in feature 001 SC-008 (money kernel ≥ 95%, overall ≥ 75% per service).
- **FR-008**: A governance job MUST validate the PR branch name pattern `^sprint[0-9]+/(feat|fix|docs|spec|refactor|test|chore)/[a-z0-9-]+$` (or `main` / `hotfix/*`), every commit header against Conventional Commits with scopes `core|ai|app|proto|spec|docs|ci`, and header length ≤ 72.
- **FR-009**: Superseded runs on the same PR branch MUST be cancelled automatically; runs on `main` MUST never be cancelled.
- **FR-010**: Required status checks for merging to `main`: `governance`, `contracts`, `backend`, `ai`, `mobile`, `security`, `workflow-lint`. An `ai-eval` check MUST be declared (no-op pass until feature 007 adds the suite). A final `ci-ok` aggregator job MUST pass only when every job above passed or was skipped as unaffected; branch protection requires `ci-ok`.

**Containers**

- **FR-020**: The core service MUST build from one multi-stage Dockerfile into one image containing the `api`, `worker`, and `migrate` binaries, on a distroless static non-root base.
- **FR-021**: The AI service MUST build from a multi-stage Dockerfile on a slim Python 3.12 base using `uv sync --frozen`, running as a non-root user.
- **FR-022**: A mobile build Dockerfile MUST produce the Android APK reproducibly with the pinned Flutter and Java versions from `.tool-versions`.
- **FR-023**: Every image MUST carry OCI labels `org.opencontainers.image.source`, `.revision`, `.created`, and MUST define a `HEALTHCHECK` (or, for distroless, document the probe used by Compose).
- **FR-025**: Images MUST NOT contain secrets or environment-specific values. All configuration is read at runtime from environment variables (rubric #18, #24).
- **FR-026**: Dockerfile base images MUST be pinned by tag plus `@sha256` digest and kept current by Dependabot's docker ecosystem.
- **FR-024**: A root `.dockerignore` MUST exclude VCS data, local env files, build output, caches, and `.agents/`.

**Local environment**

- **FR-030**: A Compose file MUST define: postgres (16 + pgvector) with `scripts/db/bootstrap.sql` as init, redis, rabbitmq (with management UI), `core-migrate` (one-shot, must succeed before APIs start), `core-api`, `core-worker`, `ai-api`, and an `edge` Nginx proxy.
- **FR-031**: Every long-running service MUST have a healthcheck and `restart: always` (rubric #42). Dependents MUST wait on `service_healthy` / `service_completed_successfully`.
- **FR-032**: Only the edge MUST be published on all interfaces. The edge listens on port 80 inside the container (host port configurable, default 8080), routes `/api/` to core-api with the prefix stripped, and serves `/` from a static web root (placeholder page until the admin web exists), so core-api is never reachable directly (rubric #19, #22). Database, Redis, and RabbitMQ management ports MUST bind to `127.0.0.1` only. The AI service MUST NOT publish any host port (INV-4).
- **FR-033**: The edge MUST add security headers (`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, a restrictive `Content-Security-Policy` for `/docs`, `Strict-Transport-Security` only when TLS is on), MUST hide server version tokens, and MUST apply the CORS policy: no browser origins allowed by default (the mobile app is not a browser), with an allow-list env var for the future admin web. For allowed origins, preflight `OPTIONS` MUST answer 204 with explicit `Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE`, `Access-Control-Allow-Headers: Authorization, Content-Type, Accept-Language, X-Request-Id, Idempotency-Key`, and `Access-Control-Max-Age: 600`. A wildcard `*` origin MUST never be used (rubric #35).
- **FR-034**: All config MUST come from env files: a committed `deploy/compose/.env.example` with safe dev defaults and no real secrets. Real `.env` files are git-ignored.
- **FR-035**: `make stack-up`, `make stack-down`, `make stack-reset` (removes volumes), `make stack-logs`, and `make stack-ps` MUST wrap Compose.
- **FR-036**: CI backend integration tests MAY use service containers or Compose, but MUST use the same image versions as `deploy/compose/` (single source for image tags).

**Publish (CD, images only)**

- **FR-040**: On push to `main` and on tags `v*.*.*`, a publish workflow MUST build the `core` and `ai` images for `linux/amd64`, scan them, and push to GHCR with tags `<full-sha>`, `main` (on main), and `X.Y.Z` + `X.Y` (on tags).
- **FR-041**: Images MUST be scanned before push. A CRITICAL vulnerability with an available fix MUST fail the job. The full report MUST be uploaded as SARIF to code scanning and as an artifact.
- **FR-042**: The publish job MUST write compressed (registry) image sizes to the job summary, and the job MUST fail if the core image exceeds 40 MB.
- **FR-043**: The publish job MUST generate an SBOM and build provenance attestation for each pushed image.
- **FR-045**: A release workflow MUST maintain a release PR from Conventional Commits (version bump + `CHANGELOG.md`). Merging it MUST create a `vX.Y.Z` tag and GitHub Release, which triggers FR-040 semver image tags, so release versions, git tags, and image tags always match (rubric #54).
- **FR-046**: `deploy/docker/README.md` MUST document each image's final size against a single-stage build of the same service, measured by a reproducible `make image-size-report` target (rubric #39).
- **FR-044**: On `main`, the release APK (unsigned, release mode) MUST be uploaded as a workflow artifact with 30-day retention.

**Governance & security**

- **FR-050**: The repo MUST include a PR template, issue templates (task, bug, spike) using issue forms, and `CODEOWNERS` mapping `services/core/**`, `services/ai/**`, `apps/mobile/**`, `proto/**` + `services/core/api/**` (co-owned by back and the consuming side), `.github/**` + `deploy/**` + `Makefile` (devops), and `docs/design-system/**` (design) to GitHub team or user handles provided by the team. Placeholders are allowed until handles are given.
- **FR-051**: Labels MUST be defined in a committed file (`.github/labels.yml`) and synced by a manual-dispatch workflow: domain labels `front|back|devops|ai|design` (each with a distinct color), `feature:001-…` through `feature:011-…`, `type:task|bug|spike`, `priority:P1|P2|P3`.
- **FR-052**: Secret scanning MUST run on every PR over the full diff and fail on findings, reporting file and line but never the secret value.
- **FR-053**: Dependency scanning MUST run per ecosystem (Go: `govulncheck`; Python: `pip-audit` on the uv lock export; Dart: OSV scan on `pubspec.lock`) and fail on HIGH or above with an available fix.
- **FR-054**: Automated dependency update PRs MUST be configured weekly for gomod, pip/uv, pub, github-actions, and docker, grouped per ecosystem. Update commits MUST use Conventional Commit headers (`chore(<scope>): bump …` with the matching scope). Because the bot cannot produce sprint branch names, the governance job MUST accept the bot's `dependabot/**` branch prefix and still validate its commit headers.
- **FR-055**: Static analysis (semgrep with Go, Python, and secrets rulesets) MUST run on PRs touching code and upload SARIF.
- **FR-057**: A nightly workflow MUST start the Compose stack and run an OWASP ZAP baseline scan against the edge (`/api/healthz`, `/api/docs`, and every path in `openapi.yaml` via the API scan mode). The HTML/Markdown report MUST be uploaded as an artifact, and a dated copy MUST be committed under `docs/security/zap/` at least once per sprint, with High findings fixed or justified (rubric #41).
- **FR-058**: `docs/security/dependency-review.md` MUST describe the scanners, severity policy, how to triage and suppress a finding (with expiry), and a log of reviewed findings (rubric #43).
- **FR-059**: The root `README.md` MUST summarize the branching strategy, merge rules, and required checks, and link to `docs/guidelines/git-workflow.md` (rubric #20).
- **FR-056**: `docs/guidelines/git-workflow.md` MUST document the required checks, the branch protection settings to apply on `main` (required checks from FR-010, 1 approving review, code-owner review, linear history, no force-push, squash or rebase merge only), and who applies them (repo admin).

**Workflow safety**

- **FR-060**: Every third-party action MUST be pinned to a full commit SHA with a trailing version comment.
- **FR-061**: Workflows MUST declare `permissions: contents: read` at the top level, and grant extra scopes only per job (`packages: write`, `id-token: write`, `attestations: write`, `security-events: write` where needed).
- **FR-062**: Untrusted event data (PR title, body, branch name, commit messages) MUST be passed through `env:` and quoted, never placed directly in `run:` expressions. No `pull_request_target` workflow may check out PR code.
- **FR-063**: A `workflow-lint` job MUST run `actionlint` and `zizmor` on `.github/workflows/` and fail on any finding.

### Key Entities

- **Workflow**: A CI definition (PR checks, publish, nightly, labels sync, dependency updates) with triggers, jobs, and permissions.
- **Required Check**: A named status that must pass before merging to `main`.
- **Image**: A built container artifact (`core`, `ai`) with tags, labels, size, SBOM, and scan report.
- **Compose Stack**: The local set of services, volumes, networks, and env defaults.
- **Label Set**: The committed list of issue/PR labels used by planning and the issue export.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A PR touching one service gets all required checks reported in under 12 minutes (p50 over the first 20 PRs), and a docs-only PR in under 3 minutes.
- **SC-002**: 100% of seeded "bad" PRs (breaking proto field, breaking REST field, stale generated code, bad branch name, non-conventional commit, fake secret, known-vulnerable dependency) are blocked.
- **SC-003**: The full local stack becomes healthy within 3 minutes of `make stack-up` on the baseline machine, after images are built once.
- **SC-004**: The published core image is under 40 MB compressed, and the AI image size is reported on every publish.
- **SC-005**: Workflow security audit and lint report 0 findings on `main`.
- **SC-006**: Every merge to `main` produces images with an SBOM, provenance, and a vulnerability report, with no manual step.

## Assumptions

- GitHub-hosted runners (`ubuntu-latest`) are used. The repo is on GitHub (`EyeCatchinglyStrong/SmartFinance`), and GHCR is available to it.
- Branch protection is applied by a repo admin in GitHub settings; this feature documents the exact settings rather than applying them through the API.
- Team GitHub handles for CODEOWNERS are not known yet. Placeholders (`@EyeCatchinglyStrong/<team>-team`) are committed and replaced when the team shares handles.
- Out of scope by the 2026-11-06 planning decision, with the rubric points this leaves open (see `specs/RUBRIC-COVERAGE.md`): deployment to staging/production and rollback (#6 partial), VPS provisioning (#5), domain + HTTPS (#23, #34), UFW (#33), Kubernetes (#36), Prometheus/Grafana (#37), DB backups (#38), Loki (#40).
- Feature 001's `make` targets, toolchain pins, and `scripts/db/bootstrap.sql` exist and are the only way CI runs checks.
- The AI eval gate is declared but empty until feature 007.
- Redis and RabbitMQ are started locally even though first used in features 005+, so the stack is complete from day one.
