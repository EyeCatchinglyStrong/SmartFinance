# ADR-0003: Go modular monolith plus a separate AI service

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Backend, AI, DevOps leads
- **Supersedes / Superseded by:** —

## Context

FS §7.2 mentions gRPC "between Go services", which suggests several services. We have eight people, one semester, and a small expected load (≈ 2.3 transactions/s average at 100k MAU, most handled on device; see §14.1). The course rewards K8s orchestration (≥ 2 backend replicas), which needs deployable units but not necessarily many of them. Decomposition is a trade-off between modifiability and team autonomy on one side, and operational and consistency cost on the other.

## Decision

- **`core`**: one Go codebase organized as a **modular monolith**. Modules: identity, catalog, classify, sync, dashboard, crypto, admin, audit, spaces. Module boundaries are enforced in CI. It has two deployables from different entrypoints: `core-api` (HTTP) and `core-worker` (consumers, schedulers, outbox relay).
- **`ai`**: a **separate service** with two deployables, `ai-api` (gRPC) and `ai-worker` (async).
- Splitting rule: a component becomes its own deployable **only** if its runtime, scaling profile, failure mode, or owner differs materially.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Modular monolith + AI service (chosen)** | Few moving parts. Local transactions inside core. Real boundary where runtime and failure profiles differ. Modules can be extracted later. | Core modules share a release cadence. Discipline needed to keep boundaries. |
| B. Microservices per module (ledger, budget, crypto, template, auth, …) | Independent deploys and scaling | Distributed transactions, many contracts, and much more ops work for no quality gain at this load. Higher risk of missing the semester. |
| C. Single monolith including AI (Go) | Simplest ops | Couples LLM latency, cost, and outages to the core API. Go's ML ecosystem is weak. Prompt iteration forces core releases. |
| D. Serverless functions | Scale to zero | Cold starts. Course requires K8s. Vendor lock-in. |

## Consequences

**Positive**
- Complexity is spent on privacy, correctness, and evolvability instead of distribution.
- The AI boundary isolates the riskiest dependency (external LLM): bulkhead, independent scaling, independent change cadence.
- Still shows orchestration: four deployables plus stateful services on K8s.

**Negative / accepted trade-offs**
- A bad deploy of core affects every module. Mitigated by rolling updates, readiness probes, and fast rollback.
- Module-boundary violations are possible. Mitigated by the `depguard`/arch-lint CI rule and code review.

## Revisit when

- A module needs a different scaling profile or ownership (e.g. `spaces` with real-time collaboration, or `crypto` with heavy polling). Then extract it.
- Team grows beyond ~3 people per module.
