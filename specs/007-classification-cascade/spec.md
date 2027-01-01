# Feature Specification: Hybrid Classification Cascade, Review Queue & NL Search Backend

**Feature Branch**: `007-classification-cascade` (implementation: `sprint1/feat/ai-cascade` [ai], `sprint1/feat/core-classify` [back], `sprint1/feat/app-review-queue` [front])

**Created**: 2026-11-06

**Status**: Draft

**Input**: "Implement S03 (and M01) with all their front, back, AI, and devops dependencies." Decisions (2026-11-06): LLM via a provider-agnostic OpenAI-compatible gateway plus a deterministic fake; embeddings multilingual-e5-small + pgvector; **natural-language ledger search** (AI/backend here, S04 UI in 008) for rubric #59/#60; async jobs through outbox → RabbitMQ for rubric #47.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S03 `docs/design-system/screens/s03_review_queue.{html,png}`; M01 `m01_category_picker_modal.{html,png}`.
- **Receipt design-system elements used**: `ReviewCard`, `ConfidenceMeter`, `ReceiptStamp` (blue «پیشنهاد هوشمند»), `ReceiptChip` (choice), `ReceiptButton`, `ReceiptSheet`, `SearchField`, `CategoryBadge`, `EmptySlip` (c03 "all caught up"), `ReceiptSnackbar` (undo).
- **Design-system additions required**: None new. The empty review queue uses the c03 empty-state variant from feature 004 (approval pending there).
- **Human designer approval**: S03 Approved (2026-10-31), M01 Approved (2026-10-31); c03 pending in 004.
- **Approver and date**: Mohammad Yavari, 2026-10-31.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Transactions arrive from 006 with amount and merchant but often without a reliable category. The cascade (ADR-0005) resolves most of them on the phone:
- **L0** personal rules;
- **L1** template hints (006);
- **L2** a local dictionary of national merchants.

It escalates only the rest, as scrubbed merchant text with an amount bucket (never the amount), to `core-api`, which proxies over gRPC to the AI service:
- **cache**: cross-user;
- **dictionary**: global;
- **retrieval**: kNN over labeled merchants with multilingual-e5-small + pgvector;
- **LLM**: few-shot with retrieved neighbors as context (RAG), structured enum output, calibrated confidence.

Results below 0.80 confidence go to the S03 review queue. The user confirms, changes (M01), splits (S05 in 008), or ignores each one. Every correction becomes a personal L0 rule and, with consent, an anonymous vote that can promote global knowledge after k-anonymity (k = 5, 80% agreement).

The same AI service powers natural-language ledger search: a short scrubbed query becomes a structured filter that the phone applies to its own data.

## Clarifications

### Session 2026-11-06

- Q: What is the auto-accept threshold? → A: Calibrated confidence ≥ 0.80 → `status = auto`. Below that → `needs_review` (S03 copy «کمتر از ۸۰٪»). The threshold is config (`CLASSIFY_T_AUTO`), not hard-coded.
- Q: When does the LLM run? → A: Only when retrieval's calibrated confidence is < 0.80 and the daily LLM budget allows (`allow_llm`). Target LLM share < 10% of server-escalated items (architecture G4).
- Q: Which LLM and embedding models? → A: Embeddings: multilingual-e5-small (384-d, ONNX) served in the AI service on CPU. LLM: any OpenAI-compatible endpoint configured by env (`LLM_BASE_URL`, `LLM_MODEL`, `LLM_API_KEY`), plus a deterministic fake for CI/evals. The model and prompt version are recorded on every prediction (INV-6).
- Q: How is calibration done? → A: Isotonic regression per level, fitted offline on the labeled eval set and shipped as a versioned JSON artifact. Reported with ECE.
- Q: Is consent for sending feedback votes on by default? → A: Off. A consent toggle appears once in M01 after the first correction («کمک به بهبود دسته‌بندی برای همه، به‌صورت ناشناس»). That copy needs designer approval as a tiny M01 variant (design task). Until approved, the toggle exists only in the debug menu.
- Q: What seed data teaches the system Iranian merchants? → A: A curated public list of ~500 national merchants and chains (names are public business names, not personal data) with their taxonomy categories, embedded at AI startup or migration, plus the same list as the L2 device snapshot.
- Q: Who may call the NL search endpoint? → A: Guest or signed-in devices, rate-limited (20/device/hour). The query is scrubbed on device and again in core and AI. Queries are not stored beyond the 30-day hashed call log.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Most transactions categorize themselves (Priority: P1)

A new purchase at a known merchant (e.g. a national supermarket chain) is categorized immediately on the phone, with no network. An unknown merchant is sent (scrubbed) to the cloud and comes back categorized within seconds, showing the AI confidence on S04/S05.

**Why this priority**: The "zero manual entry" promise. It also feeds S02 category bars, S03 review, and rubric #61.

**Independent Test**: Feed fixture transactions through the 006 pipeline: known merchants resolve at L0/L1/L2 offline; unknown ones resolve via the cloud with level/model/prompt recorded. Run the eval suite.

**Acceptance Scenarios**:

1. **Given** a merchant with a personal rule, **Then** L0 wins with confidence 1.0 and level `user_rule`, offline.
2. **Given** a template hint (e.g. ATM → `cash.atm`), **Then** L1 `deterministic` applies offline.
3. **Given** a merchant in the device dictionary snapshot, **Then** L2 `dictionary` applies offline with the snapshot confidence.
4. **Given** none of the above, **Then** the item is queued in `pending_classifications` (scrubbed text, amount bucket) and sent when online. The transaction shows immediately as `needs_review` with no category, and classification never blocks ingestion.
5. **Given** the cloud returns a prediction ≥ 0.80, **Then** the transaction becomes `auto` with category, level, model ID, prompt version, and confidence stored. Below 0.80 it stays `needs_review` with the suggestion and up to 3 alternatives.
6. **Given** the AI service is down or slow (> 3 s), **Then** core returns `level = none` predictions (no error to the device), and the device retries later with backoff.
7. **Given** a backfill of 300 transactions (006), **Then** the device dedupes merchants and submits one async job. Results are applied when polled, and the job runs through outbox → RabbitMQ → ai-worker → RabbitMQ → core-worker (rubric #47).

---

### User Story 2 - Review queue triage (Priority: P1)

The user opens S03 from the S02 banner and sees the uncertain transactions as receipt cards, each with the AI suggestion and confidence. They confirm with a tap or swipe right, change the category via M01, split (opens S05 in 008), or ignore. Clearing the queue shows the "all caught up" slip.

**Why this priority**: S03 is an approved Sprint 1 screen and the human-in-the-loop half of the cascade.

**Independent Test**: Seed 5 `needs_review` transactions (single suggestion, P2P multi-choice, fee) and triage them all four ways. Check the DB effects and the empty state.

**Acceptance Scenarios**:

1. **Given** `needs_review` transactions, **Then** S03 lists them newest first with merchant, bank • time • card, amount, suggestion, confidence, and the reason line (level + model, e.g. «پیشنهاد شده بر اساس نام فروشگاه در مدل زبانی»).
2. **Given** a card, **When** the user taps «تأیید دسته‌بندی پیشنهادی» or swipes right, **Then** status becomes `confirmed`, `class_level` stays the suggested level, and a snackbar offers undo for 5 s.
3. **Given** «تغییر دسته‌بندی», **Then** M01 opens with the suggestion preselected. Choosing another category confirms with level `manual`, creates or updates an L0 rule for the merchant key, and relabels other `needs_review`/`auto` transactions with the same key (not `confirmed` ones).
4. **Given** a P2P transfer card (S03 multi-choice: قرض و بدهی، خرید کالا، هدیه و خانواده، سایر), **When** a chip is tapped, **Then** it is confirmed with that category. No L0 rule is created for person-to-person transfers (one-off).
5. **Given** «نادیده گرفتن» or swipe left, **Then** `is_excluded = 1`, the card leaves the queue, and undo is offered.
6. **Given** «تفکیک اقلام (Split)», **Then** S05 (008) opens in split mode for that transaction.
7. **Given** «تأیید همه موارد», **Then** all cards with a suggestion are confirmed in one transaction, with undo.
8. **Given** an empty queue, **Then** the approved empty state (c03 review variant) shows.

---

### User Story 3 - Pick a category anywhere (M01) (Priority: P1)

From S03, S05, S06 (and later S10), the user opens the category picker, searches or browses the groups shown on M01, sees their custom categories under their parents, and confirms.

**Why this priority**: The shared picker is used by 007 and 008 screens.

**Independent Test**: Open M01 via `context.push('/pick/category')`, search «قهوه», «اسنپ», «قبض», pick, and confirm the returned ID.

**Acceptance Scenarios**:

1. **Given** M01, **Then** it shows taxonomy roots as groups (`[ مخارج مصرفی و روزمره ]` …) with leaves, description lines, and icons, as approved.
2. **Given** a search term, **Then** results filter by Persian/English label, description, and synonyms (bundled synonym list, e.g. «قهوه» → کافه و رستوران) with normalization (ی/ي, ک/ك, ZWNJ).
3. **Given** user categories, **Then** they appear under their global parent and can be selected (returns `user_category_id` + parent `category_id`).
4. **Given** «تأیید و ثبت دسته‌بندی برای این تراکنش», **Then** the picker returns the selection to the caller. Cancel returns null.

---

### User Story 4 - Corrections improve everyone, anonymously (Priority: P2)

With consent, a correction sends an anonymous vote (scrubbed merchant text, from/to category, model reference, contributor HMAC). When at least 5 different contributors agree (≥ 80%), the merchant joins the global dictionary, its version bumps, and devices pick up the new snapshot.

**Why this priority**: The learning loop that reduces LLM calls over time (architecture §7.4). The core value works without it.

**Independent Test**: Submit votes from 5 synthetic contributors for one merchant, check promotion, the dictionary version bump, the `dictionary.updated` event, and the device delta fetch.

**Acceptance Scenarios**:

1. **Given** consent is off, **Then** no feedback request is ever sent.
2. **Given** consent is on and the user corrects a category, **Then** one `POST /v1/feedback` is sent (idempotent) with scrubbed text and no amount or date.
3. **Given** votes from ≥ 5 distinct contributors with ≥ 80% agreement, **Then** ai-worker upserts the merchant (`source = promoted`), bumps `dictionary_versions`, and emits `dictionary.updated`. Fewer or conflicting votes produce no promotion; conflicts are logged for later admin review.
4. **Given** a new dictionary version, **Then** core invalidates its cache, and devices fetch the delta on their next check (≤ 24 h) into `merchant_dictionary`.
5. **Given** `user.deleted`, **Then** that contributor's votes are removed. Already-promoted entries stay (k-anonymous aggregate).

---

### User Story 5 - Natural-language ledger search backend (Priority: P2)

A device sends a short query such as «قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان». The AI retrieves relevant categories and merchants (semantic search over embeddings), the LLM builds a structured filter using that retrieved context (RAG), and the API returns the filter with a Persian explanation. The phone applies it to its local ledger (S04 UI in 008).

**Why this priority**: Rubric #59 (RAG, 10 pts) and #60 (semantic search, 8 pts), with privacy preserved.

**Independent Test**: Call `POST /v1/search/interpret` with a 30-query golden set and compare the filters to the expected ones. Check that the keyword-only baseline vs semantic results are documented.

**Acceptance Scenarios**:

1. **Given** a query mentioning a concept («قهوه», «تاکسی اینترنتی», «قبض برق»), **Then** the filter contains the right category IDs and/or merchant keys from retrieval, even when the words differ from labels (semantic match).
2. **Given** relative time («ماه پیش», «این هفته», «امسال») and `today_jalali`, **Then** `jalali_from`/`jalali_to` are correct.
3. **Given** amounts in Toman or Rial words («۲۰۰ هزار تومان»), **Then** `amount_min_minor` is in Rials (2,000,000).
4. **Given** the LLM is unavailable or disallowed, **Then** a retrieval-only fallback returns categories/merchants plus text terms, with lower confidence.
5. **Given** a query containing a card number or phone, **Then** it is scrubbed before leaving the device and blocked again by the AI PII gate.
6. **Given** the golden set, **Then** filter accuracy ≥ 85% on categories and ≥ 90% on date ranges.

### Edge Cases

- A merchant key seen first in a backfill and then live: the in-flight job result wins if newer; the device never downgrades `confirmed`.
- A taxonomy version mismatch between device and server: the server rejects predictions for unknown versions (422); the device refreshes the taxonomy first.
- The LLM returns an ID not in the enum or malformed JSON: rejected (`outcome = invalid_output`), retrieval result used, logged.
- The PII gate on the AI side finds a pattern the device missed: the item gets `level = none` and `pii_gate_blocked = true`; metric `pii_gate_hits_total` increments; nothing is stored.
- An identical merchant from many users at once: singleflight in AI and cache prevent duplicate LLM calls.
- The LLM budget is exhausted: `allow_llm = false` for the rest of the day; retrieval-only results.
- Undo after relabeling history: undo restores all rows changed by that action (action log in memory, one level deep).
- Offline for days: the pending queue grows. Items older than 30 days are sent in an async job when back online.

## Requirements *(mandatory)*

### Functional Requirements

**Device cascade (Dart)**

- **FR-001**: The device classifier MUST implement 006's `TransactionClassifier` port in order L0 (`RuleRepository.findActive`) → L1 (template hint) → L2 (`merchant_dictionary`) → enqueue cloud, recording level and confidence (L0 1.0, L1 1.0, L2 snapshot value).
- **FR-002**: The pending-queue worker MUST send `pending_classifications` in batches ≤ 50 via `POST /v1/classify` when online (foreground and a periodic WorkManager job every 30 min), or via `POST /v1/classify/jobs` for > 50 items or backfill, with exponential backoff (1 min → 6 h) and an `Idempotency-Key` per batch.
- **FR-003**: Applying a prediction MUST never overwrite a `confirmed` or `manual` transaction, MUST store `category_id`, `class_level`, `confidence`, `model_id`, `prompt_version`, MUST set `status` by threshold, and MUST store up to 3 alternatives in `transactions.alternatives_json` for S03.
- **FR-004**: The device MUST fetch dictionary deltas (`GET /v1/catalog/merchant-dictionary?since=`) at most daily and apply them to `merchant_dictionary`.
- **FR-005**: Corrections MUST create/update an L0 rule (`origin = learned`) except for P2P types, and MUST relabel non-confirmed transactions with the same merchant key in one DB transaction.

**S03 & M01 (Flutter)**

- **FR-010**: S03 MUST match the approved mockup and support confirm, change, split (route to 008), ignore, confirm-all, swipe right/left, undo (5 s), and the empty state.
- **FR-011**: M01 MUST match the approved mockup, support search with normalization and synonyms (`assets/catalog/category_synonyms.fa.json`), show user categories, and return a selection via the 004 route `categoryPicker`.
- **FR-012**: The S02 review banner data (count and sum of `needs_review`) MUST be exposed as a provider for 011.

**core-api / core-worker (Go)**

- **FR-020**: `POST /v1/classify` MUST validate the request, scrub again (core scrubber, same vectors), check per-device quota (300 items/day; guest 150), call `ClassifierService.Classify` with a deadline (`CLASSIFY_TIMEOUT`, default 8 s; 3 s until TD-008 showed that hosted LLMs need longer) and a circuit breaker (sony/gobreaker; open after 5 consecutive failures, 30 s half-open), and on failure return `level = none` for all items (200). Responses are idempotent per `Idempotency-Key` (Redis 24 h).
- **FR-021**: `POST /v1/classify/jobs` MUST write a `classify_jobs` record (Redis, 72 h) and an outbox event `classify.job.requested` in one transaction. **Note**: the job record lives in Redis plus an outbox row; no new Postgres table is needed beyond outbox (data model unchanged). `GET /v1/classify/jobs/{id}` returns status and results only to the creating device.
- **FR-022**: core-worker MUST run the outbox relay (backend-architecture §5: 500 ms poll, `SKIP LOCKED`, 100/batch, retries, 7-day pruning, graceful drain), declare the RabbitMQ topology (exchange `sf.events`, queues per consumer, retry queues 10 s/1 m/10 m, DLQ after 5), and consume `classify.job.completed` (idempotent via `processed_events`) to store results in Redis.
- **FR-023**: `POST /v1/feedback` MUST require consent (the client only sends with consent; the server rate-limits 50/device/day), compute `contributor_hmac = HMAC(FEEDBACK_KEY, user_id or device_id)`, and emit `feedback.submitted` via the outbox.
- **FR-024**: `GET /v1/catalog/merchant-dictionary` MUST page through `Knowledge.GetDictionaryDelta` with a Redis cache per version, invalidated on `dictionary.updated`.
- **FR-025**: `POST /v1/search/interpret` MUST scrub, rate-limit (20/device/hour), and call `KnowledgeService.InterpretLedgerQuery` (5 s deadline). Unavailable → 503 problem `search-unavailable`, and the device falls back to plain text search.
- **FR-026**: core MUST export metrics for later dashboards: `classify_predictions_total{level}`, `classify_latency_seconds`, `ai_circuit_state`, `outbox_lag_seconds`, `dlq_depth`.

**AI service (Python)**

- **FR-030**: The AI service MUST serve `ClassifierService` and `KnowledgeService` (incl. `InterpretLedgerQuery`) over gRPC (grpc.aio), user-agnostic, behind an independent PII gate that blocks items whose text matches the shared redaction/scrubber vectors (INV-2 second gate) and counts `pii_gate_hits_total`.
- **FR-031**: The server cascade MUST run cache → dictionary (exact `merchant_key`) → retrieval (multilingual-e5-small embedding of `merchant_text`, HNSW top-k = 10, weighted vote, calibrated) → LLM (only if retrieval < t_auto and `allow_llm`), and MUST cache results in Redis by (`merchant_key`, `taxonomy_version`) (TTL from config).
- **FR-032**: The LLM stage MUST use a versioned prompt file (`services/ai/prompts/classify.v1.toml`) with few-shot examples retrieved from the top-k neighbors (RAG), structured JSON output constrained to the taxonomy enum, temperature 0, and record every classification in `classification_log` (scrubbed input, level, decision, model, prompt version; 30-day retention, allowed by architecture §9.1) with LLM token usage counted against the daily token budget.
- **FR-033**: A provider-agnostic gateway (ADR-0010) MUST support any OpenAI-compatible chat-completions endpoint plus a deterministic `fake` provider (keyword rules) used in CI and evals, with a daily budget (`LLM_DAILY_BUDGET_MICRO_USD`) enforced in Redis.
- **FR-034**: Calibration MUST map raw scores per level to calibrated probabilities using an isotonic model loaded from `services/ai/calibration/v{n}.json`. Every prediction carries `{level, model_id, prompt_version, calibrated_confidence}` (INV-6).
- **FR-035**: Singleflight MUST coalesce concurrent identical `merchant_key` lookups across requests.
- **FR-036**: ai-worker MUST consume `classify.job.requested` (batched cascade) → write `classify.job.completed` to `ai.outbox_events` in the same transaction as any DB writes and publish it through an outbox relay (**the current worker publishes directly; this must change**, architecture §10.3); consume `feedback.submitted` → upsert votes and promote at k ≥ 5 distinct contributors and ≥ 80% agreement → bump the dictionary version → emit `dictionary.updated`; consume `user.deleted` → delete votes. All consumers are idempotent (`ai.processed_events`).
- **FR-037**: The seed dictionary MUST contain ≥ 500 Iranian national merchants/chains with categories, aliases, and embeddings, loaded by a CLI (`python -m smartfinance_ai.seed`). The same list (keys, names, categories) is exported as the device L2 snapshot asset.
- **FR-038**: `KnowledgeService.InterpretLedgerQuery` MUST embed the query, retrieve the top taxonomy categories (embedded labels + descriptions + synonyms) and merchants, and prompt the LLM (`prompts/search.v1.toml`) with that context to produce a `LedgerFilter` JSON (validated against the schema, IDs must come from the retrieved set or taxonomy). Without the LLM, it returns retrieval-only results. Jalali relative dates resolve deterministically in code, not by the LLM.

**Evaluation & quality gates**

- **FR-040**: An eval harness (`services/ai/evals/`) MUST measure, on a labeled golden set of ≥ 300 synthetic transactions (public merchant names + synthetic noise variants): top-1 accuracy per level and overall, ECE, coverage at t_auto, LLM share, and p95 latency. NL search has its own golden set of ≥ 30 queries.
- **FR-041**: The 002 `ai-eval` CI job MUST run the eval with the fake LLM and fail if accuracy drops > 2 points vs the committed baseline (`evals/baseline.json`) or ECE > 0.08. A nightly job runs it against the real LLM when credentials exist and posts the report as an artifact.
- **FR-042**: Coverage for AI business modules (cascade, gate, calibration, interpreter) MUST be ≥ 80% with an HTML report (rubric #52).

### Key Entities

Uses 003: device `transactions` (provenance columns), `rules`, `merchant_dictionary`, `pending_classifications`; ai `merchants`, `dictionary_versions`, Redis classification cache, `classification_log`, `votes`, `outbox_events`, `processed_events`; core `outbox_events`, `processed_events`. New artifacts: prompts (YAML), calibration JSON, eval golden sets, seed merchant list, category synonym list. Redis: classify jobs, idempotency, quotas, LLM budget.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: ≥ 85% of golden-set transactions are categorized correctly overall, and ≥ 70% are resolved on the device (L0–L2) without any network call.
- **SC-002**: LLM share ≤ 10% of server-escalated items on the golden set; ECE ≤ 0.08 after calibration.
- **SC-003**: `POST /v1/classify` p95 ≤ 300 ms for cache/dictionary/retrieval hits and ≤ 3 s including the LLM; the AI being down never produces a 5xx to the device.
- **SC-004**: A user clears a 10-item review queue in under 60 seconds (usability test with 3 teammates).
- **SC-005**: 0 PII items stored in `ai` tables or logs across the PII red-team set (≥ 50 adversarial strings).
- **SC-006**: An async job of 300 items completes end to end (device → outbox → RabbitMQ → ai-worker → core-worker → device poll) in under 2 minutes, and messages survive a consumer restart (rubric #47).
- **SC-007**: NL search: ≥ 85% category accuracy and ≥ 90% date-range accuracy on the 30-query golden set; the keyword-vs-semantic comparison is documented (rubric #60).

## Assumptions

- 006 provides the classifier port, pending-queue writes, scrubber, and merchant key; 003 provides tables; 005 provides tokens and API client; 004 provides widgets and routes.
- An LLM endpoint reachable from the server is provided by the team (any OpenAI-compatible provider or a self-hosted model). Without it, everything works with retrieval-only plus the fake LLM in CI.
- multilingual-e5-small weights are downloaded at a pinned revision during the AI image build (image size is reported, not gated).
- RabbitMQ and Redis come from the 002 Compose stack.
- The consent toggle copy for M01 needs designer approval before it ships in non-debug builds.
