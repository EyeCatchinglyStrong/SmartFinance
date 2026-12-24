---

description: "Task list for 006-sms-ingestion"
---

# Tasks: On-Device SMS & Notification Ingestion

**Input**: `specs/006-sms-ingestion/`. Sealed contracts: `openapi.yaml` (catalog paths), `catalog/templates/bundle.schema.json`.

**Prerequisites**: 001, 002 (CI), 003 (repositories, `raw_messages`, core `template_bundles`), 004 (Jalali formatter), 005 (capture mode, API client, manifest permissions, capture channel base).

**Tests**: Required. Fixtures first, then engines.

## Design Gate

Not applicable — no new UI. Results appear on approved screens owned by 007–011. The debug ingestion log lives in the 004 gallery (debug builds only).

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — data, vectors, privacy guardrails

- [x] T001 [P] [back] Write `catalog/templates/banks.yaml` for `blubank`, `bank-mellat`, `bank-melli`, `bank-pasargad`, `bank-saderat`, `bank-tejarat` (Persian label, SMS sender IDs, banking-app package names, card BINs), gathered by the team from public sources and their own devices (FR-030)
- [x] T002 [P] [devops] Implement `scripts/catalog/scrub_check.py` per FR-040 (Luhn 16-digit, `IR`+24, Iranian mobiles, names not in `catalog/templates/synthetic-names.txt`) with tests `scripts/catalog/test_scrub_check.py`; add it to pre-commit (files under `catalog/templates/` and `testdata/`) and to the 002 `contracts` CI job
- [x] T003 [P] [front] Write `testdata/scrubber-vectors.json` (≥ 40 synthetic cases: cards with separators, Luhn-invalid look-alikes kept, IBANs, mobiles in three digit scripts, names after «به نام», «از طرف», «انتقال به», account-number patterns, benign merchant text unchanged) and `testdata/merchant-key-vectors.json` (≥ 30 cases: ی/ي, ک/ك, ZWNJ, `SNAPP*TRIP`, branch numbers, mixed Latin/Persian) (FR-014, FR-015)
- [x] T004 [P] [back] Draft a constitution clarification PR text in `docs/governance/proposals/2026-11-constitution-fixtures.md` changing Art. VI §2 "committed real-world notification test fixtures" to "fixtures that reproduce real bank message formats with synthetic values only (no real customer data)", bumping the version to 2.1.1 on leads' approval (ratification is by the leads, not this task)

---

## Phase 2: Foundational — catalog validator & signer (Go, TDD)

- [x] T005 [back] Write tests, then implement `services/core/internal/infrastructure/catalog/{loader.go,re2lint.go,fixtures.go}`: load YAMLs → validate against `bundle.schema.json` (santhosh-tekuri/jsonschema) → compile patterns with `regexp` and reject constructs outside research R2 → run every fixture (normalizers + extraction) and compare `expect` exactly → check `category_hint` IDs exist in `catalog/taxonomy/v1.yaml` (FR-031)
- [x] T006 [back] Write tests, then implement `internal/infrastructure/catalog/signer.go` (JCS canonicalization, Ed25519 sign/verify, `key_id`) and `cmd/api/catalog.go` subcommands `validate` and `publish [--dry-run --out]` via use cases `internal/usecase/catalog/{validate.go,publish.go}` (monotonic version, immutable insert, audit) (FR-032, FR-036)
- [x] T007 [devops] Add a `catalog` CI job (runs when `catalog/**` changes): `api catalog validate`, scrub-check, and the Dart fixture parity test (T014). Add the `catalog-release` GitHub environment (required reviewers) holding `CATALOG_SIGNING_KEY`, and a manual workflow `catalog-release.yml` that runs `publish --dry-run --out apps/mobile/assets/catalog/bundle.v<N>.json` and opens a PR with the signed baseline (FR-036, research R3)

**Checkpoint**: Templates can be validated and signed; CI guards them.

---

## Phase 3: User Story 5 - Templates update without an app release (Priority: P1)

**Goal**: Endpoints + device bundle service (FR-033–FR-035, FR-037).

**Independent Test**: quickstart step 6.

- [x] T008 [P] [US5] [back] Write integration + contract tests `tests/integration/catalog/endpoints_test.go`: `GET /v1/catalog/taxonomy` 200 with ETag then 304 with `If-None-Match`; `GET /v1/catalog/templates?since=1` → 200 v2; `since=2` → 304; guest token required (401 without); response matches the openapi schema; Redis cache invalidated on publish
- [x] T009 [US5] [back] Implement `internal/usecase/catalog/{get_taxonomy.go,get_bundle.go}`, `controllers/v1/catalog_controller.go`, Redis caching and ETags per research R7, rate limit 60/device/hour (FR-033)
- [ ] T010 [P] [US5] [front] Write `test/core/catalog/bundle_service_test.dart`: valid signed bundle v2 → active; bad signature → rejected, v1 kept; version ≤ active → rejected; one embedded fixture failing on the Dart engine → rejected; debug dev key rejected in a release-config test; no valid bundle at all → fallback-only mode flag (FR-034, FR-037, SC-007)
- [ ] T011 [US5] [front] Implement `lib/core/catalog/{pinned_keys.dart,bundle_service.dart,taxonomy_service.dart}`: check on start when online and ≥ 6 h since `last_bundle_check_at`, download via the 005 API client, verify over the transported bytes, run fixtures, store in `template_bundles`, activate, and push the allow-list to native via `updateAllowList`; taxonomy refresh by version (FR-034, FR-035)
- [ ] T012 [US5] [devops] Produce the first signed baseline `apps/mobile/assets/catalog/bundle.v1.json` through `catalog-release.yml` once T015–T020 templates merge, and register the asset in `pubspec.yaml`

---

## Phase 4: User Story 1 - SMS becomes a ledger row (Priority: P1) 🎯 MVP

**Goal**: Templates, Dart engine, privacy, discovery, pipeline, Kotlin SMS capture (FR-001, FR-003–FR-005, FR-010–FR-015, FR-018, FR-019, FR-041).

**Independent Test**: quickstart steps 1–2.

### Templates (data, one bank per task)

- [x] T013 [P] [US1] [back] Write `catalog/templates/ignore.yaml` (ads, loan offers, OTP/2FA with `purge_body: true`, "new message" notifications) with ≥ 3 fixtures per rule, and `name_markers`
- [x] T014 [US1] [front] Write `apps/mobile/test/ingestion/template_fixtures_test.dart` that loads every template and fixture (YAML → JSON via `make generate` into `test/fixtures/templates.json`) and runs them through the Dart engine; this is the parity half of FR-031 (fails until T021)
- [x] T015 [P] [US1] [back] Write `catalog/templates/bank-mellat.yaml`: templates for purchase, ATM withdrawal, transfer out, transfer in/deposit, salary, fee, balance-only (ignore or balance update), each with ≥ 3 synthetic fixtures copied from real layouts (FR-030, FR-040)
- [x] T016 [P] [US1] [back] Write `catalog/templates/bank-melli.yaml` (same message-type coverage as T015)
- [x] T017 [P] [US1] [back] Write `catalog/templates/blubank.yaml` (SMS and in-app notification formats)
- [x] T018 [P] [US1] [back] Write `catalog/templates/bank-pasargad.yaml` (SMS + Vipod notification formats)
- [x] T019 [P] [US1] [back] Write `catalog/templates/bank-saderat.yaml`
- [x] T020 [P] [US1] [back] Write `catalog/templates/bank-tejarat.yaml`

### Dart engine & privacy (tests first)

- [x] T021 [US1] [front] Write tests, then implement `lib/ingestion/parse/{pattern_lint.dart,normalizers.dart,template_engine.dart}` per research R2 (whole-message digit normalization, `(?P<` → `(?<`, priority order, ignore rules, Toman ×10, Jalali + Tehran → UTC via the 004 formatter, int64 overflow → `failed`) so T014 passes (FR-011, FR-013)
- [x] T022 [P] [US1] [front] Write tests, then implement `lib/ingestion/parse/fallback_parser.dart` (keywords برداشت/واریز/خرید/انتقال/…, the largest amount-like number near «ریال»/«تومان», direction mapping; ads and OTP fixtures from `ignore.yaml` must NOT produce transactions) (FR-012)
- [ ] T023 [P] [US1] [front] Write tests against `testdata/scrubber-vectors.json` + `pii-redaction-vectors.json`, then implement `lib/ingestion/privacy/scrubber.dart` per research R5 (FR-014)
- [x] T024 [P] [US1] [front] Write tests against `testdata/merchant-key-vectors.json`, then implement `lib/ingestion/privacy/merchant_key.dart` (`mk1`) (FR-015)
- [x] T025 [P] [US1] [front] Write tests, then implement `lib/ingestion/ledger/account_discovery.dart` (upsert by bank/kind/last4, bank from template, newer-message-only balance update) (FR-018)
- [x] T026 [P] [US1] [front] Write tests, then implement `lib/ingestion/classify/template_hint_classifier.dart` (L1: `type` + `category_hint` → `deterministic` level, confidence 1.0 when a hint exists; otherwise `none` + `needs_review` + `enqueueCloud`) and the `TransactionClassifier` port per contracts (FR-019)
- [ ] T027 [US1] [front] Write tests with a fake inbox bridge, then implement `lib/ingestion/pipeline.dart` (drain → insertIfNew → parse/fallback/ignore → scrub → classify → insertCaptured (+ dedupe/matcher hooks) → ack, one DB transaction per item, failure → `failed` with retry ≤ 5, no body in logs) and `lib/ingestion/ingest_main.dart` (`@pragma('vm:entry-point')` headless entry) (FR-010, FR-041)

### Kotlin capture

- [x] T028 [P] [US1] [front] Write JVM unit tests, then implement `capture/AllowList.kt` and `capture/NativeInbox.kt` (Keystore AES-GCM row encryption, `append`, `drain(limit)`, `ack`, `stats`; survives process death) (FR-003)
- [x] T029 [US1] [front] Implement `capture/SmsReceiver.kt` (manifest-registered, sender check before body read, multipart concat, `goAsync`, append, enqueue unique `process-inbox` work, emit `captured` event) and wire the `drainInbox`/`ack`/`updateAllowList`/`inboxStats` methods in `CapturePlugin.kt` (FR-001, FR-004, FR-005)
- [x] T030 [US1] [front] Register the `workmanager` callback dispatcher → `ingestMain`, foreground drain on app resume and on the `captured` event, guarded by `captureModeProvider` (FR-010)
- [ ] T031 [US1] [front] Write the instrumented test `android/app/src/androidTest/.../SmsCaptureTest.kt` + patrol `integration_test/ingestion_test.dart` using `adb emu sms send`: allow-listed SMS with the app killed → transaction within 30 s; non-allow-listed → inbox unchanged (US1 AS1–AS2, SC-003)

**Checkpoint**: Live SMS capture works end to end for 6 banks.

---

## Phase 5: User Story 2 - Notifications + dedupe (Priority: P1)

**Goal**: FR-002, FR-016.

**Independent Test**: quickstart step 3.

- [x] T032 [P] [US2] [front] Write tests, then implement `lib/ingestion/ledger/deduper.dart` (fingerprint current + adjacent bucket, merge rule per research R4; SMS+notification 2 min apart → 1; identical 5 min apart → 2) (FR-016, SC-004)
- [ ] T033 [US2] [front] Implement `capture/FinanceNotificationListener.kt` (allow-listed packages, title + big text, skip group summaries/ongoing, content hash from key + postTime, append + enqueue), replacing 005's empty service; add a debug-only allow-list override for the test app (FR-002)
- [ ] T034 [US2] [front] Add patrol/instrumented test `integration_test/notification_dedupe_test.dart` using a debug helper app (`apps/mobile/tools/notify_helper/`) posting synthetic bank notifications, with and without a matching SMS (US2 AS1–AS4)

---

## Phase 6: User Story 3 - Internal transfers (Priority: P2)

- [x] T035 [US3] [front] Write tests, then implement `lib/ingestion/ledger/transfer_matcher.dart` per research R4 (10 min window, closest first, deterministic tie-break, unlink list respected, category `transfer.internal`), invoked from the pipeline inside the insert transaction; expose `unlinkTransfer(groupId)` for feature 008 (FR-017)

---

## Phase 7: User Story 4 - Backfill (Priority: P2)

- [x] T036 [US4] [front] Implement `readSmsInbox` in `CapturePlugin.kt` (ContentResolver query on allow-listed senders, `date >= since`, paged by `_id`) with an instrumented test
- [x] T037 [US4] [front] Write tests, then implement `lib/ingestion/backfill.dart` (90 days, batches of 50 in a background isolate, resumable `backfill_cursor`, same pipeline, triggered when `permissions.sms` becomes granted) (FR-020)
- [ ] T038 [US4] [front] Implement coalesced M05 notifications (backfill summary; `review_needed` at most once per 10 min; salary-type credit → `income_received`) through `NotificationRepository` (FR-021)
- [ ] T039 [US4] [front] Add `scripts/dev/seed-sms-inbox.sh` (writes N synthetic fixture messages into the emulator inbox via `adb shell content insert`) and a patrol perf test: 300 messages < 60 s, frame build times recorded (SC-005)

---

## Phase 8: Polish & soak

- [ ] T040 [front] Add the debug ingestion log page to the 004 gallery (`lib/dev/gallery/ingestion_log.dart`): hash, sender, template ID, status, timings only (FR-041)
- [ ] T041 [devops] Write `scripts/dev/sms-soak.sh` (1,000 synthetic messages, random `am force-stop` and emulator reboot) and run it in the nightly emulator job; compare native-capture count with `raw_messages` count; capture traffic with mitmproxy and grep for fixture text (SC-002, SC-006)
- [x] T042 [P] [back] Record fixture parse rates per bank in `specs/006-sms-ingestion/quickstart.md` "Measured" (SC-001)
- [x] T043 [P] [front] Document OEM battery-optimization guidance in `docs/guidelines/android-background.md` and add an `inboxStats().lastCapturedAt` check exposed via a provider for 011 to show a tip later
- [x] T044 [P] [back] Update `docs/architecture/architecture.md` §9.4 (template bundle format → link to `bundle.schema.json`) and the ADR-0006 "Consequences" with the dual-engine parity rule
- [x] T045 [P] [back] Update `specs/RUBRIC-COVERAGE.md` (#12 mocking/offline tests, #47 note: ingestion is local; async path is 007)
- [x] T046 [back] Open the constitution clarification PR from T004 for leads' review (do not merge without their approval)

---

## Dependencies & Execution Order

```text
Setup (T001–T004) → Foundational (T005–T007)
  → US5 backend (T008–T009) ─┐
  → Templates T013, T015–T020 (parallel per bank) → T012 baseline
  → Dart engine T021–T027 → Kotlin T028–T031 → US2 (T032–T034) → US3 (T035) → US4 (T036–T039) → Polish
  → US5 device (T010–T011) after T021
```

- T014 fails until T021 lands (expected red → green).
- T012 (signed baseline) needs at least one bank's templates merged and the `catalog-release` environment.
- 007 depends on T026 (port) and T027 (pipeline enqueue). 008/009/011 depend on US1 producing data.

### Parallel Opportunities

- The six bank template tasks (T015–T020) can go to different people.
- T022–T026 in parallel (separate files); T028 parallel with the Dart work.

## Parallel Example: User Story 1

```bash
Task: "T015 Mellat templates"  Task: "T016 Melli"  Task: "T017 BluBank"
Task: "T023 scrubber"          Task: "T024 merchant key" Task: "T025 account discovery"
```

## Implementation Strategy

1. Validator + one bank (Mellat) + Dart engine + SMS capture → first live row (MVP).
2. Remaining banks in parallel; notifications + dedupe; bundle updates.
3. Transfers, backfill, soak.

## Notes

- Issue export labels: per tag + `feature:006-sms-ingestion`; milestone `006 sms-ingestion`.
- Real SMS texts never go in git, issues, PRs, or chat; only synthetic fixtures.

## Phase 9: Convergence

- [ ] T047 [front] Exercise NativeCapture.drain with a fake inbox and an injected database failure. Verify that rollback leaves the item unacknowledged, retries stop at five, and a successful replay commits once before ack per T027 and FR-010 (partial)
