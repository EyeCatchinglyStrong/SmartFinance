# SmartFinance Agent Guidelines (`AGENTS.md`)

Welcome, autonomous AI agent. This document is your primary entry point for working in the **SmartFinance** repository.

---

## 🚀 Autonomous Execution Protocol

Before starting work, read the **Autonomous Agent Runbook**:
📖 [docs/guidelines/autonomous-agent-runbook.md](docs/guidelines/autonomous-agent-runbook.md)

### Key Rules at a Glance:
1. **Inbox for Blockers**: All questions, technical decisions, and design approvals are posted to the pinned **[Agent Inbox (#474)](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/474)**.
2. **Never Stall**: If blocked on an issue, tag it `agent:needs-human` and switch to the next `agent:ready` issue in wave order.
3. **Branching**: Always branch from `main`: `sprint1/<type>/<short-desc>`.
4. **Testing**: Enforce Test-Driven Development (TDD). Tests must pass before opening a PR.
5. **PR Review**: Open PRs with `Closes #N`. Never merge PRs autonomously; human review by @myavarih is mandatory.
6. **Hard Stops**: Do not modify sealed contracts, do not touch real PII, do not self-approve designs.

---

## 📂 Repository Structure

- `docs/`: Technical specifications, architecture, design system, and grading rubric.
  - `docs/features-and-scope.md`: Master feature & scope specification.
  - `docs/grading-rubric.md`: Living rubric compliance scorecard.
  - `docs/planning/`: Sprint 1 task distribution, dependencies, and assignments.
  - `docs/guidelines/autonomous-agent-runbook.md`: Autonomous agent operating procedure.
- `specs/`: Spec-Kit specifications, plans, and task boards for features `001` through `011`.
- `services/core/`: Go clean architecture backend (`domain`, `usecase`, `infrastructure`, `presentation`).
- `services/ai/`: Python 3.12 AI service (`grpcio`, `pgvector`, classification cascade, LLM gateway).
- `apps/mobile/`: Flutter mobile app and Kotlin native SMS/notification capture adapter.
- `proto/`: Protobuf service and event contracts.
- `scripts/`: Tooling, generator scripts, and agent bootstrap utilities.

---

## 🛠️ Toolchain Bootstrap

To bootstrap and verify the required toolchain (Go 1.26+, uv, buf, golangci-lint):
```bash
./scripts/agent/bootstrap.sh
```

---

## 🎯 System Invariants (Non-Negotiable)

- **INV-1**: Raw SMS text stays strictly on-device.
- **INV-2**: Account numbers, full card numbers, IBANs, and person names are scrubbed before any network request.
- **INV-3**: Local encrypted SQLite (`drift` + `SQLCipher`) is authoritative system of record.
- **INV-4**: Client communicates only with `core-api`. Zero direct AI ingress.
- **INV-5**: Strict schema isolation in PostgreSQL (`core` vs `ai`). No cross-schema joins.
- **INV-6**: Every AI prediction records full provenance: `{level, model_id, prompt_version, calibrated_confidence}`.
- **INV-7**: Monetary values strictly modeled as `int64` minor units in Rials (no floats).
- **INV-8**: Read-only crypto portfolio: zero private keys, zero seed phrases, zero signing.
- **INV-9**: Admin endpoints must never return per-user financial content.
- **INV-10**: Contract-first development: REST (`openapi.yaml`) and gRPC (`proto/`) are sealed.
