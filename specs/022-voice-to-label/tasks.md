---

description: "Task list for 022-voice-to-label"
---

# Tasks: Voice-to-Label

**Input**: `specs/022-voice-to-label/`. Consumes the sealed 007 `POST /v1/search/interpret` and `POST /v1/feedback`, and the 008 ledger notifier.

**Prerequisites**: 007 interpret use case and AI `SemanticSearch`; 008 `LedgerTransaction` + `updateTransaction`; 004 Receipt kit.

**Tests**: Required, written first. Table tests for the parser and matcher, a property test for the parser, a fake-transport test for the resolver, goldens for the sheet once `c29` is approved.

## Redesign, 2026-12-08

The product owner moved the intelligence to the AI service and put the UI back on the
drawing board (ADR-0017). Phases 1–8 below are the original on-device plan and stay as the
record of what was built; the Dart parser, matcher, resolver and apply path remain in the
app as the **offline fallback**, which is the only thing that works with no network.

Phase 9 is the current plan. T014–T016 are **withdrawn**: `speech_to_text` is not added,
and the first `c29` mockup was superseded by the UI rework. Its v2 has been in the
Calm money v2 register of `SCREEN_CATALOG.md` since 2026-12-10, so T031 can start.

| Screen | Assets | Status |
|---|---|---|
| c29 Voice-to-label | `docs/design-system/screens/c29_voice_to_label_v2.{html,png}` | see row `c29` of the v2 register in `SCREEN_CATALOG.md` |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup & contract

- [x] T001 [back] Seal the contract: add optional `category_id` to `InterpretResponse.filter.merchants[]` in `services/core/api/openapi.yaml` exactly as `contracts/openapi-delta.md` specifies, and verify `oasdiff breaking` against `main` reports nothing (FR-012, INV-10)
- [x] T002 [P] [design] Create `docs/design-system/screens/c29_voice_to_label.{html,png}`: S04 search bar with the mic in idle / listening / unavailable states, and the voice sheet in its five states (listening, matched with the row preview, ambiguous with two rows, not found, replacing a user label). Receipt tokens only, RTL `lang="fa"`, 0px corners, `../fonts/fonts.css`, inline SVG, synthetic amounts. Add the row to `docs/design-system/SCREEN_CATALOG.md` as Pending
- [x] T003 [P] [design] Write `docs/architecture/adr/0017-server-side-persian-stt.md` from the template: context, the rejected server-side STT with the INV-1/INV-2 reasoning, the on-device decision and its cost (no `fa-IR` model on every device), and consequences

## Phase 2: Core contract passthrough `[back]`

- [x] T004 [back] Red: extend `services/core/internal/usecase/search/interpret_test.go` so a `SemanticSearch` stub returning a merchant with `category_id` asserts the field reaches `InterpretResponse.filter.merchants[0].category_id`; then add `CategoryID string \`json:"category_id,omitempty"\`` to `InterpretMerchant` and fill it in `Execute` (FR-012)
- [x] T005 [back] Verify `go build ./... && go test ./internal/usecase/search/...` and `golangci-lint run ./internal/usecase/search/...` are clean

## Phase 3: Utterance parsing `[front]` (TDD)

- [x] T006 [front] Red: write `apps/mobile/test/features/voice_label/voice_amount_parser_test.dart` as a table over ≥ 25 synthetic transcripts — «۱۲۰ اسنپ», «120 snapp», «صد و بیست هزار تومان اسنپ», «۱۲۳۵۰۰ تومان اسنپ», «دو میلیون تومان دیجی‌کالا», «۱۲۰۰۰۰ ریال تاکسی», «۱۲۰ تا اسنپ», filler words, no number, no merchant, out of range — asserting `amount_minor`, `currency == 'IRR'`, `merchant_token`, and each typed failure (FR-003, FR-004, FR-005, FR-007 of the spec's parser scope)
- [x] T007 [front] Green: implement `apps/mobile/lib/features/voice_label/domain/voice_utterance.dart` (`ParsedVoiceLabel`, `VoiceParseFailure`, `SpokenScale`) and `voice_amount_parser.dart` — Persian/ASCII digits, number words to میلیارد, the `و` connector, unit words, filler removal, the bare-number convention, `int64` range guard. Integer arithmetic only; no `double` in the file (FR-006)
- [x] T008 [front] Write `apps/mobile/test/features/voice_label/voice_amount_parser_property_test.dart`: generate amounts in `[1, 10^12]`, render each in several spoken forms (digits, Persian digits, word form, with and without unit words), and assert the parse round-trips to the same `amount_minor`; also assert the parser never throws on arbitrary Persian text and never returns a negative or out-of-range amount

## Phase 4: Matching `[front]` (TDD)

- [x] T009 [front] Red: write `apps/mobile/test/features/voice_label/voice_label_matcher_test.dart` covering the example (unlabelled ۱۲۳٫۵۰۰ beats user-labelled ۱۱۵٫۰۰۰ for a spoken ۱۲۰), the tolerance edges (exactly at `±max(spoken ÷ 10, 50_000)`, one unit outside), the ۵٫۰۰۰ تومان floor for small amounts, internal transfers and deleted rows excluded, the 90-day window, the ambiguity rule, the empty result, and the user-label flag (FR-007 … FR-010, FR-014)
- [x] T010 [front] Green: implement `voice_label_matcher.dart` — `LabelState`, `VoiceLabelMatch` (matched / ambiguous / notFound), integer tolerance and ranking, no `double`

## Phase 5: Merchant resolution `[front]` (TDD)

- [x] T011 [front] Red: write `apps/mobile/test/features/voice_label/merchant_resolver_test.dart` against a fake Dio transport: a success returning merchant key + display name + `category_id`; a response whose merchants are empty; a 503; a timeout; and the offline path resolving against distinct ledger merchants. Assert the request body carries only the scrubbed token (no amount, no row, no date) and that a card number in the token is scrubbed (FR-011, FR-013, spec US4)
- [x] T012 [front] Green: implement `data/merchant_resolver.dart` reusing `SmartSearchService.scrubQuery` and `/v1/search/interpret`, with the 2.5 s timeout, the local-ledger fallback, and `MerchantResolution` carrying `source` plus `model_id`/`prompt_version` when it came from the service (NFR-002, INV-6)

## Phase 6: Applying the label `[front]` (TDD)

- [x] T013 [front] Red then green: `voice_label_apply_test.dart` and `data/voice_label_apply.dart` — a confirmed match writes merchant, category, `level = manual`, `confidence = 100` and leaves amount/direction/account/time untouched; undo restores all four previous values; exactly one `/v1/feedback` call with an `Idempotency-Key`, only with consent, and a feedback failure does not affect the local write (FR-015 … FR-017)

- [x] T013a [front] Seed one synthetic unlabelled debit of `1_235_000` minor units (۱۲۳٫۵۰۰ تومان, three days old, fallback category, confidence 41) into the Arash demo persona in `ledger_repository.dart`, so the worked example has a row to land on, and extend `LedgerTransaction.copyWith` with `modelId`/`promptVersion` so a voice label can record its own provenance (INV-6)
- [x] T013b [front] Write `test/features/voice_label/voice_label_pipeline_test.dart`: transcript → parse → match → resolve (stub transport) → confirm → the seeded ۱۲۳٫۵۰۰ row is labelled اسنپ, the ۱۱۵٫۰۰۰ اسنپ row is untouched, nothing is created or deleted, only `/v1/search/interpret` is called and its body carries neither amount nor row id, and undo restores the row. Also the offline variant, which resolves from local ledger merchants

## Phase 7: Capture and UI `[front]` — WITHDRAWN by the 2026-12-08 redesign

- [ ] ~~T014~~ [front] Add `speech_to_text` to `apps/mobile/pubspec.yaml` and `RECORD_AUDIO` to the Android manifest; implement `presentation/voice_capture_controller.dart` behind a `VoiceRecognizer` interface with `onDevice: true` and an availability probe, and test with a fake recognizer that the controller never starts a non-on-device session and reports `unavailable` when no `fa-IR` on-device model exists (FR-001, FR-002)
- [ ] ~~T015~~ [front] Implement `presentation/voice_label_sheet.dart` to the approved `c29`: listening, matched, ambiguous, not-found, and replace-a-user-label states, the two-step confirmation, and the undo snackbar
- [ ] ~~T016~~ [front] Wire the mic into the S04 search bar in `ledger_screen.dart` and add goldens for every c29 state

## Phase 8: Verification

- [x] T017 [front] `flutter analyze` clean; `flutter test` green apart from 19 golden mismatches that also fail on `main` (local font rendering, 14 of them in `receipt_golden_test.dart`, which renders no ledger data); grep the feature for `double`/`float` and assert no hit near money (INV-7)
- [x] T018 [front] Benchmark parse + match over a 5,000-row synthetic ledger and record it stays under 50 ms (NFR-001)
- [x] T019 [back] Re-run `oasdiff breaking` and `buf breaking` on the final diff; update `docs/design-system/SCREEN_CATALOG.md` and `specs/022-voice-to-label/spec.md` with the approval evidence once the designer gives it

## Phase 9: AI-side voice pipeline `[ai]` + `[back]` (the current plan)

- [x] T020 [design] Rewrite `docs/architecture/adr/0017-server-side-persian-stt.md`: the measured model comparison, the vocabulary-biasing finding, the four options, and what the decision narrows in INV-1 and ADR-0002
- [x] T021 [ai] Seal `proto/smartfinance/ai/v1/voice.proto`: `VoiceLabelService.ResolveVoiceLabel`, `oneof {audio, transcript}`, at most 25 `CandidateTransaction` (`int64` minor units + ISO 4217), `LabelSource`, `VoiceOutcome`, proposals carrying `level` / `stt_model_id` / `model_id` / `prompt_version` (INV-6, INV-10). `buf lint` clean; regenerate the Go and Python stubs
- [x] T022 [ai] `voice/utterance.py`: Persian amount (digits, number words, multipliers, unit words, the thousands convention), merchant words, and relative-day hints. Integer arithmetic only (INV-7), never raises
- [x] T023 [ai] `voice/matcher.py`: the deterministic floor — `±max(spoken ÷ 10, 50_000)`, the 90-day window, unlabelled → closest → newest, the tie band, and no amount filter when the phrase named no amount
- [x] T024 [ai] `voice/transcribe.py`: OpenAI-compatible transcription client with `language=fa`, the merchant dictionary as recognition vocabulary, one fallback model, a 1 MiB cap and a media-type allowlist
- [x] T025 [ai] `voice/merchants.py`: merchant words → key, display name and category, dictionary first, then per-word and adjacent-pair lookups, then the merchant index
- [x] T026 [ai] `prompts/voice_label.v1.toml` and `voice/resolver.py`: scrub, read, shortlist, then ask the LLM with request-local refs and a schema pinned to this request's rows and the taxonomy; fall back to the matcher when the LLM is unavailable; never write
- [x] T027 [ai] `server/services.py` `VoiceLabelService`, the converters in `server/convert.py`, the `stt_*` settings, and `build_voice_resolver` in `server/app.py`; UNAVAILABLE when no recognition endpoint is configured
- [x] T028 [ai] Tests: `tests/voice/` (utterance, matcher, transcriber, merchants, resolver, eval harness) and `tests/server/test_voice_service.py` over a real in-process gRPC server — including that device row ids and Rial amounts never reach a prompt, and that a card number in the phrase is scrubbed first
- [x] T029 [ai] `evals/datasets/voice_v1.jsonl` + `voice_ledger_v1.json` + `evals/voice.py` + `smartfinance-ai eval-voice` + `make eval-voice`: which row a loose phrase picks, by phrasing, with the refusal rate for phrases that should match nothing
- [x] T030 [back] `POST /v1/voice/label` in `services/core/api/openapi.yaml` (multipart audio + the candidate shortlist, amounts as decimal strings), `ports.VoiceLabel`, the gRPC adapter, the use case and the handler; `oasdiff breaking` clean (INV-4, INV-10)
- [x] T038 [back] Fixes from the review before landing, tests first: voice gets its own circuit breaker, because the AI service answers `UNAVAILABLE` when no speech provider is configured or it is down, and five such answers used to stop classification for every user; a device may send 60 requests an hour, the 429 the contract already promised; `cache` joins the `level` enum, which the AI side returns since T037
- [x] T033 [front] Data layer only: `CoreApiClient.resolveVoiceLabel` (multipart) and `VoiceLabelRepository`, which picks at most 25 scrubbed rows, maps the answer back onto local rows, and falls back to the on-device parser and matcher when core-api cannot answer
- [x] T039 [front] Fixes from the review before landing, tests first: the device clock is sent in UTC, because a local ISO string has no offset and core answered 422 to every real request; merchant, note and transcript are scrubbed on the device (INV-2), and so is the merchant in the feedback vote; text is cut to the contract's 120 and 300 characters; the voice call waits 27 s, above core's 25 s, instead of the client's 12 s
- [ ] T031 [front] Build the capture and confirmation UI to `c29` v2. The data layer it calls (T033) is done; what is missing is the screen
- [ ] T034 [ai] Cover a real audio round trip in CI. `tests/integration/test_stt.py` (`make test-stt`) does it against the real provider, but it needs a recording and a key, so nothing in CI proves recognition still works
- [x] T032 [ai] Raise the `eval-voice` gate as the misses close: phrases with no amount (nothing in a bare unlabelled row says which merchant it is), and a phrase naming a merchant no row plausibly is. **2026-12-09:** the gate is now 0.85 (holdout 92.3%, tune 100% after T035). Still open: v08, a phrase with no amount whose only two candidates share the same note. **2027-01-01:** the gate is now 0.9. `gpt-5.4-mini` gets every holdout case right, v08 included, in five runs; `gpt-4o-mini` did not
- [x] T036 [ai] `voice/cache.py`: a short-lived LRU of answers keyed by a digest of the phrase, the shortlist, the user's day, the taxonomy version and the prompt ref. A hit rewrites only the provenance level; a deterministic fallback answer is never cached
- [x] T037 [ai] Fixes from the review before landing, tests first: the gRPC message limit is above the 1 MiB recording limit instead of equal to it (a full-length recording was refused); a cached answer reports `LEVEL_CACHE` instead of an unspecified level (INV-6); a candidate's merchant text goes through the PII gate before the prompt, as its note already did (INV-2); merchant lookups run off the event loop, each text once per request
- [x] T035 [ai] No-op guard in `voice/resolver.py`: when an amount was heard, a proposal that would write the merchant a row already carries gives way to the best-ranked row in the amount window that the label would change, and such rows are dropped from the alternatives; the exact-amount pointer still wins. Prompt `voice_label` 1.3.0 says the same. Fixes v01–v03 («۱۲۰ اسنپ» picked the row already labelled اسنپ)

## Dependencies

- T001 before T004. T002 before T015 and T016, and only after the designer writes APPROVED.
- T006 → T007 → T008. T007 before T009 (the matcher consumes `ParsedVoiceLabel`).
- T009 → T010. T011 → T012. T010 and T012 before T013.
- T013 before T015. T014 before T016.
- T017 … T019 last.
- T020 → T021 → (T022 … T026) → T027 → T028. T021 before T030. T029 after T026.
- T030 before T033 before T031. T032 after T029. T034 after T030. T035 before raising the T032 gate. T036 after T027. T037 last of the `[ai]` work so far.
