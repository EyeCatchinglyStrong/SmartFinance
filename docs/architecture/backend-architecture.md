# SmartFinance: Backend Architecture Guide (`services/core`)

| | |
|---|---|
| **Service** | `services/core` |
| **Language & Runtime** | Go 1.22+ (Toolchain 1.22+) |
| **Architectural Style** | Layered Clean Architecture (Domain-Driven Design) |
| **Deployable Units** | `core-api` (HTTP Gin Server) & `core-worker` (Async Consumers, Outbox Relay, Schedulers) |
| **Status** | Draft (Pending Team Review) |
| **Primary Authors** | Backend Lead & Architecture Team |
| **References** | [`AGENTS.md`](../../AGENTS.md), [`constitution.md`](../../.specify/memory/constitution.md), [`ADR-0003`](adr/0003-modular-monolith-plus-ai-service.md), [`ADR-0007`](adr/0007-sync-grpc-plus-async-rabbitmq-with-outbox.md) |

---

## 1. Executive Summary & Design Philosophy

`services/core` is the central Go backend for SmartFinance. It serves two distinct operational roles:
1. **Interactive Client Gateway (`core-api`)**: Low-latency REST endpoints for mobile opt-in synchronization, authentication, parser template catalogs, crypto balance lookups, and interactive classification proxies.
2. **Asynchronous Background Processing (`core-worker`)**: Guaranteed transactional outbox event relaying, RabbitMQ event consumption, and scheduled cron jobs (e.g., crypto price updates, template bundle pruning).

The architecture is synthesized from proven production patterns in `/home/emmwhy/Projects/Backend` and `/home/emmwhy/Projects/agha-ansari/service`, enforcing horizontal Clean Architecture layer boundaries, transactional unit of work, panic-recovered declarative request handling, and automated architectural boundary testing (`archtest`).

---

## 2. Layer Hierarchy & Strict Dependency Rules

The backend strictly adheres to Clean Architecture: dependencies point **inwards only**. High-level domain logic has zero knowledge of low-level delivery mechanisms, databases, or third-party SDKs.

```mermaid
flowchart TD
    subgraph Presentation ["Presentation Layer (core-api)"]
        Controllers["Controllers (Receive[T] / Respond[T])"]
        Middlewares["Middlewares (Recovery, Auth, Logging)"]
        Routes["HTTP Routes (Gin)"]
    end

    subgraph Worker ["Worker Layer (core-worker)"]
        Consumers["RabbitMQ Consumers"]
        Relay["Transactional Outbox Relay"]
        Cron["Cron Schedulers"]
    end

    subgraph Usecase ["Application / Usecase Layer"]
        Workflows["Business Workflows (Auth, Sync, Catalog, Crypto)"]
        TxCoord["Transaction Coordination"]
    end

    subgraph Domain ["Pure Domain Layer"]
        Entities["Domain Entities & Enums"]
        Ports["Repository & Client Ports (Interfaces)"]
        Exceptions["Domain Typed Exceptions"]
    end

    subgraph Kernel ["Domain Kernel"]
        Money["Money (int64 minor units)"]
        UUIDv7["UUIDv7 Generator"]
        Clock["Clock Interface"]
    end

    subgraph Infrastructure ["Infrastructure Layer"]
        GORM["PostgreSQL (GORM + UnitOfWork)"]
        RMQ["RabbitMQ Client + DLQ"]
        GRPC["AI gRPC Client (Circuit Breaker)"]
        Redis["Redis Cache Adapters"]
    end

    Presentation --> Usecase
    Worker --> Usecase
    Usecase --> Domain
    Domain --> Kernel
    Infrastructure -.implements.-> Ports
    Worker --> Infrastructure
```

### The Inviolable Layer Matrix

| Layer | Directory | Permitted Imports | Strictly Forbidden Imports |
|---|---|---|---|
| **Kernel** | `internal/kernel/` | Standard library only | Everything else |
| **Domain** | `internal/domain/` | `internal/kernel`, standard library | `usecase`, `infrastructure`, `presentation`, `wire`, `gin`, `gorm` |
| **Usecase** | `internal/usecase/` | `internal/domain`, `internal/kernel`, standard library | `infrastructure` (no `gorm`, `pgx`, `rabbitmq`), `presentation` (no `gin`), `wire` |
| **Infrastructure** | `internal/infrastructure/` | `internal/domain`, `internal/kernel`, external drivers (`gorm`, `amqp`, `redis`, `grpc`) | `presentation`, `usecase` |
| **Presentation** | `internal/presentation/` | `internal/usecase`, `internal/domain`, `internal/kernel`, `gin` | `infrastructure/persistence` (Controllers **never** query DB directly!) |
| **Worker** | `internal/infrastructure/rabbitmq/consumers`, `internal/infrastructure/outbox` | `internal/usecase`, `internal/domain`, `internal/kernel`, `infrastructure` | `internal/presentation` (Workers **never** touch HTTP controllers) |

---

## 3. Directory Structure

```
services/core/
├── cmd/
│   ├── api/
│   │   └── main.go                         # Entrypoint: core-api (HTTP Gin)
│   ├── worker/
│   │   └── main.go                         # Entrypoint: core-worker (Outbox Relay, RabbitMQ consumers, Cron)
│   └── migrate/
│       └── main.go                         # Entrypoint: golang-migrate CLI runner
│
├── bootstrap/                              # Config & runtime initialization
│   ├── bootstrap.go                        # App bootstrapper & lifecycle
│   ├── config.go                           # Environment struct mapping (Postgres, Redis, RMQ, gRPC)
│   └── constants.go                        # Exchange names, routing keys, headers, contexts
│
├── internal/
│   ├── domain/                             # PURE DOMAIN (Zero external framework imports)
│   │   ├── entities/                       # Transaction, Account, Rule, Category, OutboxEvent, User
│   │   ├── enums/                          # Direction, Status, Currency, Provider, SyncAction
│   │   ├── exceptions/                     # Typed domain errors (ValidationError, NotFound, Conflict)
│   │   └── ports/                          # Dependency inversion interfaces
│   │       ├── postgres/                   # TransactionRepository, OutboxRepository, UserRepository...
│   │       ├── redis/                      # CryptoCacheRepository, SessionRepository...
│   │       ├── rpc/                        # AIClassifierClient interface
│   │       ├── unit_of_work.go             # UnitOfWork interface
│   │       └── repository_factory.go       # RepositoryFactory interface
│   │
│   ├── usecase/                            # APPLICATION BUSINESS WORKFLOWS
│   │   ├── auth/                           # OTP issuance, verification (Bale/Kavenegar/Mock drivers)
│   │   ├── sync/                           # Idempotent push/pull sync batch processing
│   │   ├── classify/                       # Interactive classification proxy (calls AI gRPC)
│   │   ├── catalog/                        # Template bundle publishing, delta sync, Ed25519 signatures
│   │   └── crypto/                         # Read-only address balance lookup & price caching
│   │
│   ├── infrastructure/                     # ADAPTERS & EXTERNAL CLIENTS
│   │   ├── persistence/                    # GORM + PostgreSQL (search_path=core)
│   │   │   ├── postgres.go                 # Connection pool setup & GORM instance
│   │   │   ├── unit_of_work.go             # Concrete UnitOfWork
│   │   │   ├── repository_factory.go       # Concrete RepositoryFactory
│   │   │   └── repository/postgres/        # Concrete GORM repository implementations
│   │   ├── outbox/                         # Transactional Outbox Publisher & Relay Worker
│   │   ├── rabbitmq/                       # AMQP client, OTEL headers, retry queues & DLQ
│   │   │   └── consumers/                  # BulkClassificationConsumer, UnparsedSampleConsumer
│   │   ├── grpc/                           # gRPC client for smartfinance-ai (circuit breaker + timeouts)
│   │   ├── crypto/                         # Read-only explorer clients (Nobitex, CoinGecko) + singleflight
│   │   ├── redis/                          # Redis client & cache implementations
│   │   ├── translation/                    # Localization dictionaries (fa.go)
│   │   └── logger/                         # Structured JSON logging via log/slog
│   │
│   ├── presentation/                       # PRESENTATION LAYER (core-api only)
│   │   ├── controllers/
│   │   │   ├── v1/                         # AuthController, SyncController, CryptoController...
│   │   │   ├── base_controller.go          # Base helper methods
│   │   │   ├── receive.go                  # Declarative Receive[T] binding + validator
│   │   │   └── respond.go                  # RFC 7807 problem details + JSON response formatter
│   │   ├── middleware/                     # RecoveryMiddleware, AuthMiddleware, RateLimit, OTEL
│   │   └── routes/                         # Gin HTTP route group registration
│   │
│   └── kernel/                             # DOMAIN KERNEL (Low-level ubiquitous primitives)
│       ├── money/                          # Money value object (int64 minor units in Rials)
│       ├── uuidv7/                         # Time-ordered UUIDv7 generation
│       └── clock/                          # Testable Clock interface (RealClock, MockClock)
│
├── wire/                                   # GOOGLE WIRE COMPILE-TIME DI
│   ├── wire_api.go                         # Injects core-api dependencies
│   ├── wire_worker.go                      # Injects core-worker dependencies
│   ├── wire_gen.go                         # Generated wiring code
│   └── sets.go                             # Wire ProviderSets (RepoSet, ServiceSet, ControllerSet...)
│
├── tests/
│   ├── archtest/                           # Clean Architecture import boundary verification
│   │   └── arch_test.go
│   ├── fixtures/                           # Golden bank SMS payloads and expected outputs
│   └── testutils/                          # Shared test helpers & container initializers
├── migrations/                             # SQL migrations (golang-migrate)
├── go.mod
└── go.sum
```

---

## 4. `core-api`: HTTP Lifecycle & Request Pipeline

`core-api` serves incoming HTTP requests from the mobile app. To keep controllers lightweight, boilerplate-free, and declarative, we adopt the panic/recovery pipeline.

```mermaid
sequenceDiagram
    autonumber
    actor Client as Mobile Client
    participant Gin as Gin Engine / Routes
    participant Recv as controllers.Receive[T]()
    participant Ctrl as Controller
    participant UC as Usecase
    participant Resp as controllers.Respond()
    participant Recov as RecoveryMiddleware

    Client->>Gin: POST /v1/auth/otp/send {phone_number: "0912..."}
    Gin->>Recov: Enter Recovery Middleware
    Recov->>Ctrl: Dispatch to Handler
    Ctrl->>Recv: Receive[SendOTPDTO](ctx)
    Note over Recv: ShouldBindJSON + URI + Query + Field Validation
    alt Validation or Binding Fails
        Recv-->>Recov: panic(*exceptions.ValidationError)
        Note over Recov: Maps error to RFC 7807 (422 Unprocessable Entity)
        Recov-->>Client: HTTP 422 Problem Details (Localized fa)
    else Validation Succeeds
        Recv-->>Ctrl: Validated DTO
        Ctrl->>UC: Execute Usecase
        UC-->>Ctrl: Result
        Ctrl->>Resp: Respond(ctx, 200, Message, Data)
        Resp-->>Client: HTTP 200 Success Response
    end
```

### 4.1 Declarative Binding: `controllers.Receive[T]`
Controllers never write repetitive `if err := ctx.ShouldBindJSON(&dto); err != nil { ctx.JSON(...) }`. Instead:

```go
func (c *AuthController) SendOTP(ctx *gin.Context) {
    dto := controllers.Receive[dto.SendOTPRequest](ctx)
    err := c.authUsecase.SendOTP(ctx.Request.Context(), dto.PhoneNumber)
    if err != nil {
        panic(err) // Domain exception caught by RecoveryMiddleware
    }
    controllers.Respond(ctx, http.StatusOK, controllers.Message{Text: "otp_sent_successfully"}, nil)
}
```

### 4.2 Error Handling: RFC 7807 Problem Details
Every API error adheres to the **RFC 7807 (`application/problem+json`)** standard. This provides machine-readable error codes for frontend logic while giving human-readable, localized explanations for UI toasts and field errors:

```json
{
  "type": "https://api.smartfinance.ir/errors/validation-failed",
  "title": "خطای اعتبارسنجی مقادیر ورودی",
  "status": 422,
  "detail": "یک یا چند فیلد ارسالی معتبر نمی‌باشد.",
  "instance": "/v1/auth/otp/send",
  "invalid_params": [
    {
      "name": "phone_number",
      "reason": "فرمت شماره موبایل نامعتبر است (باید با ۰۹ شروع شود و ۱۱ رقم باشد)."
    }
  ]
}
```

For unhandled panics or 500 internal errors:
- A generic, reassuring localized message (`"خطای غیرمنتظره در سرور رخ داده است."` / `"An unexpected server error occurred."`) is sent to the client.
- The raw stack trace, request parameters, and correlation ID are logged securely to `slog` with OpenTelemetry trace context—never leaked across the network.

### 4.3 Multilingual Localization (`Accept-Language`)
`core-api` supports dynamic multilingual error and message translation (adopted from `/home/emmwhy/Projects/Backend/internal/infrastructure/translation`):

1. **`LocalizationMiddleware`**: Inspects the incoming `Accept-Language` header (e.g. `fa-IR`, `fa`, `en-US`, `en`). If missing or unsupported, it defaults to Persian (`fa_IR`).
2. **Universal Translator**: Built on `github.com/go-playground/universal-translator`. Translations are organized into dictionary files under `internal/infrastructure/translation/`:
   - `fa.go`: Persian translations for validation tags, domain exception keys, and field names.
   - `en.go`: English translations for all keys.
3. **Template Parameter Interpolation**: Error messages support dynamic placeholders (e.g., minimum length, max limits, currency types) rendered in the user's selected language:
   ```go
   // fa.go: "min": "طول فیلد {0} باید حداقل {1} کاراکتر باشد."
   // en.go: "min": "Field {0} must be at least {1} characters."
   ```
4. **Context Injection**: The resolved translator is placed into the Gin request context (`ctx.Set("translator", trans)`), allowing both `RecoveryMiddleware` and `Respond[T]` to seamlessly translate field names, error reasons, and success banners before sending the JSON response.

---

## 5. `core-worker`: Async Consumers & Transactional Outbox Relay

`core-worker` is completely isolated from HTTP traffic. It runs background event consumers, schedules cron workflows, and drives the **Transactional Outbox Relay**.

### 5.1 Outbox Table Schema & State Machine
The `outbox_events` table lives in the `core` PostgreSQL schema:

```sql
CREATE TABLE core.outbox_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id VARCHAR(64) NOT NULL UNIQUE,         -- UUIDv7
    topic VARCHAR(128) NOT NULL,                  -- e.g. "sf.events"
    routing_key VARCHAR(128) NOT NULL,            -- e.g. "sample.unparsed.received"
    payload JSONB NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING',-- PENDING, PUBLISHED, FAILED
    retry_count INT NOT NULL DEFAULT 0,
    last_error TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    published_at TIMESTAMPTZ
);

CREATE INDEX idx_outbox_pending ON core.outbox_events (created_at) WHERE status = 'PENDING';
```

### 5.2 Outbox Polling Relay Loop (`SKIP LOCKED`)
Every 500ms, the relay pulls pending rows using PostgreSQL's non-blocking row locks:

```go
func (r *OutboxRelay) ProcessBatch(ctx context.Context) error {
    return r.uow.WithTransaction(func(factory ports.RepositoryFactory) error {
        events, err := factory.OutboxRepository().LockPending(ctx, 100) // SELECT ... FOR UPDATE SKIP LOCKED
        if err != nil || len(events) == 0 {
            return err
        }
        for _, event := range events {
            err := r.publisher.Publish(ctx, event.Topic, event.RoutingKey, event.Payload)
            if err != nil {
                factory.OutboxRepository().MarkFailed(ctx, event.ID, err.Error())
                continue
            }
            factory.OutboxRepository().MarkPublished(ctx, event.ID)
        }
        return nil
    })
}
```
- **Concurrency Guarantee**: Multiple replicas of `core-worker` running in Kubernetes will never collide or duplicate publishes because `SKIP LOCKED` skips rows currently held by another worker pod.
- **Resilience**: If RabbitMQ is down, messages stay safely in PostgreSQL until connectivity is restored.

### 5.3 RabbitMQ Architecture: Tracing, Retries & DLQ
Adopted from `/home/emmwhy/Projects/agha-ansari/service/pkg/rabbitmq`:
1. **OpenTelemetry AMQP Carrier**: Trace context is injected into AMQP message headers on publish and extracted in consumers, maintaining distributed traces across `core-api` $\to$ Postgres Outbox $\to$ `core-worker` $\to$ RabbitMQ $\to$ `ai-worker`.
2. **Exponential / Step Retry Queues**:
   - `sf.events.retry.10s` (TTL: 10 seconds)
   - `sf.events.retry.1m` (TTL: 1 minute)
   - `sf.events.retry.10m` (TTL: 10 minutes)
3. **Dead Letter Queue (DLQ)**: After 5 failed attempts, messages route to `sf.events.dlq` for operator inspection.
4. **Idempotency**: All consumers record incoming `event_id` in a `core.processed_events` table within a local transaction, guaranteeing **exactly-once execution semantics**.

### 5.4 Outbox Pruning & Retention (Rolling 7-Day Window)
To prevent table bloat from degrading `SELECT ... FOR UPDATE SKIP LOCKED` performance, `core-worker` executes a scheduled pruning cron every midnight:
```sql
DELETE FROM core.outbox_events 
WHERE status = 'PUBLISHED' 
  AND published_at < NOW() - INTERVAL '7 days';
```
- **Audit Preservation**: Retains published events for 7 days in PostgreSQL to permit operator troubleshooting, event replay, or audit verification.
- **Index Health**: A partial index on `status = 'PENDING'` ensures active outbox scans remain high-speed O(log N) regardless of historical volume.

### 5.5 Graceful Shutdown & Drain Protocol
When `core-worker` receives a termination signal (`SIGTERM` / `SIGINT` from Kubernetes or Docker):
1. **Stop Ingress**: Immediately cancel the Outbox relay polling ticker and issue `channel.Cancel` to all active RabbitMQ consumer tags. No new messages or outbox batches are pulled.
2. **Drain In-Flight Work**: Wait up to 10 seconds for currently executing consumer goroutines and outbox batches to finish processing, tracked via `sync.WaitGroup`.
3. **Commit & Acknowledge**: Ensure all database transactions in flight complete and RabbitMQ ACKs/NACKs are transmitted.
4. **Resource Tear-Down**: Safely close AMQP channels, Redis client connections, and PostgreSQL connection pools.

---

## 6. Persistence & Transaction Management

### 6.1 GORM + UnitOfWork Pattern
We decouple GORM from application use cases using the `UnitOfWork` and `RepositoryFactory` abstractions:

```go
// Domain Port (internal/domain/ports/unit_of_work.go)
type UnitOfWork interface {
    Factory() RepositoryFactory
    WithTransaction(fn func(RepositoryFactory) error) error
    WithIsolation(level sql.IsolationLevel) UnitOfWork
}

// Domain Port (internal/domain/ports/repository_factory.go)
type RepositoryFactory interface {
    TransactionRepository() postgres.TransactionRepository
    AccountRepository() postgres.AccountRepository
    OutboxRepository() postgres.OutboxRepository
    UserRepository() postgres.UserRepository
}
```

### 6.2 Atomic Domain + Outbox Write Example
Application use cases orchestrate atomic state changes cleanly:

```go
func (uc *SyncUsecase) PushBatch(ctx context.Context, userID uuid.UUID, batch dto.SyncPushRequest) error {
    return uc.uow.WithTransaction(func(factory ports.RepositoryFactory) error {
        // 1. Persist encrypted replica rows
        if err := factory.TransactionRepository().UpsertBatch(ctx, batch.Records); err != nil {
            return err
        }
        
        // 2. Stage outbox event in the same ACID transaction
        outboxEvent := entities.NewOutboxEvent(
            "sf.events",
            "sync.batch.processed",
            dto.SyncEventPayload{UserID: userID, Count: len(batch.Records)},
        )
        return factory.OutboxRepository().Create(ctx, outboxEvent)
    })
}
```

### 6.3 Soft Deletes vs Hard Deletes vs Crypto-Shredding
- **General Entities (Categories, Budgets, Rules)**: Standard GORM Soft Delete (`deleted_at gorm.DeletedAt`), enabling soft recovery and audit consistency.
- **Account Deletion (`DELETE /v1/me` - Invariant INV-2 & Privacy)**:
  Under right-to-be-forgotten and envelope encryption (ADR-0008), account deletion executes a strict two-phase destruction:
  1. **Crypto-Shredding**: The user's Data Encryption Key (DEK) is permanently destroyed from Keystore/KMS. All envelope-encrypted rows in live storage and backups become instantly unrecoverable noise.
  2. **Hard Database Purge**: Using `db.Unscoped().Where("user_id = ?", uid).Delete(...)`, all user records are permanently purged from PostgreSQL tables.

### 6.4 Database Migrations: Zero Auto-Migrate on Boot
- `core-api` and `core-worker` **must never execute database migrations automatically on application startup**. Running auto-migrations across multiple concurrent Kubernetes replicas causes table lock races and deployment deadlocks.
- Migrations are managed strictly by `cmd/migrate/main.go` using `golang-migrate`:
  - **Local Development**: Run `go run cmd/migrate/main.go up` or `make migrate-up`.
  - **CI/CD & Production**: Executed as an isolated, single-runner Kubernetes Job or pre-deployment hook prior to rolling out new application pods.

### 6.5 Transaction Isolation Levels & Serialization Retry
PostgreSQL's default `READ COMMITTED` is used for single-row or append-only operations. Multi-record conflict-sensitive flows use `REPEATABLE READ` via `uow.WithIsolation(sql.LevelRepeatableRead)` wrapped in `persistence.RunInTx`, which retries PostgreSQL serialization failures (`40001`) and deadlocks (`40P01`) up to 3 times with exponential backoff and jitter. `SERIALIZABLE` is not used.

| Use Case / Module | Isolation Level | Retry (`RunInTx`) | Rationale |
|---|---|---|---|
| Outbox relay (`outbox.Relay`) | `READ COMMITTED` (default) | No (`SKIP LOCKED`) | `FOR UPDATE SKIP LOCKED` guarantees disjoint row claims |
| Account deletion (`account.DeleteUseCase`) | `READ COMMITTED` (default) | No | Idempotent hard delete + key destruction |
| Catalog publish (`catalog.PublishUseCase`) | `READ COMMITTED` (default) | No | Single-bundle monotonic version insert |
| Feedback & classification jobs (`classify`) | `READ COMMITTED` (default) | No | Idempotent outbox + processed-event insert |
| Space expense create/delete (`spaces`) | `READ COMMITTED` (default) | No | Append/soft-delete within single UoW + `Idempotency-Key` |
| Settlement confirmation (`spaces` `POST …/settlements/{sid}:confirm`) | `REPEATABLE READ` | Yes (`40001`/`40P01`, ≤ 3 retries) | Prevents concurrent balance/status lost updates |
| Encrypted sync push batch (`sync` `POST /v1/sync/push`) | `REPEATABLE READ` | Yes (`40001`/`40P01`, ≤ 3 retries) | Atomic LWW batch + monthly rollup update without lost updates |

---

## 7. The Domain Kernel (`internal/kernel`)

The kernel contains the foundational primitives that protect core system invariants across all modules:

### 7.1 `kernel/money` (INV-7 Enforcement)
Floating-point arithmetic for currency is strictly prohibited. `Money` encapsulates minor units in Rials using kernel-owned sentinel errors (the kernel depends only on standard library and `google/uuid`; no imports from `exceptions`):
```go
var (
    ErrCurrencyMismatch = errors.New("currency mismatch")
    ErrOverflow         = errors.New("integer overflow")
)

type Money struct {
    amount   int64    // Minor units (Rials)
    currency Currency // ISO 4217, default "IRR"
}

func FromRials(amount int64) Money {
    return Money{amount: amount, currency: IRR}
}

func (m Money) Add(other Money) (Money, error) {
    if m.currency != other.currency {
        return Money{}, ErrCurrencyMismatch
    }
    // Check int64 overflow
    if (other.amount > 0 && m.amount > math.MaxInt64-other.amount) ||
        (other.amount < 0 && m.amount < math.MinInt64-other.amount) {
        return Money{}, ErrOverflow
    }
    return Money{amount: m.amount + other.amount, currency: m.currency}, nil
}
```

### 7.2 `kernel/uuidv7`
Time-ordered UUIDv7 generation for distributed record identification:
- High 48 bits encode millisecond Unix timestamps.
- Preserves natural B-Tree clustering in PostgreSQL tables, avoiding index fragmentation.

### 7.3 `kernel/clock`
Provides deterministic, testable time across all domain use cases:
```go
type Clock interface {
    Now() time.Time
}
```

---

## 8. External Integrations & Clients

### 8.1 gRPC AI Client Integration (`smartfinance-ai`)
For interactive categorization requests (when mobile requests cloud assistance for review), `core-api` invokes the Python `smartfinance-ai` service via unary gRPC (`ClassifierService.Classify`).

#### Guardrails & Resiliency:
1. **Deadline**: the gRPC client ends the call after `CLASSIFY_TIMEOUT` (default 8 s). That is above the AI service's 6 s per cascade level, so a slow LLM costs only its own answers and not those of the levels before it.
2. **Sony/gobreaker Circuit Breaker**: If the AI service experiences consecutive failures, the circuit opens, immediately returning the local L2 suggestion without waiting or exhausting worker threads.
3. **Defense-in-Depth PII Redaction**: Before `core-api` serializes merchant strings into the protobuf payload, a local scrubber checks for any accidental PII leaks.

### 8.2 Crypto Explorers: Singleflight, Rate Limiting & Stale Cache Fallback
Crypto asset tracking provides read-only balances and prices (ADR-0008, FS §7.8):
1. **Privacy-Preserving Body Requests**: Wallet addresses are sent exclusively in HTTP request bodies (`POST /v1/crypto/balances`), never in query strings or path parameters where they could leak into access logs.
2. **Redis Caching & Request Coalescing**:
   - Cache key: `sha256(chain:address)` with a standard 5-minute TTL.
   - `golang.org/x/sync/singleflight`: Eliminates the "thundering herd" problem by coalescing concurrent lookups for identical addresses into a single external outbound HTTP call.
   - Per-provider token-bucket rate limiters prevent hitting external provider bans (Nobitex, Etherscan, TronGrid, CoinGecko).
3. **Stale Cache Graceful Degradation**:
   - If an external blockchain explorer or price provider encounters network instability, rate limits (HTTP 429), or 5xx outages:
   - `core-api` **falls back to serving the cached stale balance/price** (even if past TTL) and appends an indicator flag (`"is_stale": true` in JSON, and `X-Cache-Stale: true` HTTP response header).
   - Only if no cache exists does the API return RFC 7807 `503 Service Unavailable`.

#### External Provider Configuration & Rate Limits Table

| Provider | Purpose | Default Base URL | Rate Limit (Token Bucket) | Timeout | Stale Fallback |
|---|---|---|---|---|---|
| **Etherscan** | EVM native ETH + ERC-20 tokens (Ethereum, Arbitrum, Polygon, BSC) | `https://api.etherscan.io/v2/api` | 4 rps (burst 4) | 3s | 24h stale tier |
| **Esplora / Mempool** | Bitcoin satoshi balances (`funded - spent`) | `https://mempool.space/api` | 5 rps (burst 5) | 3s | 24h stale tier |
| **TronGrid** | Tron TRX (sun) + TRC-20 tokens | `https://api.trongrid.io` | 10 rps (burst 10) | 3s | 24h stale tier |
| **CoinGecko** | Unit crypto prices in USD cents + 24h change basis points | `https://api.coingecko.com/api/v3` | 0.5 rps (burst 1) | 3s | 24h stale tier |
| **Nobitex** | USDT/IRR exchange rate (`lastTradePrice` x 10 for Rials) | `https://api.nobitex.ir` | 2 rps (burst 2) | 3s | 24h stale tier |

**Client Route Rate Limits (per-device)**:
- `POST /v1/crypto/balances`: 30 requests / hour (`RateLimit-Limit: 30`, returns RFC 7807 429 when exceeded)
- `GET /v1/crypto/prices`: 60 requests / hour (`RateLimit-Limit: 60`, returns RFC 7807 429 when exceeded)

---

## 9. Authentication & Session Lifecycle

### 9.1 Token Strategy
Authentication uses a dual-token model to combine stateless authorization performance with revocable security:
- **Access Token (JWT)**:
  - Short-lived (15-minute TTL).
  - Signed via Ed25519 / RS256 private key.
  - Carries standard claims: `sub` (User UUID), `exp`, `iat`, and `token_type: "access"`.
  - Validated statelessly by `AuthMiddleware` without database lookups on every request.
- **Refresh Token (Opaque UUIDv4)**:
  - Long-lived (30-day TTL).
  - Stored in Redis: `auth:refresh:{user_id}:{token_hash}` with TTL expiry.
  - Used strictly at `POST /v1/auth/token/refresh` to issue a new Access/Refresh token pair.

### 9.2 Instant Logout & Revocation
- **Logout (`POST /v1/auth/logout`)**: Deletes the user's refresh token from Redis. The 15-minute access token quickly expires naturally, preventing further refresh.
- **Account Deletion / Security Revocation**: Purges all keys matching `auth:refresh:{user_id}:*` from Redis, immediately disconnecting all active sessions.

---

## 10. Dependency Injection with Google Wire

We compile dependency graphs statically using Google Wire to eliminate runtime reflection overhead and catch missing dependencies at build time.

### Provider Sets (`wire/sets.go`):
- `RepositoryProviderSet`: Connects GORM DB $\to$ `RepositoryFactory` $\to$ `UnitOfWork`.
- `UsecaseProviderSet`: Connects ports $\to$ use cases.
- `ControllerProviderSet`: Connects use cases $\to$ controllers.
- `WorkerProviderSet`: Connects RabbitMQ $\to$ consumers $\to$ Outbox relay.

### Two Independent Injectors:
1. **`wire/wire_api.go`**:
   ```go
   //go:build wireinject
   func InitializeAPI(cfg *bootstrap.Config) (*gin.Engine, error) {
       wire.Build(RepositoryProviderSet, UsecaseProviderSet, ControllerProviderSet, ...)
       return nil, nil
   }
   ```
2. **`wire/wire_worker.go`**:
   ```go
   //go:build wireinject
   func InitializeWorker(cfg *bootstrap.Config) (*worker.App, error) {
       wire.Build(RepositoryProviderSet, UsecaseProviderSet, WorkerProviderSet, ...)
       return nil, nil
   }
   ```

---

## 11. Testing Strategy & Architectural Verification (`archtest`)

### 11.1 Colocated Tests for TDD
Every application handler, domain entity, and repository has its unit tests placed **directly beside the implementation file**:
- `internal/usecase/auth/otp_service.go` $\to$ `internal/usecase/auth/otp_service_test.go`
- `internal/kernel/money/money.go` $\to$ `internal/kernel/money/money_test.go`

Unit tests mock external dependencies using generated interface mocks (`mockery`).

### 11.2 Architectural Boundary Linter (`tests/archtest/arch_test.go`)
To guarantee that Clean Architecture boundaries never erode over time, an automated test suite (`services/core/tests/archtest/arch_test.go`) inspects the Go AST in CI using `golang.org/x/tools/go/packages`:

1. **Clean Architecture Import Matrix**:
   - **`internal/kernel`**: May import standard library and `github.com/google/uuid` only (UUIDv7 generation exception per FR-011 and research R3/R5). Never imports domain, usecase, or infrastructure.
   - **`internal/domain`**: May import `internal/kernel` and standard library only. Strictly forbids `internal/usecase`, `internal/infrastructure`, `internal/presentation`, `wire`, `gin`, or `gorm`.
   - **`internal/usecase`**: May import `internal/domain`, `internal/kernel`, and standard library only. Strictly forbids `internal/infrastructure`, `internal/presentation`, `wire`, `gin`, `gorm`, `pgx`, or `amqp`.
   - **`internal/presentation/controllers`**: Must never import `internal/infrastructure/persistence` directly (controllers always execute through use cases).
   - **Worker packages**: Must never import `internal/presentation` (APIs and workers remain separate deployable units).

2. **AST Float-Money Ban & Confidence Allowance (INV-7, FR-011, FR-019a)**:
   - Walks AST definitions in `internal/kernel` and `internal/domain`.
   - Flags any `float32` or `float64` field, parameter, or type whose identifier matches monetary keywords: `(?i)amount|balance|price|money|total|limit|minor`.
   - **Explicit Allowance**: Confidence and probability fields (matching `(?i)confidence`) are explicitly permitted to be `float64` / `float32` for AI predictions and calibration provenance per Invariant **INV-6**.

```go
func TestImportMatrix(t *testing.T) {
    // Enforces the table of rules (kernel, domain, usecase, presentation, worker)
    violations := CheckImportViolations(pkgs, DefaultImportRules)
    // Asserts zero architectural violations
}

func TestFloatMoneyRule(t *testing.T) {
    // Walks AST to verify monetary identifiers use int64 minor units (confidence allowed)
    violations := CheckFloatMoneyViolations(pkgs)
    // Asserts zero float money violations
}
```

---

## 12. Traceability & Invariants Compliance

| System Invariant | How `services/core` Enforces It |
|---|---|
| **INV-1 & INV-2 (Privacy & PII)** | No API endpoint accepts raw SMS. Scrubber filter validates payloads. |
| **INV-4 (No Direct AI Ingress)** | Mobile clients call only `core-api`. `core-api` acts as the authenticated gRPC proxy to `smartfinance-ai`. |
| **INV-5 (Schema Isolation)** | Postgres queries use `search_path=core`. Zero cross-schema joins to `ai`. |
| **INV-7 (Monetary Values)** | `kernel/money` enforces `int64` minor units. `archtest` fails if `float64` is introduced in domain entities. |
| **INV-10 (Contract First)** | `api/openapi.yaml` and `proto/` define external and internal boundaries before code generation. |
