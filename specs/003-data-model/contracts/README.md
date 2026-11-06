# Contracts: Unified Data Model (003)

The schema is the contract between features 005–011 (device and server) and between the device and the future sync replica. Sealed in this plan:

| Contract | Authority file | Consumers |
|---|---|---|
| Table definitions, enums, screen → column map | [`docs/architecture/data-model.md`](../../../docs/architecture/data-model.md) | all features |
| Global taxonomy v1 | [`catalog/taxonomy/v1.yaml`](../../../catalog/taxonomy/v1.yaml) (15 roots, 47 leaves, M01 display groups; merged with the AI service taxonomy 2026-11-07; validated) | device seed, core seed + `GET /v1/catalog/taxonomy` (006), AI enum (007), M01 (007/008) |
| Fingerprint formula | research R8 | 006 dedupe, 008 manual entry |
| Proto `Level` ↔ `class_level` mapping | data-model.md §6 | 007 |

## Device repository interfaces (Dart, consumed by 005–011)

Feature 003 provides these repositories in `apps/mobile/lib/data/local/repositories/`. Later features add query methods but must not bypass them to write tables directly, because the invariants live here.

| Repository | Key methods (003 scope) | Invariants enforced |
|---|---|---|
| `AccountRepository` | `upsertDiscovered(bankId?, senderId, last4)`, `create(...)`, `update(...)`, `softDelete(id)`, `watchAll()` | (bank, kind, last4) uniqueness; single primary; never accepts a full PAN or holder name |
| `TransactionRepository` | `insertCaptured(draft)` (fingerprint-aware upsert), `insertManual(draft)`, `update(id, patch)`, `softDelete(id)`, `restore(id)`, `purgeDeletedOlderThan(30d)`, `watchLedger(filter)` | amount rule, enums, fingerprint uniqueness, `version` bump, account `last_message_at`/`reported_balance` refresh in the same transaction |
| `SplitRepository` | `replaceSplits(txId, splits)`, `clearSplits(txId)` | Σ splits = parent; ≥ 2 rows; each > 0 |
| `CategoryRepository` | `taxonomy()`, `userCategories()`, `createUserCategory(parentId, name)` | parent exists and is active |
| `RuleRepository` | `upsertFromCorrection(merchantKey, categoryId, userCategoryId?)`, `findActive(merchantKey)` | one active rule per key |
| `RawMessageRepository` | `insertIfNew(channel, sender, body, receivedAt)`, `markParsed(...)`, `purgeExpired(now)` | content-hash idempotency; body cleared at `purge_after` |
| `CryptoRepository` | `addWallet(...)`, `replaceAssets(walletId, assets)`, `watchPortfolio()` | address uniqueness; integer-only value math with overflow flag |
| `NotificationRepository` | `add(kind, params, route)`, `markAllRead()`, `dismissAll()`, `watchUnreadCount()` | — |
| `SettingsRepository` | typed getters/setters for the keys in data-model §2.13 | no secrets |

## Server data access (Go, consumed by 005–007)

Ports in `services/core/internal/domain/ports/postgres/`: `UserRepository`, `DeviceRepository`, `AuditLogRepository`, `TaxonomyRepository`, `TemplateBundleRepository`, `OutboxRepository`, `ProcessedEventRepository`, all exposed via `RepositoryFactory` (backend-architecture §6.1). 003 provides the entities, ports, GORM models, and migrations. Use-case methods arrive with their features (005 users/devices, 006 bundles, 007 outbox usage).

AI data access (Python, consumed by 007): `smartfinance_ai.storage` module with `MerchantStore.knn(embedding, k)`, `ClassificationCache.get/put`, `LlmCallLog.record`, `FeedbackStore.upsert_vote`, using `psycopg` 3 with the `pgvector` adapter.
