# Feature Specification: On-Device SMS & Notification Ingestion

**Feature Branch**: `006-sms-ingestion` (implementation on `sprint1/feat/app-sms-capture` [front] and `sprint1/feat/core-template-catalog` [back])

**Created**: 2026-11-06

**Status**: Draft

**Input**: Hidden dependency of S02–S07 identified in planning: "S02–S07 do nothing without the SMS ingestion pipeline (capture, parser, signed templates, scrubber, dedupe, card discovery)." Decisions (2026-11-06): MVP banks are BluBank (Saman), Mellat, Melli, Pasargad, Saderat, and Tejarat, plus a generic fallback. Fixtures use **real message formats with synthetic values**.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: No new screen. Ingestion results appear on approved screens built by other features (S02, S03, S04, S05, S07). Permission state comes from 005 (S01/M03).
- **Receipt design-system elements used**: Not applicable (no UI in this feature beyond a debug-only ingestion log in the 004 gallery).
- **Design-system additions required**: None.
- **Human designer approval**: Not applicable — no user-facing UI. Visible results use already-approved screens.
- **Approver and date**: Not applicable
- **Approval evidence**: Not applicable

## Context

The core promise «ثبت خودکار» (zero manual entry) depends on turning bank SMS and banking-app notifications into ledger rows **on the phone**, without the text ever leaving it (INV-1). Per ADR-0014, a thin Kotlin layer only captures and stores raw messages in an encrypted inbox. Dart does everything else: it matches signed, versioned parser templates (ADR-0006), extracts fields, scrubs PII, dedupes SMS/notification pairs, matches internal transfers, discovers cards, tracks reported balances, and writes transactions through the 003 repositories. The backend publishes signed template bundles and the taxonomy catalog. Classification (L0–L2 on device, cloud L3/L4) belongs to feature 007, through a port this feature calls.

## Clarifications

### Session 2026-11-06

- Q: How are parser fixtures sourced? → A (user): Real message layouts collected by the team (wording, line breaks, separators, digit style) with **every value replaced by synthetic data**: amounts, card digits, balances, dates, times, names, tracking codes. A CI scrub-check rejects fixtures that look real (Luhn-valid 16-digit numbers, real-looking IBANs, names outside an allow-list). A constitution wording clarification goes to the leads for ratification.
- Q: Which banks are covered first? → A (user, earlier): BluBank (Saman), Mellat, Melli, Pasargad, Saderat, Tejarat, plus a generic fallback that flags `needs_review`.
- Q: Which notification sources? → A: The banking apps of the same banks plus BluBank. The package allow-list ships inside the template bundle, so it can be updated without an app release.
- Q: Is past SMS history imported? → A: Yes. When SMS permission is granted, the app backfills the last 90 days of inbox messages from allow-listed senders, in the background and in batches. Cloud classification of the backfill is feature 007's async job path.
- Q: Who publishes template bundles in Sprint 1 (admin web is out)? → A: An operator CLI (`api catalog publish`). It validates RE2 safety, runs all fixtures, signs with the Ed25519 catalog key, and stores the bundle. CI runs the same validation on every template change.
- Q: How does the device trust a bundle? → A: The app pins the catalog public key(s) at build time and accepts only bundles with a valid signature, a version newer than the active one, and all of its own embedded fixtures passing on the device engine. The app also ships a baseline bundle so it works offline from first launch.
- Q: Which time zone and calendar do bank messages use? → A: Jalali dates and Tehran local time (UTC+03:30). They are converted to UTC at parse time using the 004 Jalali utilities. If the SMS has no date, the received time is used.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - A bank SMS becomes a ledger row automatically (Priority: P1)

A user with SMS permission pays at a shop. Within seconds of the bank SMS arriving, even with the app closed, a transaction exists locally: correct amount in Rials, direction, card (auto-created if new), merchant, time, reported balance, and source «پیامک». The raw text stays only on the phone.

**Why this priority**: Without this, the dashboard, ledger, review queue, and cards screens have no data.

**Independent Test**: Use `adb emu sms send <sender> "<synthetic fixture>"` on an emulator with the app killed. Within 30 s, the transaction is in the local DB (debug ingestion log) and the account exists. The network log shows no request containing the SMS text.

**Acceptance Scenarios**:

1. **Given** SMS permission and an SMS from an allow-listed sender, **When** it arrives (app foreground, background, or killed), **Then** it is captured into the encrypted inbox immediately, and processed into a transaction within 30 s (or on next app open if the OS defers background work).
2. **Given** an SMS from a sender not on the allow-list (personal message, 2FA code), **Then** it is never read past the sender check, never stored, and never logged.
3. **Given** a message matching a template, **Then** amount (Rials, int64), direction, type, last-4, merchant text, merchant key, `occurred_at`, reference code, and balance-after are extracted exactly as the fixture expects.
4. **Given** a message that matches no template but looks financial (amount + direction words), **Then** the fallback parser creates a `needs_review` transaction with amount and direction, and the raw message is marked `fallback`.
5. **Given** the same SMS delivered twice (OS redelivery), **Then** one raw message and one transaction exist.
6. **Given** a card last-4 never seen before, **Then** an auto-discovered account (bank from the template, `is_auto_discovered = 1`) is created and linked.
7. **Given** a balance in the SMS, **Then** the account's `reported_balance_minor` and `reported_balance_at` update only if this message is newer than the stored one.
8. **Given** processing fails for a message (bug, crash), **Then** the raw message stays `pending`/`failed` and is retried later. Capture never loses it.

---

### User Story 2 - Banking-app notifications are captured and deduplicated (Priority: P1)

A user without SMS permission (or with both) gets push notifications from a banking app. These become transactions too, and when both an SMS and a notification describe the same payment, the ledger shows one row.

**Why this priority**: Notification-only mode is the fallback when Play policy or the user blocks SMS (architecture §16 risk). Duplicates would ruin totals.

**Independent Test**: Post synthetic notifications from a test app impersonating an allow-listed package (debug build with an allow-list override), with and without a matching SMS ±3 min. Check row counts.

**Acceptance Scenarios**:

1. **Given** notification access and a notification from an allow-listed package, **Then** its title + text are captured and processed like an SMS (channel `notification`).
2. **Given** an SMS and a notification for the same payment within ±3 minutes (same account key, direction, amount, reference if present), **Then** one transaction exists. Its source is the first channel captured, and the second raw message links to it.
3. **Given** two genuinely separate identical payments 5 minutes apart, **Then** two transactions exist.
4. **Given** a notification that is an update or replacement of an earlier one (same key), **Then** it is captured once.

---

### User Story 3 - Internal transfers don't count as spending (Priority: P2)

When the user moves money from one of their cards to another, the debit and credit are paired as an internal transfer and excluded from expense and income totals (S04 «انتقال داخلی • بدون اثر در هزینه کل»).

**Why this priority**: Otherwise monthly spending doubles for transfers. Required by scope §3.4.

**Independent Test**: Feed a debit SMS from card A and a credit SMS to card B (same amount, 4 min apart). Check that both rows share a `transfer_group_id` and `is_internal_transfer = 1`.

**Acceptance Scenarios**:

1. **Given** a debit on account A and a credit on account B of the same amount within 10 minutes, both owned by the user, **Then** both get the same `transfer_group_id`, `is_internal_transfer = 1`, types `transfer_out`/`transfer_in`, category `transfer.internal`.
2. **Given** multiple candidate pairs, **Then** the closest-in-time unmatched pair is chosen, deterministically.
3. **Given** a debit with no matching credit within 10 minutes, **Then** it stays a normal `transfer_out` (personal transfer) and is classified as an expense candidate.
4. **Given** the user unlinks a matched pair, **Then** both rows return to normal, and the matcher never re-pairs them.

---

### User Story 4 - Existing SMS history is imported on first grant (Priority: P2)

Right after granting SMS permission, the user sees their last 90 days of bank transactions appear, without the UI freezing.

**Why this priority**: A new user's dashboard is empty without it, but live capture works independently.

**Independent Test**: Seed the emulator inbox with 300 synthetic messages across the 6 banks + noise, grant permission, and measure time to completion and row correctness.

**Acceptance Scenarios**:

1. **Given** SMS permission is newly granted, **Then** a background backfill reads inbox messages from allow-listed senders received in the last 90 days, in batches of 50, through the same pipeline.
2. **Given** 300 messages, **Then** backfill finishes in under 60 s on a mid-range device, and the app stays responsive (no frame > 100 ms caused by ingestion).
3. **Given** backfill is interrupted (app killed), **Then** it resumes from the last processed message without duplicates.
4. **Given** backfill completes, **Then** an in-app notification (M05, kind `income_received`/`review_needed` summary) reports how many were imported and how many need review.

---

### User Story 5 - Parser templates update without an app release (Priority: P1)

An operator adds or fixes a bank template, its fixtures pass in CI on both engines, and they publish a signed bundle. Devices pick it up on the next online check and parse new messages with it. A tampered or invalid bundle is rejected.

**Why this priority**: Bank format drift is the top risk (ADR-0006). Without signed updates, every format change needs an APK release.

**Independent Test**: Publish bundle v2 with the CLI, open the app online, confirm v2 is active and parses a v2-only fixture. Serve a bundle with a flipped byte and confirm the device rejects it and keeps v1.

**Acceptance Scenarios**:

1. **Given** a template change in `catalog/templates/`, **When** CI runs, **Then** every fixture passes in **both** the Go validator and the Dart engine, and every pattern is RE2-safe. Otherwise the PR fails.
2. **Given** `api catalog publish`, **Then** the bundle is validated, signed (Ed25519, key from a secret), stored as version N+1 (immutable), and served by `GET /v1/catalog/templates`.
3. **Given** the device is online and its active version is older, **When** it checks (on app start, at most every 6 h), **Then** it downloads, verifies the signature against pinned keys, runs the bundle's fixtures locally, and activates it only if all pass.
4. **Given** a bad signature, an older version, or a failing fixture, **Then** the bundle is rejected, the active one is kept, and the event is logged (no content).
5. **Given** a fresh install offline, **Then** the bundled baseline bundle (signed, same format) is active.
6. **Given** `GET /v1/catalog/taxonomy` and `GET /v1/catalog/templates` with `If-None-Match`, **Then** unchanged content returns 304.

### Edge Cases

- SMS split into multiple parts: Android delivers the concatenated body; the inbox stores the full text.
- Persian, Arabic-Indic, and Latin digits mixed in one message; thousands separators `,` `٬` `.`; amounts written with «ریال»; some banks send Tomans (template declares `unit: toman` → ×10).
- Messages with Jalali dates like `1403/07/24` or `۱۴۰۳/۰۷/۲۴` and times `18:45`, or no date at all.
- Amounts larger than int64 or malformed: rejected by the parser and marked `failed` (no overflow).
- Promotional SMS from bank senders (ads, loan offers): templates include ignore patterns → `parse_status = ignored`, no transaction.
- OTP/2FA SMS from bank senders: ignore patterns match, and the body is purged immediately (not kept 90 days).
- Notification from a bank app showing only "you have a new message": ignored.
- The device clock is wrong: `occurred_at` comes from the message text when present; `captured_at` keeps the device time.
- Two cards with the same last-4 at the same bank (rare): treated as one account; the user can split it later (feature 009).
- WorkManager deferred by Doze for hours: capture is safe; processing runs on next app open (foreground drain).
- Battery optimization on OEM devices (Xiaomi, Samsung) kills the receiver: documented guidance plus an in-app tip (feature 011 later). Out of scope here beyond detection of "last captured N days ago".

## Requirements *(mandatory)*

### Functional Requirements

**Native capture (Kotlin, ADR-0014)**

- **FR-001**: An `SMS_RECEIVED` receiver MUST check the sender against the active allow-list (from the active bundle, cached natively) before reading the body, and MUST drop non-matching messages without storing or logging them.
- **FR-002**: A `NotificationListenerService` MUST capture title + text of notifications from allow-listed packages only, keyed by (package, notification key, posted time).
- **FR-003**: Captured items MUST be appended to an encrypted, append-only native inbox (AES-256-GCM key in Android Keystore) as `{content_hash, channel, sender, body, received_at}`, then a unique WorkManager job `process-inbox` MUST be enqueued (KEEP policy).
- **FR-004**: The native layer MUST expose to Dart: `drainInbox(limit) -> List<Item>`, `ack(contentHashes)`, `updateAllowList(senders, packages)`, `readSmsInbox(sinceMillis, limit, afterId)` for backfill. Items are deleted from the native inbox only after `ack`.
- **FR-005**: The native layer MUST NOT parse, classify, or send anything over the network.

**Dart pipeline**

- **FR-010**: The background isolate (headless engine via WorkManager) and the foreground app MUST run the same pipeline: drain → `RawMessageRepository.insertIfNew` → parse → scrub → dedupe/match → discover account → classify (port) → `TransactionRepository.insertCaptured` → ack. Each item is processed in one DB transaction and is idempotent.
- **FR-011**: The template engine MUST execute only templates from the active verified bundle, using a restricted pattern subset (no backreferences, lookaround, or nested quantifiers; validated again at load), with named groups mapped to fields and whitelisted normalizers: `persian_digits`, `strip_separators`, `toman_to_rial`, `jalali_date`, `time_hm`, `direction_map`, `trim`, `merchant_clean`.
- **FR-012**: The fallback parser MUST detect amount + direction keywords (برداشت، واریز، خرید، انتقال، …) in allow-listed messages that no template matches, and create `needs_review` transactions of type `other` (or the detected type) with `parse_status = fallback`.
- **FR-013**: Templates MAY declare ignore patterns (ads, OTP, balance-only notices). Matching messages are `ignored`, create no transaction, and OTP-like bodies are purged immediately.
- **FR-014**: The device PII scrubber MUST produce `merchant_text` free of card numbers (Luhn), IBANs, phone numbers, and person names (from the counterparty name field or the name heuristic list in the bundle), and MUST pass the shared `testdata/pii-redaction-vectors.json` plus new `testdata/scrubber-vectors.json`. Only scrubbed text may ever reach `pending_classifications` (INV-2).
- **FR-015**: A merchant-key normalizer MUST produce the same key for spelling variants (Persian/Arabic ی/ي and ک/ك, ZWNJ, spaces, `*`, branch numbers) as defined by `testdata/merchant-key-vectors.json`, shared with the AI service (007).
- **FR-016**: Dedupe MUST use the 003 fingerprint (3-minute bucket) and also check the adjacent bucket, so messages up to ±3 min apart merge.
- **FR-017**: The transfer matcher MUST pair debit/credit of equal amount on two different user accounts within 10 minutes (closest unmatched first), set `transfer_group_id`, `is_internal_transfer`, types, and category `transfer.internal`, and respect user unlinks (`app_settings` unlink list).
- **FR-018**: Account discovery MUST upsert accounts by (bank, kind, last4) via `AccountRepository.upsertDiscovered`, and update the reported balance only from newer messages.
- **FR-019**: The pipeline MUST call a `TransactionClassifier` port (default implementation: deterministic L1 from the template's `type` and `category_hint`; feature 007 replaces it with L0–L2 and cloud queueing). Classification failures never block ingestion.
- **FR-020**: Backfill MUST run once per SMS grant (and on user request later) over the last 90 days in batches of 50, resumable via a stored cursor, and post a summary notification.
- **FR-021**: The pipeline MUST create an M05 notification per new `needs_review` batch (coalesced, at most one per 10 minutes) and per large credit (salary-like, `type = salary`) using 003 `NotificationRepository`.

**Template bundles & catalog**

- **FR-030**: Templates MUST live as data in `catalog/templates/<bank>.yaml` (format per architecture §9.4 plus `senders`, `packages`, `ignore`, `fixtures`). Every template has ≥ 3 fixtures. Every fixture has the full expected field set.
- **FR-031**: A Go validator (`api catalog validate`) MUST compile each pattern with Go `regexp` (RE2), reject non-RE2-safe constructs, run all fixtures, and check that the taxonomy IDs in `category_hint` exist. A Dart test MUST run the same fixtures through the device engine. CI fails if either engine disagrees (constitution Art. VI §2).
- **FR-032**: `api catalog publish --dir catalog/templates` MUST validate, assemble a canonical-JSON bundle with `bundle_version` = latest + 1 and `taxonomy_version`, sign the canonical bytes with Ed25519 (`CATALOG_SIGNING_KEY_FILE`, `key_id`), insert into `core.template_bundles`, and audit the action.
- **FR-033**: `GET /v1/catalog/templates?since=<version>` MUST return the latest bundle if newer than `since` (else 304), with `ETag`. `GET /v1/catalog/taxonomy` MUST return the active taxonomy with `ETag`. Both are guest-accessible, cached in Redis, and carry no user data.
- **FR-034**: The app MUST pin catalog public keys (current + next) at build time, verify signatures over canonical bytes, require `version > active`, run embedded fixtures, then activate. It MUST ship a signed baseline bundle as an asset.
- **FR-035**: Bundle checks MUST run on app start when online and at most every 6 hours, using the 005 API client (guest token).

- **FR-036**: The catalog signing private key MUST never be in git or on developer machines. It lives in a GitHub Actions environment secret (`catalog-release` environment with required reviewers) and, for operator publishes, in a mounted secret file on the server. Debug builds pin a separate dev key that release builds don't accept.
- **FR-037**: If no valid bundle is available at all (corrupt baseline and no download), the pipeline MUST still capture and store raw messages and run the fallback parser only (all results `needs_review`), and retry activation on the next start.

**Fixtures & privacy**

- **FR-040**: Fixtures MUST use real bank message layouts with synthetic values only. A CI `scripts/catalog/scrub_check.py` MUST fail on Luhn-valid 16-digit numbers, `IR`+24-digit strings, `09xxxxxxxxx` numbers, and person names not in `catalog/templates/synthetic-names.txt`.
- **FR-041**: No component may log message bodies. Debug ingestion logs show only content hash, sender, template ID, parse status, and timings.

### Key Entities

Uses 003 tables: `raw_messages`, `transactions`, `accounts`, `template_bundles`, `notifications`, `app_settings`, `pending_classifications` (written by 007's classifier); core `template_bundles`, `taxonomy_*`. New data: native encrypted inbox (transient), template source files, shared vector files.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: ≥ 95% of fixture messages per supported bank parse with all expected fields exactly; 100% of fixtures pass in both engines.
- **SC-002**: 0 lost messages across a 1,000-message capture soak test that includes app kills and reboots (capture count = raw_messages count).
- **SC-003**: SMS-to-ledger latency p95 under 30 s with the app in background on a mid-range emulator (excluding Doze deferral).
- **SC-004**: Duplicate rate 0% on the paired SMS/notification fixture set; false-merge rate 0% on the "two real identical payments 5 min apart" set.
- **SC-005**: Backfill of 300 messages under 60 s with no UI jank attributed to ingestion.
- **SC-006**: 0 occurrences of message text in network traffic, logs, or crash reports during the soak test (traffic capture + log scan).
- **SC-007**: A tampered, downgraded, or fixture-failing bundle is rejected 100% of the time in tests.

## Assumptions

- 003 repositories, 004 Jalali utilities, and 005 permission state, capture mode, and API client exist.
- The team collects at least one real example of each message type per bank (purchase, withdrawal, deposit, transfer in/out, salary, fee) and converts it to synthetic fixtures. Collection happens on team devices only; real texts are never committed or shared outside the person's device.
- Bank sender IDs and app package names are gathered by the team and stored in the bundle (data, updatable).
- The ingestion log viewer in the gallery is debug-only.
- Unparsed-sample upload for template induction (architecture §7.5) is out of Sprint 1.
