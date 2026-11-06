# ADR-0011: Single PostgreSQL cluster, schema-per-service with role isolation

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Backend, AI, DevOps leads
- **Supersedes / Superseded by:** —

## Context

Both `core` and `ai` need relational storage, and `ai` also needs vector search. "Database per service" is the standard microservice guidance for data ownership. Running and backing up two clusters doubles ops work for a small team. We need ownership isolation without the operational cost.

## Decision

- One PostgreSQL 16 cluster with the `pgvector` extension.
- Two schemas, `core` and `ai`, each **owned by its own login role**. **No cross-schema grants** (INV-5). Each service runs its own migrations.
- Services communicate only via API and events, never via each other's tables.
- Connection strings are per service, so a later split into two clusters needs no code change.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. One cluster, schema + role isolation (chosen)** | Ownership enforced by the DB. One backup and monitor setup. | Shared failure domain and resource contention. |
| B. Cluster per service | Full isolation | Double ops, backups, monitoring. Overkill at this load. |
| C. Shared schema | Simplest | Coupling through tables. Ownership erodes fast. |
| D. Separate vector DB (Qdrant, etc.) | Purpose-built | Another stateful system. pgvector is enough for ≤ 1 M vectors. |

## Consequences

**Positive**
- Strong ownership boundaries with low ops cost. One backup CronJob covers everything (FS #39).

**Negative / accepted trade-offs**
- A noisy-neighbor risk (AI batch jobs vs core queries). Mitigated by connection pool limits per role and `statement_timeout`.

## Revisit when

- AI workloads measurably impact core p95 latency, or vector count exceeds ~5 M.
