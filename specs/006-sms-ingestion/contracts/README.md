# Contracts: Ingestion (006)

| Contract | Authority | Status |
|---|---|---|
| `GET /v1/catalog/taxonomy`, `GET /v1/catalog/templates` | `services/core/api/openapi.yaml` | sealed, validated 2026-11-06 |
| Template bundle format | `catalog/templates/bundle.schema.json` (JSON Schema 2020-12) | sealed, validated |
| Pattern subset | research R2 | sealed |
| Shared vectors | `testdata/scrubber-vectors.json`, `testdata/merchant-key-vectors.json` (new), `pii-redaction-vectors.json` (001) | consumed by 007 AI gate |

## Native ↔ Dart channel (`ir.smartfinance/capture`, extends 001/005)

| Method | Args → Result |
|---|---|
| `drainInbox` | `{limit:int}` → `[{contentHash, channel, sender, body, receivedAt}]` |
| `ack` | `{contentHashes:[String]}` → `void` |
| `updateAllowList` | `{senders:[String], packages:[String]}` → `void` |
| `readSmsInbox` | `{sinceMillis:int, afterId:int?, limit:int}` → `{items:[…], lastId:int?}` |
| `inboxStats` | → `{pending:int, lastCapturedAt:int?}` |

EventChannel `ir.smartfinance/capture/events` emits `{"type":"captured"}` (no content) so the foreground app drains promptly.

## Dart ports (consumed/implemented by 007)

```dart
abstract interface class TransactionClassifier {
  Future<Classification> classify(CapturedTxnDraft draft); // 006 default: TemplateHintClassifier (L1)
}
class Classification { String? categoryId; ClassLevel level; double? confidence; String? modelId; String? promptVersion; TxnStatus status; bool enqueueCloud; }
```

When `enqueueCloud` is true, 006 writes `pending_classifications` with the scrubbed merchant text and amount bucket. 007 owns the queue processing.

## CLI (core)

`api catalog validate --dir catalog/templates` (CI) · `api catalog publish --dir … [--dry-run --out file]` (operator, CI release) · both audit when not dry-run.
