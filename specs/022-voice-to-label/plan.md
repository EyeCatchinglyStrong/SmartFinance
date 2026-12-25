# Implementation Plan: Voice-to-Label

**Spec**: `specs/022-voice-to-label/spec.md` | **Date**: 2026-12-08

> **Superseded in part on 2026-12-08.** This is the original on-device plan. Decision 1 was
> reversed by [ADR-0017](../../docs/architecture/adr/0017-server-side-persian-stt.md): speech
> recognition and row selection run in `services/ai` behind `POST /v1/voice/label`. What this
> plan built in Dart (parser, matcher, resolver, apply path) stays as the offline fallback.
> The current contract is in `contracts/openapi-delta.md` and `proto/smartfinance/ai/v1/voice.proto`,
> and the current task list is phase 9 of `tasks.md`.

## Summary

The user speaks two facts — roughly how much, and who they paid — and one existing ledger row gets a label. Speech recognition, parsing, matching, and the write all happen on the device. The one thing the device cannot do is decide that «اسنپ» means the merchant اسنپ in category `transport.ride_hailing`: that knowledge lives in the AI service's L2 dictionary and L3 pgvector index, and it is already exposed through `POST /v1/search/interpret` on `core-api`, which reaches the AI service over gRPC. So the merchant token — and nothing else — crosses the network.

## Technical Context

**Language/Version**: Dart 3.14 / Flutter 3.50 (device), Go 1.26 (`core-api` passthrough). No Python change: the AI service already returns everything needed.

**New dependency**: `speech_to_text` ^7 (Flutter), Android `RECORD_AUDIO`.

**Testing**: `flutter test` for the parser (table + property tests), the matcher (table tests), the resolver (fake transport), and the apply use case; `go test` for the interpret passthrough; `oasdiff breaking` for the contract.

**Storage**: none new. The label is written through the existing in-memory `LedgerNotifier` (and, once 003's `drift` store lands, through the same seam).

## Constitution Check

| Rule | How this plan satisfies it |
|---|---|
| **INV-1 / spirit** | Audio never leaves the device: on-device `SpeechRecognizer` only, never a cloud recogniser, never a file. |
| **INV-2** | The only text that egresses is the merchant token, through the existing `SmartSearchService.scrubQuery` PII gate. The amount, the row, the account, and the date never egress. |
| **INV-3** | The device writes the label; the server is told nothing about the row. |
| **INV-4** | Merchant resolution goes device → `core-api` → (gRPC) AI service. No mobile→AI path. |
| **INV-6** | A resolution that came from the service carries `model_id` and `prompt_version`; a confirmed write records `level = manual`, `confidence = 100`, which is the provenance of a user decision. |
| **INV-7** | `int64` minor units in Rials with `IRR` throughout. Tolerance and ranking use integer division only; the test suites assert no `double` appears. |
| **INV-9** | No admin surface touched. |
| **INV-10** | One additive, optional response field (`InterpretResponse.filter.merchants[].category_id`). `oasdiff breaking` must stay clean; `proto/` is unchanged, so `buf breaking` is trivially clean. |
| **Article I** | Tasks split by domain: `[design]` for the mockup, `[front]` for Dart, `[back]` for the Go passthrough, `[devops]` for nothing (no CI change needed). |
| **Article II §2** | The contract is sealed in this plan, before tasks — see `contracts/`. |

## Decision 1: speech-to-text runs on the device (reversed by ADR-0017)

Rejected: any server-side STT. Audio is the rawest user content in the product. A transcript can be scrubbed; an audio buffer cannot be inspected for an account number before it is transcribed, so sending it would mean shipping exactly the content INV-1 and INV-2 exist to keep local, with no gate able to see inside it. The product also has no audio ingress anywhere, and adding one would need an ADR of its own, a retention policy, and a second PII gate.

Chosen: Android `SpeechRecognizer` in on-device mode, locale `fa-IR`, through the `speech_to_text` plugin. Concretely, `onDevice: true` on `listen()`, which maps to `createOnDeviceSpeechRecognizer` on API 33+ and `EXTRA_PREFER_OFFLINE` below it. This has a real cost: on-device Persian is not present on every device, and when it is absent the mic must be disabled rather than silently falling back to Google's cloud recogniser — the plugin's default would do exactly that, so the flag is not optional and is asserted in a test. Typing stays the primary way to search; voice is an accelerator.

Reversed on 2026-12-08; the reasons and the measurements are in `docs/architecture/adr/0017-server-side-persian-stt.md`.

## Decision 2: the merchant token resolves through the existing `/v1/search/interpret`

`SemanticSearch` answers "which categories and merchants does this sentence mean", over the same 371-entry/593-name L2 seed and the same `multilingual-e5-small` kNN index the cascade uses, with a `0.90` similarity floor for merchant names. `InterpretUseCase` already scrubs the query, checks the taxonomy version, and maps `MerchantMatch` into the REST response. The device already has a client for it (`smart_search_service.dart`) with its own PII scrubber.

So no new endpoint, no new RPC, and no new knowledge mechanism. One gap: `InterpretUseCase` drops `MerchantMatch.category_id` when mapping to `InterpretMerchant`, and a label needs a category. The fix is an additive optional field on the REST response, filled from a proto field that already exists.

Alternative considered and rejected: deriving the category from `filter.category_ids`. Those come from the *category* phrase index, not from the merchant, so «اسنپ» would resolve to whatever category phrase happens to sit near the word — it answers a different question.

## Decision 3: matching is deterministic, local, and confirmation-gated

Matching needs the ledger, the ledger is on the device (INV-3), so the matcher is Dart. It is a pure function of `(parsed utterance, rows, now)` so it is table-testable without a widget or a socket.

```
tolerance   = max(spoken ÷ 10, 50_000)            // integer, ±10% with a ۵٫۰۰۰ تومان floor
eligible    = rows where !deleted && !internalTransfer
                     && |amount − spoken| ≤ tolerance
                     && now − occurredAt ≤ 90 days
rank        = (labelState, |amount − spoken|, −occurredAt)   // unlabelled first, closest, newest
ambiguous   = top two share labelState && |d₁ − d₂| ≤ spoken ÷ 100
```

`labelState` is `unlabelled` when the category is the fallback `other.uncategorized` or the merchant text is empty; `aiLabelled` for `deterministic`/`dictionary`/`embedding`/`llm`; `userLabelled` for `userRule`/`manual` with a real category. Unlabelled outranks both — that is what makes «۱۲۰ اسنپ» pick the unlabelled ۱۲۳٫۵۰۰ row over an already-labelled اسنپ row at ۱۱۵٫۰۰۰ that sits closer to nothing but the spoken number. A `userLabelled` winner is still only a *candidate*: the sheet names the label it would replace and asks a second time. Nothing is written without a tap, so no label is ever silently overwritten.

## Project Structure

```
apps/mobile/lib/features/voice_label/
  domain/
    voice_utterance.dart          # ParsedVoiceLabel, ParseFailure, LabelState, VoiceLabelMatch
    voice_amount_parser.dart      # transcript -> ParsedVoiceLabel | ParseFailure   [front]
    voice_label_matcher.dart      # (parsed, rows, now) -> VoiceLabelMatch          [front]
  data/
    merchant_resolver.dart        # /v1/search/interpret + local-ledger fallback    [front]
    voice_label_apply.dart        # confirm -> updateTransaction + /v1/feedback     [front]
  presentation/
    (T031: the capture and confirmation screen, built to c29 v2)                    [front]

apps/mobile/test/features/voice_label/
  voice_amount_parser_test.dart       voice_amount_parser_property_test.dart
  voice_label_matcher_test.dart       merchant_resolver_test.dart
  voice_label_apply_test.dart

services/core/internal/usecase/search/interpret.go       # + CategoryID passthrough [back]
services/core/api/openapi.yaml                           # + merchants[].category_id [back]
docs/design-system/screens/c29_voice_to_label_v2.{html,png} # [design]
docs/architecture/adr/0017-server-side-persian-stt.md    # [design-adjacent, docs]
```

## Contract

`contracts/openapi-delta.md` holds the exact diff: one optional `category_id` string on `InterpretResponse.filter.merchants[]`. Nothing is removed, nothing becomes required, so `oasdiff breaking` reports nothing. `proto/` is untouched.

## Complexity Tracking

| Risk | Mitigation |
|---|---|
| Recogniser availability on real devices | Disabled mic state is specified and tested; typing is unaffected. |
| Tolerance window chosen without data | Ambiguity path turns a bad window into a question, not a wrong write. |
| Flutter tests need a Flutter SDK not on `PATH` in CI containers | Tests are plain `flutter test`; no new runner. |
| `speech_to_text` pulls platform plugins into unit tests | The capture controller is behind an interface; the parser, matcher, resolver, and apply tests never import the plugin. |
