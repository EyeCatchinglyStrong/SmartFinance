# Contracts: Classification (007)

| Contract | Authority | Status |
|---|---|---|
| gRPC `Classifier`, `Knowledge`, `SearchInterpreter` | `proto/smartfinance/ai/v1/{classifier,knowledge,search}.proto` | sealed, `buf lint` OK 2026-11-06 |
| RabbitMQ payloads | `proto/smartfinance/events/v1/events.proto` (CloudEvents data = protojson) | sealed |
| REST `/v1/classify`, `/v1/classify/jobs[/{id}]`, `/v1/feedback`, `/v1/catalog/merchant-dictionary`, `/v1/search/interpret` | `services/core/api/openapi.yaml` | sealed, validator OK |
| Synonyms | `catalog/taxonomy/synonyms.fa.yaml` | sealed in T003 |
| Prompts | `services/ai/prompts/{classify,search}.v1.yaml` | versioned data, change = new version |

Note: `proto/smartfinance/ai/v1/diagnostics.proto` (001) stays. Since 001's `Level` sketch in architecture §10.2 used unprefixed enum values, the sealed proto uses buf-STANDARD prefixed names (`LEVEL_CACHE` …). architecture.md §10.2 is updated to link here (task).

## Routing keys & queues

| Routing key | Producer → consumer queue | Idempotency |
|---|---|---|
| `classify.job.requested` | core outbox → `ai.classify.jobs` | `ai.processed_events` |
| `classify.job.completed` | ai outbox → `core.classify.results` | `core.processed_events` |
| `feedback.submitted` | core outbox → `ai.feedback` | `ai.processed_events` |
| `dictionary.updated` | ai outbox → `core.dictionary.updated` | idempotent by version |
| `user.deleted` | core outbox → `ai.user_deleted` | idempotent delete |

Retry queues `<queue>.retry.{10s,1m,10m}`, DLQ `<queue>.dlq` after 5 attempts.

## Device ports

`TransactionClassifier` (006) implemented by `CascadeClassifier`; `ClassificationSync` (pending queue worker); `CategoryPickerResult {categoryId, userCategoryId?}` returned by route `categoryPicker`.
