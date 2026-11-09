---
name: go-clean-arch
description: Enforces Go 1.22/1.24 Clean Architecture and idiomatic Go practices in services/core, preventing framework leakage into internal/domain.
---

# Go Clean Architecture Playbook (`services/core/`)

This skill governs all Go development in `services/core/`.

## 1. Architectural Layers & Import Invariants

```
Presentation / Delivery (controllers, routes, middleware)
   ↓ imports
Usecase / Application (orchestration, workflows)
   ↓ imports
Domain / Kernel (entities, value objects, exceptions, repository interfaces)
   ↑ implements
Infrastructure / Drivers (Postgres/GORM, Redis, RabbitMQ, HTTP clients)
```

### Strict Rules:
- **`internal/domain` has NO dependencies** on external frameworks (no GORM, no Gin/Echo, no SQL drivers).
- Only standard library and `internal/kernel` types (e.g. `money.Money`, `uuidv7.UUID`) may be used in `internal/domain`.
- Repositories and adapters in `internal/domain` must be **interfaces**. Concrete implementations reside in `internal/infrastructure`.
- `services/core/wire` wires concrete implementations via dependency injection.

## 2. Kernel & Value Objects
- **Monetary Values**: Always use `money.Money` (`amount int64` minor units in Rials). Never use `float64` or `float32`.
- **Identity**: Always use time-ordered UUIDv7 (`kernel/uuidv7`).

## 3. Idiomatic Go Practices
- **Error Wrapping**: Wrap errors with context using `fmt.Errorf("failed to fetch account: %w", err)`. Define typed sentinel errors in `internal/domain/exceptions`.
- **Context Propagation**: Always pass `ctx context.Context` as the first argument in use cases, repositories, and outbound calls. Respect cancellation.
- **Receivers**: Prefer value receivers for immutable value objects (`Money`), pointer receivers for mutable stateful entities or struct services.
- **Table-Driven Tests**: Write subtests with `t.Run(tt.name, func(t *testing.T) { ... })`. Run with `-race`.
- **Linter Compliance**: Must pass `golangci-lint run` (govet, staticcheck, errcheck, revive, bodyclose).
