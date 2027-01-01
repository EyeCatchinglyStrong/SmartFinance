---

description: "Task list for 007-classification-cascade"
---

# Tasks: Hybrid Classification Cascade, Review Queue & NL Search Backend

**Input**: `specs/007-classification-cascade/`. Sealed contracts: `proto/smartfinance/ai/v1/{classifier,knowledge,types}.proto (AI service PRs #3+)`, `proto/smartfinance/events/v1/events.proto`, `openapi.yaml` (classify, jobs, feedback, merchant-dictionary, search).

**Prerequisites**: 001–006 (tables, ai migrations/storage, kit, API client, ingestion port + pending queue writes, scrubber + merchant key vectors).

**Tests**: Required. Each block writes tests first.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S03 Review Queue | `docs/design-system/screens/s03_review_queue.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M01 Category Picker | `m01_category_picker_modal.{html,png}` | APPROVED (2026-10-31) |
| S03 empty state | c03 (feature 004) | PENDING in 004 |
| M01 consent toggle variant | `c07_feedback_consent.{html,png}` (T001) | APPROVED (2026-11-10) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — data & contracts

- [x] T001 [P] [design] Create `docs/design-system/screens/c07_feedback_consent.{html,png}`: M01 footer variant with a one-time consent row «کمک به بهبود دسته‌بندی برای همه، به‌صورت ناشناس» + short explanation + switch; Receipt tokens only; catalog row Pending
- [x] T002 [devops] After the AI service proto stack (PRs #3+) is on `main`: move `specs/007-classification-cascade/contracts/events.proto.draft` to `proto/smartfinance/events/v1/events.proto` (import `classifier.proto`/`types.proto`), run `make generate` for all protos (Go stubs via buf managed mode `go_package_prefix`, Python stubs where the AI service already keeps them: `services/ai/src/smartfinance/ai/v1/`), regenerate the Dart API client for the new REST paths, and commit; extend `check-generated` paths with `events/v1`
- [x] T003 [P] [ai] Write `catalog/taxonomy/synonyms.fa.yaml` (≥ 3 Persian/English synonyms per leaf, e.g. `food.cafe: [قهوه, کافی‌شاپ, cafe]`) and extend `scripts/catalog/gen_taxonomy.py` to emit `apps/mobile/assets/catalog/category_synonyms.fa.json` and `services/ai/.../catalog/synonyms_v1.json` (research R7)
- [x] T004 [P] [ai] Write `services/ai/src/smartfinance_ai/seed/merchants_v1.yaml`: ≥ 500 Iranian national merchants/chains/services (public business names only: e.g. دیجی‌کالا، اسنپ، تپسی، افق کوروش، هایپراستار، فیلیمو، ایرانسل) with `merchant_key` (mk1), aliases (Latin + Persian spellings), taxonomy category; reviewed by two teammates (FR-037)
- [ ] T005 [P] [ai] Write golden sets `services/ai/evals/data/golden_v1.jsonl` (≥ 300 items per research R4, synthetic, two-labeler agreement recorded in `evals/data/LABELING.md`) and `search_golden_v1.jsonl` (≥ 30 NL queries with expected filters, `today_jalali` fixed) (FR-040) — **2026-12-09:** `evals/datasets/golden_v1.jsonl` has 337 synthetic rows and `search_v1.jsonl` 72 queries (paths moved from `evals/data/`); labeling rules in `evals/datasets/LABELING.md`. Open: the second labeler's pass and the agreement figure. **2027-01-01:** `evals/datasets/search_golden_v1.jsonl` has 48 queries with their filters, all asked on 1405-08-15

---

## Phase 2: Foundational — AI primitives (TDD)

- [x] T006 [P] [ai] Write tests (shared `testdata/pii-redaction-vectors.json` + `scrubber-vectors.json` + a ≥ 50-string red-team list in `services/ai/tests/data/pii_redteam.txt` with hypothesis fuzzing), then implement `privacy/pii_gate.py` (blocks, never rewrites; metric `pii_gate_hits_total`) (FR-030, SC-005)
- [x] T007 [P] [ai] Write tests, then implement `embeddings/bge_m3.py` (load the pinned revision from the local cache, normalize, batch ≤ 64, readiness flag; tests use a tiny fake encoder via dependency injection) (research R1)
- [x] T008 [P] [ai] Write tests, then implement `gateway/{base.py,openai_compat.py,fake.py,budget.py}`: JSON-schema-constrained output, 2.5 s timeout, 1 retry on 5xx, token/cost accounting in integer micro-USD, Redis daily budget, deterministic fake from synonyms; `openai_compat` tested against `respx` mocks (FR-033)
- [x] T009 [P] [ai] Write tests, then implement `cascade/calibration.py` (isotonic breakpoints JSON loader + `apply(level, raw)` monotonic interpolation) and the offline fitter `evals/fit_calibration.py` producing `calibration/v1.json` (FR-034)
- [x] T010 [ai] Implement `seed/__main__.py` (`python -m smartfinance_ai.seed`): validate `merchants_v1.yaml` against the taxonomy, embed, upsert into `ai.merchant_embeddings`, create dictionary version 1, export the device L2 snapshot `apps/mobile/assets/catalog/merchant_dictionary.v1.json` (keys, names, categories, aliases, confidence 0.95); add `make ai-seed` (FR-037)

---

## Phase 3: User Story 1 - Most transactions categorize themselves (Priority: P1) 🎯 MVP

**Goal**: Device L0–L2, server cascade, proxy, async jobs (FR-001–FR-004, FR-020–FR-022, FR-024, FR-026, FR-030–FR-037, FR-040–FR-042).

**Independent Test**: quickstart steps 1–3; `make ai-eval`.

### AI service

- [x] T011 [US1] [ai] Write tests, then implement `cascade/{cache.py,dictionary.py,retrieval.py,llm_stage.py,singleflight.py,pipeline.py}` per FR-031/FR-032/FR-035 and research R2–R3 (cache TTL rules, exact-key dictionary, top-k weighted vote, RAG few-shot from neighbors, enum-validated output with `invalid_output` fallback to retrieval, `classification_log` row (scrubbed text only, 30-day retention), provenance on every prediction)
- [x] T012 [US1] [ai] Write `services/ai/prompts/classify.v1.toml` (system prompt in English with Persian examples, few-shot slot for 5 retrieved neighbors, JSON schema with taxonomy enum, temperature 0) and a prompt-render snapshot test
- [x] T013 [US1] [ai] Write tests (in-process grpc.aio + bufconn-style channel), then implement `servicers/classifier.py` and `servicers/knowledge.py` (paged dictionary delta with tombstones), registered next to 001's DiagnosticsService; first extend the AI service proto (non-breaking, `buf breaking` must pass): add `allow_llm` (bool) to `ClassifyRequest`, `merchant_key` (string) to `ClassifyItem`, and an `InterpretLedgerQuery` RPC with `InterpretLedgerQueryRequest/Response` (fields as in `specs/007-classification-cascade/contracts/README.md` §LedgerFilter) to `KnowledgeService`; readiness requires the model loaded and the DB reachable (FR-030)
- [x] T014 [US1] [ai] Implement the eval harness `evals/{runner.py,metrics.py}` (accuracy per level, coverage@t, precision@t, ECE 15-bin, LLM share, p95), run with the fake provider, fit calibration (T009) on the fit split, and commit `evals/baseline.json` + an HTML report template; add `make ai-eval` (FR-040, SC-001, SC-002)
- [ ] T015 [US1] [devops] Wire the 002 `ai-eval` CI job to run `make ai-eval` (fake LLM) and fail on > 2-point accuracy drop or ECE > 0.08; add a nightly job running the real provider when `LLM_API_KEY` exists, uploading the report artifact (FR-041)
- [x] T016 [P] [US1] [ai] Add `pytest-cov` gates for `cascade/`, `privacy/`, `search/`, `servicers/` ≥ 80% with HTML output in CI artifacts (FR-042, rubric #52)

### core (Go)

- [x] T017 [P] [US1] [back] Write tests against `testdata/scrubber-vectors.json`, then implement `internal/infrastructure/scrub/scrubber.go` (parity with the Dart scrubber; blocks or masks per vectors) (FR-020)
- [x] T018 [P] [US1] [back] Write tests, then implement `internal/infrastructure/grpc/{ai_client.go,breaker.go}`: Classifier/Knowledge/KnowledgeService.InterpretLedgerQuery clients with deadlines (3 s / 5 s), request-id + traceparent metadata (001 interceptor), gobreaker (5 failures, 30 s), metrics `ai_circuit_state`
- [x] T019 [US1] [back] Write use-case tests (fake AI port: success, timeout, breaker open → `level=none`; quota 300/day user, 150/day guest → 429; idempotent replay returns the identical body; taxonomy mismatch → 422), then implement `usecase/classify/classify.go` + `controllers/v1/classify_controller.go` for `POST /v1/classify` (FR-020, SC-003)
- [x] T020 [US1] [back] Write tests (testcontainers Postgres + RabbitMQ), then implement `infrastructure/outbox/relay.go` (500 ms poll, `LockPending(100)` with SKIP LOCKED, publisher confirms, mark published/failed, retry_count, 7-day pruning cron, 10 s graceful drain) and `infrastructure/rabbitmq/{topology.go,publisher.go,consumer.go}` (topology per research R5, retry queues, DLQ, CloudEvents envelope, traceparent in headers) inside `cmd/worker` (FR-022)
- [x] T021 [US1] [back] Write tests, then implement `usecase/classify/jobs.go` + controller for `POST /v1/classify/jobs` (Redis job record + outbox event in one UoW, device ownership) and `GET /v1/classify/jobs/{id}`, plus the consumer `rabbitmq/consumers/classify_results.go` (processed_events idempotency, Redis results 72 h) (FR-021)
- [x] T022 [US1] [back] Implement `usecase/classify/dictionary.go` + `GET /v1/catalog/merchant-dictionary` (paging via Knowledge, Redis cache per version, ETag) and consumer `dictionary_updated.go` invalidating the cache (FR-024)
- [x] T023 [US1] [back] Write `tests/integration/classify/async_job_test.go` end to end (core-api → outbox → RabbitMQ → stub ai consumer → completed → core-worker → poll), including a core-worker restart mid-job with no lost/duplicated results (SC-006)
- [x] T024 [P] [US1] [back] Add the metrics in FR-026 using the 001 metrics registry (exposed on `/metrics`, internal port)

### AI worker

- [x] T025 [US1] [ai] Write tests (testcontainers RabbitMQ + Postgres), then **change the existing AI worker (Roham's PR #21) to use a transactional outbox**: implement `workers/outbox_relay.py` and make `workers/handlers.py` write results to `ai.outbox_events` in the same transaction instead of publishing directly; keep consuming `classify.job.requested`, run the batched cascade (dedupe keys), write the ai outbox `classify.job.completed`, ack after commit, retry/DLQ per research R5, idempotent via `ai.processed_events`, graceful shutdown (FR-036)

### Device (Dart)

- [ ] T026 [P] [US1] [front] Write tests, then implement `lib/classification/cascade_classifier.dart` implementing 006's `TransactionClassifier`: L0 → L1 → L2 → `enqueueCloud` (FR-001)
- [ ] T027 [P] [US1] [front] Write tests, then implement `lib/classification/prediction_applier.dart` (FR-003 rules incl. `alternatives_json`, threshold from remote config default 0.80, applies to all pending txns sharing a key) 
- [ ] T028 [US1] [front] Write tests (fake API: 200, `level=none`, 429, offline), then implement `lib/classification/classification_sync.dart`: batches ≤ 50 distinct keys via `/v1/classify`, > 50 or backfill → `/v1/classify/jobs` + polling per research R6, backoff 1 min → 6 h, Idempotency-Key, WorkManager periodic job (30 min, network required) + foreground trigger (FR-002)
- [ ] T029 [P] [US1] [front] Write tests, then implement `lib/classification/dictionary_sync.dart` (seed from `merchant_dictionary.v1.json` asset on first run; daily delta fetch with ETag; tombstones) (FR-004)
- [x] T030 [US1] [front] Replace 006's `TemplateHintClassifier` binding with `CascadeClassifier` in the ingestion provider graph and add an integration test running 006 fixtures through to `auto`/`needs_review` outcomes offline (US1 AS1–AS4)

**Checkpoint**: Transactions classify on-device and via the cloud; async jobs work end to end.

---

## Phase 4: User Story 3 - Category picker M01 (Priority: P1)

- [x] T031 [P] [US3] [front] Write tests, then implement `lib/features/category_picker/category_search.dart` (normalization ی/ي ک/ك ZWNJ, label + description + synonyms match, ranking) (FR-011)
- [ ] T032 [US3] [front] Write widget + golden tests against `m01_category_picker_modal.png`, then implement `category_picker_sheet.dart` on `ReceiptSheet`: root groups `[ … ]`, leaf rows with description, selected check, user categories under parents, search, confirm/cancel, returns `CategoryPickerResult` via route `categoryPicker` (US3 AS1–AS4)

---

## Phase 5: User Story 2 - Review queue S03 (Priority: P1)

- [ ] T033 [P] [US2] [front] Write tests, then implement `lib/classification/corrections.dart`: confirm, change (manual + L0 rule `learned` + relabel non-confirmed same-key rows in one DB transaction, no rule for P2P), ignore (`is_excluded`), confirm-all, undo of the last action (one level, restores all affected rows) (FR-005)
- [ ] T034 [US2] [front] Write tests, then implement `lib/features/review/review_controller.dart` (watch `needs_review` newest first, card view-models incl. reason line from `class_level` + `model_id`, P2P multi-choice from `alternatives_json` or the fixed S03 chip set) and `reviewBannerProvider` (count + sum) for 011 (FR-012)
- [ ] T035 [US2] [front] Write widget + golden tests against `s03_review_queue.png`, then implement `review_queue_page.dart` with `ReviewCard`s, swipe right/left (Dismissible with thresholds and haptics), confirm/change/split (`/ledger/:id?mode=split`)/ignore, «تأیید همه موارد», snackbar undo 5 s, and the c03 empty state (after 004 approval) (FR-010, US2 AS1–AS8)
- [ ] T036 [US2] [front] Patrol E2E `integration_test/review_queue_test.dart`: 5 seeded reviews → triage all four ways → empty state; screenshots on failure; record time for SC-004 with 3 teammates in quickstart "Measured"

---

## Phase 6: User Story 4 - Anonymous learning loop (Priority: P2)

- [ ] T037 [P] [US4] [back] Write tests, then implement `usecase/classify/feedback.go` + `POST /v1/feedback` (validation, idempotency, 50/device/day, `contributor_hmac` from `FEEDBACK_HMAC_KEY_FILE`, outbox `feedback.submitted`) and add `FEEDBACK_HMAC_KEY_FILE` to `make dev-secrets` (FR-023)
- [x] T038 [US4] [ai] Write tests, then implement `worker/{feedback_consumer.py,promotion.py,user_deleted_consumer.py}`: upsert vote (one per contributor+merchant), promotion at ≥ 5 distinct and ≥ 80% (conflict → structured log for admin), upsert merchant `source=promoted` with embedding, bump `dictionary_versions`, outbox `dictionary.updated`; `user.deleted` removes that contributor's votes (FR-036, US4 AS3–AS5)
- [x] T039 [P] [US4] [back] Emit `user.deleted` from the existing account deletion path when it exists (placeholder use case `usecase/account/delete.go` writing only the outbox event + audit in Sprint 1, invoked by the admin CLI `api user delete --phone`) so the AI path is testable (US4 AS5)
- [x] T040 [US4] [front] Implement consent-gated feedback sending in `corrections.dart` (`app_settings.cloud_feedback_consent`, default off; debug-menu toggle until T001 is approved) with tests that no request is sent when off (US4 AS1–AS2)
- [ ] T041 [US4] [back] Integration test `tests/integration/classify/learning_loop_test.go`: 5 contributors vote → dictionary v2 → core cache invalidated → `GET /v1/catalog/merchant-dictionary?since=1` returns the merchant (US4 AS3–AS4)

---

## Phase 7: User Story 5 - NL ledger search backend (Priority: P2)

- [x] T042 [P] [US5] [ai] Write tests, then implement `search/{jalali_ranges.py,money_phrases.py}` (deterministic relative Jalali ranges: امروز، دیروز، این هفته، ماه پیش، سه ماه اخیر، امسال، پارسال, explicit month names; money phrases in Persian/Latin digits with هزار/میلیون and تومان/ریال → Rials) (FR-038)
- [x] T043 [US5] [ai] Write `prompts/search.v1.toml` and tests, then implement `search/interpreter.py` and the `KnowledgeService.InterpretLedgerQuery` handler per research R8 (taxonomy text embeddings at startup, retrieval of categories/merchants, LLM constrained to retrieved IDs, retrieval-only fallback, PII gate on the query, `retrieved_ids` returned) (FR-038, US5 AS1–AS5)
- [ ] T044 [US5] [back] Write tests, then implement `usecase/classify/search.go` + `POST /v1/search/interpret` (scrub, 20/device/hour, 5 s deadline, 503 `search-unavailable` problem) (FR-025)
- [x] T045 [US5] [ai] Add `make ai-eval-search`: run `search_golden_v1.jsonl`, report category/date/amount accuracy; write `docs/ai/semantic-search.md` comparing keyword-only vs semantic retrieval on the same queries (rubric #60) and describing the RAG architecture with a sequence diagram (rubric #59) (SC-007)

---

## Phase 8: Devops & polish

- [ ] T046 [devops] Add `ai-worker` (same `ai` image, `python -m smartfinance_ai.worker`) to `deploy/compose/compose.yaml`, a named volume for the HF model cache, `LLM_*` and budget env keys in `.env.example` (`LLM_PROVIDER=fake` default), and RabbitMQ health dependency for core-worker/ai-worker
- [ ] T047 [devops] Bake the pinned multilingual-e5-small revision into `deploy/docker/ai.Dockerfile` (download in the builder stage with `HF_HUB_OFFLINE=0`, runtime `HF_HUB_OFFLINE=1`), and report the image size in the publish summary
- [ ] T048 [P] [back] Update `docs/architecture/architecture.md` §10.2 (link to sealed protos, prefixed enum names) and §10.3 (queues/retry/DLQ table from contracts), and ADR-0005/0010 consequences with t_auto config and the fake provider
- [x] T049 [P] [ai] Write `docs/ai/cascade.md`: levels, thresholds, calibration method, eval metrics with the latest numbers, privacy gates, cost controls (rubric #61 explanation of the problem solved)
- [x] T050 [P] [back] Update `specs/RUBRIC-COVERAGE.md` rows #47, #52, #59, #60, #61 with evidence links
- [ ] T051 [front] Run quickstart steps 1–6 and record measurements (SC-001…SC-007) in `specs/007-classification-cascade/quickstart.md`

---

## Phase 9: Sprint 1 Review Remediation (`docs/reviews/sprint1-comprehensive-review.md`)

- [x] T052 [P] [US1] [back] Fix `services/core/internal/usecase/classify/` safety bugs: namespace `IdempotencyStore` keys per endpoint (`"classify|"`, `"feedback|"`, `"jobs|"`), use `context.WithoutCancel(ctx)` with a 2 s timeout for `quota.Release` and `store.Delete` compensations so client disconnects do not leak quota, and reject empty `eventID` in `Jobs.HandleCompleted`, with table-driven unit tests (Review H-7)
- [x] T053 [P] [US1] [back] Harden `services/core/internal/infrastructure/rabbitmq/consumer.go` and broker integration tests: add `recover()` panic handling in `Consumer.handle` (log + retry/DLQ instead of crashing `core-worker`), register `NotifyReturn` on `pubCh` in `Consumer.session`, and make `tests/integration/rabbitmq_broker_test.go` honor `RABBITMQ_URL` or read `RABBITMQ_IMAGE` from `deploy/compose/versions.env` (Review H-9, M-5)

---

## Dependencies & Execution Order

```text
Setup (T001–T005, data) → AI primitives (T006–T010)
  ├─ AI cascade (T011–T016) → AI worker (T025) ─┐
  ├─ core (T017–T024) ────────────────────────────┼→ US4 (T037–T041) → US5 (T042–T045) → Polish
  └─ device (T026–T030) → M01 (T031–T032) → S03 (T033–T036) ┘
```

- T019 needs T018 (and the AI servicer for integration, or a stub). T023 needs T020, T021, T025 (or a stub consumer).
- T030 needs 006 T026/T027. T035 needs 004 kit + c03 approval for the empty state.
- 008 depends on M01 (T032) and `corrections.dart` (T033); 011 depends on `reviewBannerProvider` (T034).

### Parallel Opportunities

- Three tracks after Phase 2: AI, core, device.
- Data tasks T003–T005 in parallel on day one.

## Parallel Example: Phase 2

```bash
Task: "T006 PII gate"   Task: "T007 embeddings"   Task: "T008 LLM gateway"   Task: "T009 calibration"
```

## Implementation Strategy

1. Data + AI primitives + device L0–L2 first: most value arrives offline.
2. Server cascade + sync classify → async jobs → S03/M01.
3. Learning loop, NL search, docs.

## Notes

- Issue export labels: per tag + `feature:007-classification-cascade`; milestone `007 classification-cascade`.
- Golden sets and seed lists contain public merchant names and synthetic noise only.

> **007 T004 / T010 as built.** The curated seed lives in the existing `knowledge/data/merchant_seed_v1.json` (the file `load_seed()` already reads), not a new `seed/merchants_v1.yaml`, and the loader is the `seed` subcommand of the service CLI (`python -m smartfinance_ai seed`), matching how `migrate`, `eval` and `report` are exposed, rather than a `smartfinance_ai.seed` package. The phone ships the same file: `make generate` copies it to `apps/mobile/assets/catalog/merchant_seed_v1.json`, and `make check-generated` fails when the two differ. It holds names, not keys, because the phone builds its own.
>
> The list has 709 businesses and 190 kinds of business (`generic`), in 1,464 spellings. Until 2027-01 it had 189 businesses, and the 500 of FR-037 were only reached by counting spellings. **Still open: the review by two teammates.** The labels are one person's, checked against the LLM, which did not see them and agreed on 88%. Most of the rest are conventions of the list: appliances are `shopping.home`, pastry shops `food.cafe`, hosting `bills.subscriptions`, and shops that exist only online `shopping.online`.

> **007 T013 / T043 as built.** The servicers are in `server/services.py`. `GetDictionaryDelta` returns the whole delta with `deleted` entries as tombstones, and core-api pages it for devices. `InterpretLedgerQuery` reads dates, amounts and catalog words with rules, retrieves 15 categories instead of 5 (the right one is among them for 98.5% of the queries, against 93% for 6), and searches as text for names that the catalog does not know. Without the LLM the closeness threshold is the CSLS one of `SemanticSearch`, not a cosine of 0.45, which this model gives to unrelated texts too.

## Phase 10: Convergence

- [ ] T054 [front] Test the 50/51 distinct-key boundary and a small backfill in ClassificationSync. Select the jobs endpoint before limiting the queue to 50, poll to completion and reuse the batch idempotency key on retry per T028 and FR-002 (partial)
