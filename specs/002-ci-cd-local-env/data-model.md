# Data Model: CI/CD, Containers, Local Environment (002)

No application data. These are the configuration entities this feature defines; their concrete values are in [contracts/README.md](contracts/README.md).

| Entity | Defined in | Key attributes | Rules |
|---|---|---|---|
| Workflow | `.github/workflows/*.yml` | triggers, top-level `permissions`, `concurrency`, jobs | `permissions: contents: read` at the top; actions SHA-pinned; no `pull_request_target` |
| Job | inside a workflow | name (= check name), `needs`, `if`, `timeout-minutes`, per-job `permissions` | Required job names are stable (renaming one breaks branch protection) |
| Change set | `changes` job outputs | `core`, `ai`, `mobile`, `contracts`, `ci` booleans | `contracts` or `ci` true forces all service jobs |
| Image | Dockerfiles + `publish.yml` | name, tags, OCI labels, size, SBOM, provenance, scan report | Non-root; core ≤ 40 MB compressed; CRITICAL-with-fix blocks push |
| Compose service | `deploy/compose/compose.yaml` | image, command, env, networks, ports, healthcheck, restart, `depends_on` conditions | Only `edge` published publicly; `ai-api` publishes nothing |
| Env profile | `deploy/compose/.env.example`, `versions.env` | key/value | No real secrets committed; image tags only in `versions.env` |
| Label | `.github/labels.yml` | name, color, description | Sync never deletes labels it doesn't define |
| Code owner rule | `.github/CODEOWNERS` | path glob → owners | Last matching rule wins; every top-level area covered |

State: an image tag `<full-sha>` is immutable once pushed. `main` and `X.Y` are moving tags.
