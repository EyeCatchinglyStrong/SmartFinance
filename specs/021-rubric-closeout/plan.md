# Implementation Plan: Rubric Close-Out

**Branch**: `021-rubric-closeout` (`sprint3/docs/rubric-evidence`, `sprint3/feat/core-tx-isolation`, `sprint5/docs/final-rubric-audit`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Figma library + prototype from the approved mockups; Structurizr C4 workspace with exports; sequence diagrams with error branches for login, sync, deletion, induction; `WithIsolation` on the UoW with a `40001` retry wrapper and concurrency tests; issue export of 012–021; Swagger check on staging; final rubric audit.

## Technical Context

Figma (designer's account), Structurizr DSL + `structurizr-cli` export (Docker image) or Structurizr Lite, Mermaid (`make docs-diagrams`), Go 1.24 + GORM/pgx, existing `scripts/planning/*.py` · Testing: Go concurrency tests with Postgres testcontainer, Mermaid render check in CI.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[design]`, `[back]`, `[devops]` tasks, one tag each |
| Art. II §2 | PASS | No contract change |
| Art. VII | PASS | Figma mirrors approved mockups; no new screens |

## Project Structure

```text
docs/architecture/c4/{workspace.dsl,exports/*.png}
docs/architecture/architecture.md (§7 sequence diagrams)
docs/architecture/backend-architecture.md (isolation table)
services/core/internal/infrastructure/persistence/{unit_of_work.go,tx_retry.go}
services/core/tests/integration/concurrency_test.go
README.md (Figma link)
```

## Complexity Tracking

None.
