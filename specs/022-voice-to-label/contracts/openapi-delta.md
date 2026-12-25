# Contract delta — 022 voice-to-label

Sealed during `/speckit-plan`, before tasks (Constitution Article II §2).

**Extended by the 2026-12-08 redesign (ADR-0017).** Two additions came with it, both
additive: `POST /v1/voice/label` in `services/core/api/openapi.yaml` (multipart: the JSON
`request` part, and an optional `audio` part of at most 1 MiB), and
`proto/smartfinance/ai/v1/voice.proto` with `VoiceLabelService.ResolveVoiceLabel`. The
sections "gRPC" and "No new endpoint" below describe the original on-device plan and are
kept as its record.

## REST — `services/core/api/openapi.yaml`

One additive, optional field. `InterpretResponse.filter.merchants[]` gains `category_id`:

```diff
             merchants:
               type: array
               items:
                 type: object
-                properties: {merchant_key: {type: string}, display_name_fa: {type: string}, score: {type: number}}
+                properties:
+                  merchant_key: {type: string}
+                  display_name_fa: {type: string}
+                  score: {type: number}
+                  # Category the catalog holds for this merchant, for labelling a transaction (022).
+                  # Empty when the match came from a name index with no category behind it.
+                  category_id: {type: string}
```

Why: labelling a transaction needs a category for the resolved merchant. The AI service
already returns it (`smartfinance.ai.v1.MerchantMatch.category_id`), and `InterpretUseCase`
currently drops it. Deriving the category from `filter.category_ids` instead would be wrong —
those come from the category-phrase index, not from the merchant.

Compatibility: a new optional response property. Nothing removed, nothing made required, no
enum narrowed, no request change. `oasdiff breaking` against `main` must report nothing.

## gRPC — `proto/`

Unchanged. `MerchantMatch.category_id` already exists on `SemanticSearchResponse`, so
`buf breaking` has nothing to compare. No new RPC and no new message: the device reaches the
AI service only through `core-api` (INV-4).

## No new endpoint

Voice-to-label adds no REST path. It composes two that exist:

| Step | Endpoint | Body that leaves the device |
|---|---|---|
| Resolve the spoken merchant token | `POST /v1/search/interpret` | the scrubbed token only — no amount, no row, no date |
| Report the correction (consented) | `POST /v1/feedback` | merchant text, merchant key, from/to category, from level |

Speech recognition, parsing, matching, and the label write have no endpoint at all: they run on
the device (INV-1, INV-3).

## Verification

```bash
oasdiff breaking <(git show main:services/core/api/openapi.yaml) services/core/api/openapi.yaml
buf breaking proto --against '.git#branch=main'
```
