# Implementation Plan: CI/CD, Containers, Local Environment & Repo Governance

**Branch**: `002-ci-cd-local-env` (implementation on `sprint1/chore/ci-cd-local-env`, cut from `main` after 001 merges) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/002-ci-cd-local-env/spec.md`

## Summary

Run feature 001's `make` targets on every PR through one GitHub Actions workflow with path-aware jobs and a `ci-ok` aggregator. Build multi-stage, non-root images (`core` with three Go binaries on distroless, `ai` on python-slim + uv) plus a reproducible APK build container. Scan with Trivy and publish to GHCR with SBOM and provenance on merges to `main`. Provide a Compose stack (Postgres+pgvector, Redis, RabbitMQ, migrate job, core-api, core-worker, ai-api, Nginx edge) behind `make stack-*`. Add repo governance (templates, CODEOWNERS, labels, Dependabot) and security scanning (gitleaks, govulncheck, pip-audit, OSV, semgrep, actionlint, zizmor). No deployment. Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: GitHub Actions YAML, Dockerfile (BuildKit), Compose spec, Nginx config, POSIX sh

**Primary Dependencies**: `jdx/mise-action`, `dorny/paths-filter`, `docker/{setup-buildx,metadata,build-push,login}-action`, `aquasecurity/trivy-action`, `actions/attest-build-provenance`, `github/codeql-action/upload-sarif`, `gitleaks`, `govulncheck`, `pip-audit`, `osv-scanner`, `semgrep`, `actionlint`, `zizmor`, `oasdiff`, `buf`, `EndBug/label-sync`, Dependabot

**Storage**: Compose named volumes `pgdata`, `redisdata`, `rmqdata`; GHCR for images; Actions artifacts for APKs and reports

**Testing**: Seeded bad-PR matrix (quickstart §3), shell tests for governance scripts, `docker compose up --wait` as a stack test (nightly in CI)

**Target Platform**: GitHub-hosted `ubuntu-latest` runners; images `linux/amd64`; local Docker on Linux/macOS

**Project Type**: Infrastructure / delivery pipeline

**Performance Goals**: PR checks < 12 min p50 for one-service changes, < 3 min for docs-only; stack healthy < 3 min; core image < 40 MB compressed

**Constraints**: Least-privilege tokens; SHA-pinned actions; no secrets to fork PRs; AI service never host-exposed (INV-4); no real secrets in git; same image tags for CI and local

**Scale/Scope**: 5 workflow files, 3 Dockerfiles, 1 Compose file, ~10 scripts, ~12 repo-meta files

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-checked after Phase 1 design.*

| Rule | Status | Evidence |
|---|---|---|
| Art. I: single-domain tags | PASS | Almost all `[devops]`; Go healthcheck subcommands `[back]`; Python healthcheck module `[ai]`; APK build config `[front]` |
| Art. II §2: contracts | PASS (N/A) | No REST/gRPC change; operational contracts in `contracts/README.md` |
| Art. IV §1–2: branches and commits | PASS | Enforced by the `governance` job (FR-008); Dependabot prefixes map to approved scopes (R12) |
| Art. IV §3: PRs pass CI, squash/rebase merge | PASS | Required `ci-ok` + branch protection doc (FR-056) |
| Art. V INV-4 | PASS | `ai-api` publishes no port; nginx proxies core-api only |
| Art. V INV-5 | PASS | Postgres init runs 001 `bootstrap.sql`; services use `sf_core` / `sf_ai` |
| Art. V INV-10 | PASS | `buf breaking` + `oasdiff` in `contracts` job |
| Art. VI §2: linters and buf breaking in CI | PASS | golangci-lint, ruff, flutter analyze, buf breaking all required |
| Art. VI §2: parser fixtures in CI | Deferred | Parser fixtures arrive in feature 006; `backend`/`mobile` jobs will pick them up via `make test` |
| Art. VII | N/A | No UI |

**Post-design re-check**: PASS.

## Project Structure

### Documentation (this feature)

```text
specs/002-ci-cd-local-env/
├── spec.md  plan.md  research.md  data-model.md  quickstart.md
├── contracts/README.md
├── checklists/
└── tasks.md
```

### Source Code (repository root)

```text
.github/
├── workflows/{ci.yml,publish.yml,nightly.yml,labels.yml,release.yml}
├── dependabot.yml
├── labels.yml
├── CODEOWNERS
├── pull_request_template.md
└── ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml,config.yml}
deploy/
├── docker/
│   ├── core.Dockerfile
│   ├── ai.Dockerfile
│   ├── mobile-build.Dockerfile
│   ├── {core,ai}.single-stage.Dockerfile   # measurement only
│   └── README.md                          # size comparison table
└── compose/
    ├── compose.yaml
    ├── versions.env
    ├── .env.example
    ├── postgres/01-bootstrap.sh
    └── nginx/{templates/default.conf.template,html/index.html}
.zap/rules.tsv
docs/security/{dependency-review.md,zap/}
CHANGELOG.md  release-please-config.json  .release-please-manifest.json
scripts/ci/{check-branch-name.sh,check-commits.sh,image-size-gate.sh,contracts-breaking.sh,dep-scan-python.sh}
scripts/ci/tests/{check-branch-name_test.sh,check-commits_test.sh}
.dockerignore                                            # root build context
services/core/cmd/{api,worker}/healthcheck.go          # [back]
services/ai/src/smartfinance_ai/healthcheck.py          # [ai]
docs/guidelines/git-workflow.md                         # required checks + branch protection section
```

**Structure Decision**: Dockerfiles live under `deploy/docker/` with the repo root as build context, so the core image can copy `services/core/api/openapi.yaml` and migrations, and the mobile build can see `testdata/`. Because builds use the root context, a single root `.dockerignore` satisfies FR-024.

## Implementation Phases (input for /speckit-tasks)

1. Repo meta: labels file, CODEOWNERS, templates, Dependabot, governance scripts + tests.
2. Dockerfiles + healthcheck subcommands + root `.dockerignore`; `make images`, `make apk`.
3. Compose stack + nginx edge + postgres init; `make stack-*`.
4. `ci.yml`: changes → governance, contracts, backend, ai, mobile, security, workflow-lint, ai-eval, ci-ok.
5. `publish.yml`: build → scan → size gate → push → SBOM/provenance; release APK artifact.
6. `nightly.yml` + `labels.yml` workflow.
7. Docs: git-workflow required checks + branch protection; CONTRIBUTING stack section; CLAUDE.md commands.
8. Validation: seeded bad-PR matrix, timing capture.

## Risks

| Risk | Mitigation |
|---|---|
| Android build in CI is slow (Gradle) | Gradle + pub cache; emulator tests nightly only |
| `mise-action` fetching Flutter is slow | Cache `~/.local/share/mise`; fall back to `subosito/flutter-action` reading the same version |
| Distroless has no shell for healthchecks | Built-in `healthcheck` subcommands (contracts §3) |
| GHCR lowercase name rules | Image names hard-coded lowercase (R8) |
| Team handles unknown for CODEOWNERS | Placeholders + a follow-up task |

## Complexity Tracking

None.
