# Contracts: Classification (007)

| Contract | Authority | Status |
|---|---|---|
| gRPC `ClassifierService`, `KnowledgeService`, `KnowledgeAdminService` | `proto/smartfinance/ai/v1/{classifier,knowledge,types}.proto` from the AI service stack (Roham's PRs #3, #14, #23, #24, #28) | **authority since 2026-11-07** (user decision); this feature adds non-breaking fields/RPC in 007 T013 |
| RabbitMQ payloads | `proto/smartfinance/events/v1/events.proto` (CloudEvents data = protojson) | sealed |
| REST `/v1/classify`, `/v1/classify/jobs[/{id}]`, `/v1/feedback`, `/v1/catalog/merchant-dictionary`, `/v1/search/interpret` | `services/core/api/openapi.yaml` | sealed, validator OK |
| Synonyms | `catalog/taxonomy/synonyms.fa.yaml` | sealed in T003 |
| Prompts | `services/ai/src/smartfinance_ai/prompts/{classify,search}.v1.toml` | versioned data, change = new version |

Note: `proto/smartfinance/ai/v1/diagnostics.proto` (001, `DiagnosticsService`) stays. Since 001's `Level` sketch in architecture §10.2 used unprefixed enum values, the sealed proto uses buf-STANDARD prefixed names (`LEVEL_CACHE` …). architecture.md §10.2 is updated to link here (task).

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

## LedgerFilter (added to `KnowledgeService` as `InterpretLedgerQuery`, 007 T013)

```proto
message InterpretLedgerQueryRequest { string query = 1; string locale = 2; string today_jalali = 3; int32 taxonomy_version = 4; string request_id = 5; optional bool allow_llm = 6; }
message LedgerFilter { repeated string category_ids = 1; repeated MerchantMatch merchants = 2; string direction = 3; string jalali_from = 4; string jalali_to = 5; int64 amount_min_minor = 6; int64 amount_max_minor = 7; repeated string text_terms = 8; }
message InterpretLedgerQueryResponse { LedgerFilter filter = 1; string explanation_fa = 2; float confidence = 3; string model_id = 4; string prompt_version = 5; repeated string retrieved_ids = 6; }
```

`MerchantMatch` is the existing message in the AI service's `knowledge.proto`. An unset `allow_llm` means true. `model_id` is the LLM, the embedding model when the LLM did not answer, or `rules` when no model was needed. Every list holds alternatives: a row has to match one entry of each list that is not empty. How it works: [`docs/ai/semantic-search.md`](../../../docs/ai/semantic-search.md). The help assistant (`KnowledgeService.Answer`, RAG over docs with citations) also counts toward rubric #59.
