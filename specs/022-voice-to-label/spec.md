# Feature Specification: Voice-to-Label

**Feature Branch**: `022-voice-to-label` (implementation on `sprint3/Ai/feat/voice-to-label`)

**Created**: 2026-12-08

**Status**: Redesigned on 2026-12-08 by the product owner's decision: the UI is being reworked and the intelligence moves to the AI service. Speech recognition and row resolution now run server-side (ADR-0015). The AI side is implemented and tested — STT client, utterance reader, deterministic matcher, LLM resolver, gRPC service, and an eval that scores it. `[back]` core-api passthrough and all `[front]` work are not started; the `c29` mockup is superseded by the UI rework.

**Input**: "The user speaks a short Persian phrase and the app labels an existing transaction with it. They say «۱۲۰ اسنپ» and the app finds the already-recorded transaction whose amount is about 120 thousand Toman — in the example the real row was ۱۲۳,۵۰۰ تومان — and sets its merchant and category to اسنپ."

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: `c29_voice_to_label.{html,png}` in `docs/design-system/screens/` — a mic affordance in the S04 search bar plus the voice confirmation sheet (listening, heard, matched, ambiguous, not-found, already-labelled states).
- **Receipt design-system elements used**: `SearchField` (S04), `ReceiptSheet`, `LedgerRow` (compact, as the matched row preview), `ReceiptChip`, `ConfirmDialog` copy conventions, `ReceiptSnackbar` (undo), `EmptySlip` (not-found state).
- **Design-system additions required**: (1) a **mic state** for `SearchField` (idle / listening / unavailable); (2) a **voice confirmation sheet** showing the heard phrase, the parsed amount, the resolved merchant, and the single matched row with accept/reject; (3) an **already-labelled warning** row style for "this will replace «کافه لمیز»".
- **Human designer approval**: **PENDING**. No `[front]` task may start until the designer writes `APPROVED` for `c29` in `docs/design-system/SCREEN_CATALOG.md`.
- **Approver and date**: Mohammad Yavari — not yet given.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md` (row `c29`).

Non-visual work is not blocked: the utterance parser, the matcher, the merchant-resolution client, and the `[back]` contract passthrough are internal seams with no pixels, and they are specified and tested independently of the sheet's layout.

## Context

Correcting a label today costs several taps: open the ledger, find the row, open S05, pick a category, pick or type a merchant. People who have just paid for something remember two things — roughly how much, and who they paid. Voice-to-label turns exactly those two facts into a label on a row that already exists.

Nothing is created. The ledger rows come from SMS ingestion (006) or manual entry (008); this feature only writes `merchant`, `category_id`, and the classification provenance of **one existing row**, and only after the user confirms it.

The hard part is that the user is not precise, and should not have to be. The product owner's reference is an assistant they already talk to about money: they say «یه چیزی حدود صد و بیست اسنپ» and expect the right row to be found, without naming an amount to the Rial or pointing at a row. That forgiveness is the feature. A literal parser and a tolerance window are the floor under it, not the answer.

## Clarifications

### Session 2026-12-08

- Q: Where does speech recognition run? → A: **In `services/ai`**, against the OpenAI-compatible `/audio/transcriptions` endpoint of the gateway already configured for the LLM. Default model `groq.whisper-large-v3`, fallback `whisper-1`, `language=fa`, and the merchant dictionary sent as recognition vocabulary. ADR-0015 records the measurements behind this: without the vocabulary, every model tested loses the brand name («اسنپ» → «اسام»), which is the one word a label needs; `gpt-4o-transcribe` additionally fell out of Persian on one clip. An earlier draft chose on-device recognition for INV-1; the product owner rejected that trade, because Persian offline recognition is not good enough for the feature to exist.
- Q: Does the AI service see the user's transactions? → A: For this feature, yes — a shortlist the device chooses, at most 25 rows, scrubbed: `{row_id, amount_minor, currency, occurred_at, direction, merchant_display, category_id, label_source}`. No raw message text, no account or card number, no IBAN, no counterparty person name. They are used for the length of one request and are neither logged nor stored. Row ids are replaced by request-local refs (`r0`, `r1`) before any prompt, so device ids never reach a model. ADR-0002 keeps exact amounts out of *classification*; this is the deliberate exception, because the amounts are what make "the hundred-and-twenty-ish one" resolvable.
- Q: Who decides which row? → A: An LLM, given the transcript and that shortlist, with the deterministic matcher as the floor. The answer schema restricts the choice to this request's refs and to taxonomy ids, so the model cannot invent a row or a category, and it may answer "none" or name several rows as equally good. When the LLM is unavailable or over budget, the matcher's ranking answers instead and the provenance says so.
- Q: What does a bare spoken number mean? → A: Thousands of Toman — the convention people actually speak. `«۱۲۰»` → ۱۲۰٫۰۰۰ تومان → `1_200_000` Rial minor units. A bare number ≥ 1000 is read as Toman directly (`«۱۲۳۵۰۰»` → `1_235_000` minor), because nobody means 123 million by it. Explicit unit words override the convention: `تومان` → Toman, `هزار`/`هزار تومان` → thousands of Toman, `میلیون` → millions of Toman, `ریال` → Rials.
- Q: How wide is the amount tolerance? → A: `±max(spoken ÷ 10, 50_000)` minor units — ten percent, with a floor of ۵٫۰۰۰ تومان so small amounts stay matchable. Integer arithmetic only (INV-7).
- Q: How are candidates ranked? → A: (1) unlabelled before labelled; (2) smaller absolute amount distance; (3) more recent `occurred_at`. Only debits and credits are eligible — never internal transfers.
- Q: What counts as "already labelled"? → A: A row whose `category_id` is not the fallback `other.uncategorized` **and** whose classification level is `userRule` or `manual` — i.e. a label the user themself set. An AI-assigned label (`dictionary`, `embedding`, `llm`, `deterministic`) is a guess, so it ranks as labelled but is replaceable without a warning.
- Q: What happens on a tie? → A: If the top two candidates share label state and their amount distances differ by no more than one percent of the spoken amount, the match is **ambiguous**: the sheet lists them and the user taps one. Nothing is written without a tap.
- Q: What happens when nothing matches? → A: The sheet says what it heard and what amount it parsed, and offers to search the ledger with the merchant token instead. Nothing is written.
- Q: How is the merchant token resolved? → A: Inside the AI service, cheapest stage first: the normalized merchant key in the global dictionary (which folds away exactly the spacing, ZWNJ and Arabic-letter variation recognition produces), then the same lookup on each word and adjacent pair so «قبض اینترنت شاتل» finds «شاتل», then nearest neighbours in the merchant index. The device still has its own offline path through `POST /v1/search/interpret` and the merchants already in its ledger, for when there is no network.
- Q: Is a correction reported back? → A: Yes, as the existing consented, anonymised `POST /v1/feedback` vote, fire-and-forget with an `Idempotency-Key`, and only when the user has consented to contribution. It carries merchant text, merchant key, the previous and new category, and the previous level. No amount, no row id, no date.
- Q: Does the write go through the server? → A: No. The device is the system of record (INV-3). The AI service answers with a **proposal**; the device writes locally after the user confirms, and the consented feedback vote is the only other egress. A row the user labelled themselves is flagged in the proposal and takes a second confirmation.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Label a row by speaking an amount and a merchant (Priority: P1)

The user taps the mic in the ledger search bar, says «۱۲۰ اسنپ», and sees a sheet: heard «۱۲۰ اسنپ», amount ۱۲۰٫۰۰۰ تومان, merchant اسنپ (حمل‌ونقل), and one row — ۱۲۳٫۵۰۰ تومان, سه روز پیش, currently «دسته‌بندی‌نشده». They tap «ثبت برچسب» and the row becomes اسنپ / حمل‌ونقل, with an undo snackbar.

**Why this priority**: It is the feature. Everything else is a degraded path of it.

**Independent Test**: Seed a synthetic ledger containing one unlabelled debit of `1_235_000` minor units and a labelled اسنپ debit of `1_150_000`. Feed the transcript «۱۲۰ اسنپ» to the parser and matcher directly (no UI, no network) and assert the single match is the `1_235_000` row.

**Acceptance Scenarios**:

1. **Given** the transcript «۱۲۰ اسنپ», **Then** the parser yields `amount_minor = 1_200_000`, `currency = IRR`, `merchant_token = "اسنپ"`.
2. **Given** that parse and a ledger holding an unlabelled `1_235_000` debit and a user-labelled `1_150_000` debit, **Then** the matcher returns the `1_235_000` row — unlabelled wins over a closer-but-labelled row.
3. **Given** a confirmed match, **Then** the row's `merchant` becomes the resolved display name, `category_id` the resolved category, `level` becomes `manual`, `confidence_percent` 100, and the amount, direction, account, and occurred time are unchanged.
4. **Given** a confirmed match and contribution consent, **Then** exactly one `POST /v1/feedback` is sent with the previous and new category and a stable `Idempotency-Key`; a failure is swallowed and never blocks the local write.
5. **Given** the undo action, **Then** the row returns to its previous merchant, category, level, and confidence.

---

### User Story 2 - Spoken forms other than digits (Priority: P2)

The user says «صد و بیست هزار تومان اسنپ», or «۱۲۳۵۰۰ تومان اسنپ», or «۱۲۰ تا اسنپ». All three resolve to the same row.

**Why this priority**: Persian speakers mix digits, words, and unit words freely, and an on-device recogniser returns whichever it heard.

**Independent Test**: A property test over generated amounts and spoken renderings asserts the parser's output equals the generated amount, with no floating-point value anywhere in the path.

**Acceptance Scenarios**:

1. **Given** «صد و بیست هزار تومان», **Then** `amount_minor = 1_200_000`.
2. **Given** «۱۲۳۵۰۰ تومان», **Then** `amount_minor = 1_235_000`.
3. **Given** «دو میلیون تومان», **Then** `amount_minor = 20_000_000`.
4. **Given** «۱۲۰۰۰۰ ریال», **Then** `amount_minor = 120_000`.
5. **Given** a transcript with no number at all, **Then** the parse fails with `missing_amount` and nothing is matched.
6. **Given** a transcript with no word left after the number and the unit words, **Then** the parse fails with `missing_merchant`.
7. **Given** an amount beyond `10^15` minor units, **Then** the parse fails with `amount_out_of_range` — never an overflow or a wrapped `int64`.

---

### User Story 3 - Ambiguity, no match, and an existing label (Priority: P2)

Two rows sit equally close to the spoken amount, or none does, or the only candidate already carries a label the user set.

**Why this priority**: Silently labelling the wrong row, or overwriting the user's own correction, destroys trust in the whole cascade.

**Independent Test**: Three seeded ledgers — twin candidates, empty window, and a single `userRule`-labelled candidate — asserted against the matcher's three outcomes.

**Acceptance Scenarios**:

1. **Given** two eligible rows with the same label state whose amount distances differ by ≤ 1% of the spoken amount, **Then** the result is ambiguous, both rows are listed newest first, and no write happens until the user taps one.
2. **Given** no eligible row inside the tolerance window, **Then** the result is "not found", the sheet shows the heard phrase and the parsed amount, and offers a plain ledger search for the token.
3. **Given** the only candidate is labelled `userRule` or `manual` with a non-fallback category, **Then** the sheet shows which label will be replaced and requires a second, explicit confirmation.
4. **Given** any outcome, **Then** no row other than the confirmed one is modified, and no row is ever created or deleted.

---

### User Story 4 - Privacy and degradation (Priority: P1)

**Why this priority**: INV-1, INV-2, and INV-4 are non-negotiable and this feature introduces a microphone.

**Independent Test**: Record every network call made during a full voice-to-label run against a fake transport, and assert the bodies.

**Acceptance Scenarios**:

1. **Given** a full run, **Then** the only outbound requests are `POST /v1/search/interpret` carrying the scrubbed merchant token and `POST /v1/feedback`; no audio, no transcript, no amount, no row, no account, and no date leave the device.
2. **Given** a transcript containing a 16-digit card number, an IBAN, or an Iranian mobile number, **Then** the token sent to `/v1/search/interpret` has it replaced by a placeholder, as `SmartSearchService.scrubQuery` already does.
3. **Given** no on-device `fa-IR` recogniser, or a denied microphone permission, **Then** the mic is disabled with a Persian explanation and the rest of the ledger is unaffected.
4. **Given** the device is offline, **Then** the merchant token is resolved locally against ledger merchants and the label is still applied, with the explanation naming the offline path.
5. **Given** any request, **Then** the device never addresses the AI service directly (INV-4).

## Requirements *(mandatory)*

### Functional

- **FR-001**: Speech recognition runs on the device in `fa-IR` on-device mode. Audio is never transmitted, persisted, or logged.
- **FR-002**: The mic is disabled, with an explanation, when the microphone permission is denied or no on-device `fa-IR` model exists.
- **FR-003**: A transcript is parsed into `{amount_minor: int64, currency: "IRR", merchant_token: string}` or a typed failure (`missing_amount`, `missing_merchant`, `amount_out_of_range`).
- **FR-004**: The parser accepts Persian and ASCII digits, Persian number words up to `میلیارد`, the connector `و`, and the unit words `تومان/تومن/هزار/میلیون/میلیارد/ریال`, and ignores the filler words `تا، برای، بابت، بزن، بود، رو، را، خرج، پرداخت`.
- **FR-005**: A bare number below 1000 is thousands of Toman; a bare number of 1000 or more is Toman; explicit unit words override both.
- **FR-006**: All monetary arithmetic uses `int64` minor units in Rials with ISO 4217 `IRR`. No `float`, `double`, or `float64` appears in the parser, the matcher, their DTOs, or their tests (INV-7).
- **FR-007**: Candidates are non-deleted, non-internal-transfer rows whose `occurred_at` is within 90 days and whose amount is within `±max(spoken ÷ 10, 50_000)` minor units.
- **FR-008**: Candidates rank by label state (unlabelled first), then amount distance, then recency.
- **FR-009**: Top-two candidates sharing label state whose distances differ by ≤ 1% of the spoken amount produce an ambiguous result listing both.
- **FR-010**: An empty candidate set produces a "not found" result carrying the parsed amount and token.
- **FR-011**: The merchant token is resolved through `POST /v1/search/interpret`, whose response supplies the merchant display name, merchant key, and category. The request body carries the scrubbed token only.
- **FR-012**: `InterpretResponse.filter.merchants[]` gains an optional `category_id`, passed through from the AI service's existing `MerchantMatch.category_id`. The addition is additive and backward compatible (INV-10).
- **FR-013**: Offline or on interpret failure, the token is resolved against distinct merchant strings in the local ledger; failing that, only the merchant text is applied and the category is left unchanged.
- **FR-014**: No label is written without an explicit user confirmation, and replacing a user-set label requires a second confirmation naming the label being replaced.
- **FR-015**: A confirmed write sets `merchant`, `category_id`, `category_label_fa`, `level = manual`, `confidence_percent = 100`, and leaves amount, direction, account, and occurred time untouched.
- **FR-016**: A confirmed write is undoable from the snackbar, restoring the previous merchant, category, level, and confidence.
- **FR-017**: A confirmed write emits at most one `POST /v1/feedback` vote, only with contribution consent, with an `Idempotency-Key`, and its failure never affects the local write.
- **FR-018**: The device never calls the AI service directly (INV-4).

### Non-Functional

- **NFR-001**: Parse and match complete in under 50 ms for a 5,000-row ledger, measured as a pure-Dart benchmark.
- **NFR-002**: Merchant resolution times out after 2.5 s and falls back locally.
- **NFR-003**: Every fixture, test vector, and mockup uses synthetic data: no real SMS text, card numbers, IBANs, names, or balances.

### Key Entities

- **VoiceUtterance**: the recognised transcript, the confidence the recogniser reported (integer percent), and whether it is final.
- **ParsedVoiceLabel**: `amount_minor` (`int64`), `currency` (`IRR`), `merchant_token`, and the scale the speaker used.
- **MerchantResolution**: display name, merchant key, category id, the source (`interpret` | `local-ledger` | `unresolved`), and provenance (`model_id`, `prompt_version`) when it came from the service (INV-6).
- **VoiceLabelMatch**: one of `matched(row, distance, replaces_user_label)`, `ambiguous(rows)`, or `notFound(parsed)`.

## Out of Scope

- Creating a transaction by voice. Voice only labels rows that already exist.
- Editing an amount, a date, an account, or a split by voice.
- Voice anywhere outside the ledger screen, and any always-listening or wake-word behaviour.
- Server-side speech recognition, now and under this spec.
- iOS. The capture adapter is Android-only, as it is for SMS.
- Teaching a new merchant to the global dictionary directly; the only path remains the existing k-anonymous feedback promotion.

## Dependencies

- 007 classification cascade: `/v1/search/interpret`, `/v1/feedback`, and the AI `KnowledgeService.SemanticSearch` RPC — all already shipped.
- 008 ledger: the transaction list, `LedgerTransaction`, and `updateTransaction`.
- A new Flutter dependency, `speech_to_text`, and the Android `RECORD_AUDIO` permission.

## Risks

- **On-device `fa-IR` recognition is not universal.** Many Android devices download the Persian model lazily or not at all, so the mic may be unavailable on real hardware. Mitigated by the disabled state and by typing remaining the primary path, not a fallback bolted on.
- **Recogniser output is noisy.** «۱۲۰» can come back as «صد و بیست» or «120». Mitigated by the parser accepting all three forms and by the confirmation step never being skippable.
- **The tolerance window can be wrong for the user's spending shape.** `±10%` with a `۵٫۰۰۰ تومان` floor is a starting point chosen from the spoken convention, not from measured data; the ambiguity path exists precisely so a wrong window degrades into a question rather than a wrong write.
