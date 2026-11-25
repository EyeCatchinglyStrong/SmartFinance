# Architecture & Design Patterns

This document catalogs the core design patterns used across **SmartFinance**, explaining the problem each solves, where it lives in the codebase, why it was chosen, and the trade-offs accepted. (Rubric #45)

---

## 1. Repository & Repository Factory

- **Problem**: Domain and use-case layers must remain decoupled from GORM, SQL dialects, and PostgreSQL connection management so business logic is testable with in-memory fakes and adheres to clean architecture boundaries (`tests/archtest`).
- **Where**:
  - Ports: [`services/core/internal/domain/ports/postgres/`](../../services/core/internal/domain/ports/postgres/) and [`RepositoryFactory`](../../services/core/internal/domain/ports/repository_factory.go)
  - Adapters: [`services/core/internal/infrastructure/persistence/repository/postgres/`](../../services/core/internal/infrastructure/persistence/repository/postgres/) and [`repository_factory.go`](../../services/core/internal/infrastructure/persistence/repository_factory.go)
- **Why**: Centralizes persistence mapping (`*Model` ↔ domain entities) and error translation (`gorm.ErrRecordNotFound` → `postgres.ErrNotFound`).
- **Trade-offs**: Adds mapping boilerplate between GORM structs and domain entities, in exchange for zero ORM leakage into `domain/` or `usecase/`.

## 2. Unit of Work (with Isolation & Serialization Retry)

- **Problem**: Multi-repository writes (e.g., creating a shared expense + shares, or deleting a user + emitting an outbox event + recording an audit entry) must commit or roll back atomically. High-contention flows also require `Serializable` / `RepeatableRead` isolation with transient retry.
- **Where**:
  - Port: [`services/core/internal/domain/ports/unit_of_work.go`](../../services/core/internal/domain/ports/unit_of_work.go)
  - Implementation & Retry: [`unit_of_work.go`](../../services/core/internal/infrastructure/persistence/unit_of_work.go) and [`tx_retry.go`](../../services/core/internal/infrastructure/persistence/tx_retry.go)
- **Why**: `WithIsolation(level)` + `RunInTx` retries PostgreSQL SQLSTATE `40001` (serialization failure) and `40P01` (deadlock) with exponential jittered backoff.
- **Trade-offs**: Callers passing closures to `WithTransaction` must ensure their closure logic is idempotent on retry.

## 3. Transactional Outbox

- **Problem**: Publishing domain events to RabbitMQ directly inside a DB transaction risks dual-write inconsistency (DB commits while broker publish fails, or vice versa).
- **Where**:
  - Outbox repository & poller: [`outbox_repository.go`](../../services/core/internal/infrastructure/persistence/repository/postgres/outbox_repository.go) and [`services/core/internal/infrastructure/outbox/`](../../services/core/internal/infrastructure/outbox/)
  - Idempotent consumer dedupe: [`processed_event_repository.go`](../../services/core/internal/infrastructure/persistence/repository/postgres/processed_event_repository.go)
- **Why**: Events are written to `core.outbox_events` in the same ACID transaction as domain state, then relayed asynchronously with `FOR UPDATE SKIP LOCKED`.
- **Trade-offs**: Introduces slight asynchronous propagation lag (polled/notified) and requires idempotent consumers via `core.processed_events`.

## 4. Strategy Pattern (Crypto, OTP, LLM & Fallback Providers)

- **Problem**: External integrations (Nobitex/TronGrid/Blockstream crypto explorers, SMS/OTP gateways, LLM providers, and local demo/staging fallbacks) vary by environment and must be swappable without changing use-case code.
- **Where**:
  - Crypto ports & providers: [`services/core/internal/domain/ports/crypto/`](../../services/core/internal/domain/ports/crypto/) and [`services/core/internal/infrastructure/crypto/`](../../services/core/internal/infrastructure/crypto/) (`nobitex.go`, `fallback.go`)
  - AI LLM gateway: [`services/ai/src/smartfinance_ai/`](../../services/ai/src/smartfinance_ai/)
- **Why**: Cleanly swaps live HTTP clients for deterministic `DEMO_CRYPTO_FALLBACK` or test doubles via Wire dependency injection (`services/core/wire/sets.go`).
- **Trade-offs**: Requires maintaining interface parity across all concrete strategies.

## 5. Chain of Responsibility (Classification Cascade)

- **Problem**: Transaction categorization must balance latency, privacy, and cost: fast local deterministic matches should never hit an external LLM, and every prediction must record provenance (INV-6).
- **Where**:
  - On-device & AI cascade: [`services/core/internal/usecase/classify/`](../../services/core/internal/usecase/classify/) and [`services/ai/src/smartfinance_ai/`](../../services/ai/src/smartfinance_ai/)
- **Why**: Stages (`user_rule → deterministic → dictionary → cache → kNN retrieval → constrained LLM`) short-circuit as soon as calibrated confidence meets threshold.
- **Trade-offs**: Requires threshold calibration and provenance tracking (`level`, `model_id`, `prompt_version`, `calibrated_confidence`) at each stage.

## 6. Adapter Pattern (Ports & External Gateways)

- **Problem**: `core-api` communicates with `ai-api` over gRPC, mobile SMS/notification capture runs on Kotlin Android APIs, and `SpaceKeyring` / `UserFieldCipher` wrap AES-256-GCM envelope encryption.
- **Where**:
  - gRPC client adapter: [`services/core/internal/infrastructure/grpc/`](../../services/core/internal/infrastructure/grpc/)
  - Envelope encryption adapters: [`services/core/internal/infrastructure/envelope/`](../../services/core/internal/infrastructure/envelope/) (`space_keys.go`, `user_fields.go`)
- **Why**: Keeps domain and use-case packages free of transport, protobuf, and cryptographic library details.
- **Trade-offs**: Extra translation structs at service boundaries.

## 7. Circuit Breaker, Deadlines & Graceful Degradation

- **Problem**: Slow or failing upstream dependencies (`ai-api`, crypto explorers) must not exhaust `core-api` worker goroutines or cascade into 5xx outages.
- **Where**:
  - gRPC deadlines & classify fallback (`level=none`): [`services/core/internal/usecase/classify/`](../../services/core/internal/usecase/classify/)
  - Stale-cache / demo crypto fallback: [`services/core/internal/infrastructure/crypto/fallback.go`](../../services/core/internal/infrastructure/crypto/fallback.go)
- **Why**: Bounded timeouts + circuit breaking degrade gracefully to `needs_review` or cached prices rather than failing user requests.
- **Trade-offs**: Stale/fallback responses require explicit provenance/freshness metadata (`cached: true` / `level=none`).

## 8. Singleflight & Cache-Aside

- **Problem**: Cold-cache bursts on high-read endpoints (`GET /v1/catalog/templates`, `GET /v1/catalog/taxonomy`, `GET /v1/crypto/prices`) can stampede PostgreSQL or rate-limited upstream APIs.
- **Where**:
  - Catalog & crypto caching: [`services/core/internal/usecase/catalog/`](../../services/core/internal/usecase/catalog/) and [`services/core/internal/infrastructure/crypto/`](../../services/core/internal/infrastructure/crypto/)
- **Why**: Coalesces concurrent identical cache misses into a single upstream/DB load and pairs with HTTP `ETag` / `If-None-Match` (`304 Not Modified`) to minimize bandwidth.
- **Trade-offs**: Requires explicit cache key invalidation on catalog publish bumps.
