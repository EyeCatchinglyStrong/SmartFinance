# SmartFinance Constitution

## Core Principles

### I. Local-First & Device as System of Record (ADR-0001)
The Android mobile device is the authoritative system of record. Ingestion, ledger management, budget tracking, and basic classification must function 100% offline. Server copies are strictly encrypted replicas used for backup, restore, and opt-in sync.

### II. Privacy by Construction (INV-1 & INV-2)
Raw SMS and bank notification text must never leave the device. Account numbers, IBANs, person names, and balances must be scrubbed before any network request. The AI service runs an independent second PII gate. No API accepts unscrubbed bodies.

### III. Layered Clean Architecture in Go (ADR-0003)
The Go `core` backend must strictly follow Layered Clean Architecture:
- `internal/domain`: Core domain entities, value objects (`Money`), and repository/service interfaces. No external framework imports.
- `internal/usecase`: Application business logic orchestrating domain operations.
- `internal/infrastructure`: Database repositories (pgx/GORM), Redis cache, and RabbitMQ messaging adapters.
- `internal/presentation`: HTTP controllers (Gin), DTOs, middleware, and RFC 7807 error formatting.
`core-worker` is the dedicated consumer/publisher managing RabbitMQ connections via the Transactional Outbox pattern.

### IV. Isolated AI Schema & One-Way gRPC Contract (ADR-0004 & ADR-0011)
The AI service is written in Python 3.12, accessing its own isolated `ai` schema in PostgreSQL for `pgvector` merchant embeddings. Communication between `core-api` and `ai-api` is strictly one-way gRPC (`Classifier.Classify`). The AI service is user-agnostic and holds no user account credentials.

### V. Contract-First Development (ADR-0012)
All integration boundaries must be formally specified before code is written:
- External REST: `services/core/api/openapi.yaml` (OpenAPI 3.1).
- Internal gRPC: `proto/smartfinance/ai/v1/*.proto` (Buf-checked).

### VI. Test-Driven Development & Quality Gates
- Strictly follow the red -> green -> refactor cycle for all backend domain entities and application use cases.
- Mobile SMS parser templates must be verified against committed fixtures in CI.
- All monetary values must use `int64` minor units (Rials) with ISO 4217 currency codes; never use floating point numbers for money.

## Governance
This Constitution supersedes informal assumptions. Any agent working on this codebase (Claude Code or Antigravity) must verify that new plans, tasks, and code strictly satisfy these principles.

**Version**: 1.0.0 | **Ratified**: 2026-10-19 | **Status**: Active
