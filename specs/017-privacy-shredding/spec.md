# Feature Specification: Privacy Audit, Transparency & Crypto-Shredding

**Feature Branch**: `017-privacy-shredding` (implementation: `sprint3/feat/core-account-deletion` [back], `sprint3/feat/app-privacy` [front])

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope §3.8 transparency page and one-tap crypto-shredding; screens S15, M02; architecture §7.7 account deletion; ADR-0008; 007 T039 placeholder (`usecase/account/delete.go` emitting `user.deleted`). Roadmap: Sprint 3.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S15 `docs/design-system/screens/s15_privacy_audit_shredding.{html,png}`; M02 `m02_crypto_shred_dialog.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `SectionHeader`, `ReceiptStamp` («تضمین امنیت», «حاوی اطلاعات حساس», «کاملاً پالایش‌شده»), `LeaderRow`, `MonoBlock` (SMS sample), `ReceiptTextField` (confirm phrase), `ReceiptButton` (destructive red ink), c04 snackbar.
- **Design-system additions required**: (1) **c23 Outbound data log** (list of what the app sent and when: endpoint purpose, field names, size; no values beyond what was sent). (2) **Copy accuracy fix on M02 and S15**: «داده‌ها فوراً از سرور محو می‌گردند» must say that server rows and encrypted fields become unreadable immediately, while amounts in encrypted server backups age out within 7 days, and that k-anonymous category votes already merged into the shared catalog remain (architecture §7.7). (3) **c24 Shredding progress / done** (wipe in progress, then return to S01). (4) Mockup sample SMS must use a synthetic name. Each needs approval.
- **Human designer approval**: S15, M02 Approved (2026-10-31) → **PENDING RE-APPROVAL** after the copy fix. c23, c24: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

The app's core promise is that bank SMS never leave the phone. S15 lets users check that promise themselves: see a message before and after scrubbing, see what the app has sent to the network, see how their data is stored, take a copy, and destroy everything permanently. Destruction must reach the server too, including backups, via crypto-shredding.

## Clarifications

### Session 2026-11-15

- Q: Which SMS does the live scrubber show? → A: By default the most recent message in `raw_messages` (on device only, never sent), falling back to a built-in synthetic sample when there is none. The user can also paste or type text. Output fields come from the 006 parser + scrubber: person name, balance, full card/IBAN → «[حذف شد]»; merchant and amount kept. Nothing is sent or logged.
- Q: What does the outbound log record? → A: Every request from the 005 API client: time, purpose (classification, search, catalog, crypto prices/balances, sync, spaces, auth), field names in the body, body size, response status. Not the values. Kept 30 days or 500 rows. Crypto addresses and phone numbers are never written to the log.
- Q: What are the storage facts? → A: Cipher (SQLCipher AES-256, from `PRAGMA cipher_version`), Keystore-backed key («رمزنگاری سخت‌افزاری فعال» only if the key is hardware/StrongBox-backed), transaction count, DB file size, active template count (006 bundle).
- Q: What does the JSON download contain? → A: 014 `BackupExporter.exportJson()` (same allow-list, no raw SMS).
- Q: What exactly happens on shred? → A: (1) The user types «حذف کامل» in M02 and confirms. (2) If signed in, `DELETE /v1/me`; if guest, `DELETE /v1/devices/me`. (3) Regardless of the network result, the device deletes the SQLCipher key from the Keystore, deletes the DB file and WAL, clears secure storage, caches, WorkManager jobs, local notifications, and exported temp files. (4) The app restarts at S01 as a new install. If step 2 failed, a minimal `pending_deletion` record (device private key + user id) survives in secure storage, and the deletion is retried on next launch before onboarding continues; it is removed once the server confirms.
- Q: What does the server do on `DELETE /v1/me`? → A: In one transaction: null the user's `dek_wrapped` (crypto-shred: every `*_enc` field in DB and backups is unreadable), run every registered `UserDeletionHandler` (devices revoked, refresh tokens revoked in Redis, replica + rollups deleted by 016, space memberships tombstoned by 013), delete the `users` row's phone fields, write an audit entry, and write a `user.deleted` outbox event (contributor HMAC) that the AI service consumes (007). Response 204. Idempotent: a second call with a still-valid token returns 204.
- Q: Re-signup with the same phone? → A: Allowed; creates a brand-new user (phone HMAC was removed).
- Q: Is there a grace period? → A: No. Deletion is immediate and irreversible, which is why M02 requires the typed phrase.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Verify the scrubber myself (Priority: P1)

**Independent Test**: Seed a synthetic raw message with a synthetic name, a 16-digit Luhn-valid number, and a balance; open S15 and compare the two panels.

**Acceptance Scenarios**:

1. **Given** a raw message on device, **Then** panel 1 shows it with «حاوی اطلاعات حساس», panel 2 shows «[حذف شد]» for name, balance, and card/IBAN, and the merchant + amount, matching the approved layout.
2. **Given** no raw messages, **Then** the synthetic sample is used and labelled as a sample.
3. **Given** typed text, **Then** the panels update as the user types (debounced 300 ms), with no network calls.

---

### User Story 2 - See what left my phone (Priority: P2)

**Acceptance Scenarios**:

1. **Given** the app classified 3 transactions and fetched crypto prices, **Then** c23 lists those requests with purpose, field names, size, and time, newest first.
2. **Given** any log row, **Then** it contains no amounts, merchant values, addresses, or phone numbers.

---

### User Story 3 - Storage facts and my copy (Priority: P2)

**Acceptance Scenarios**:

1. **Given** S15, **Then** «وضعیت مخزن داده روی دستگاه» shows the cipher, key protection, transaction count, DB size, and template count from live values.
2. **Given** «دانلود نسخه کامل پشتیبان …», **Then** the 014 JSON export runs and offers save/share.

---

### User Story 4 - Destroy everything (Priority: P1)

**Acceptance Scenarios**:

1. **Given** M02, **When** the phrase is not exactly «حذف کامل», **Then** the destructive button stays disabled.
2. **Given** a signed-in user with sync and a space, **When** they confirm, **Then** the server returns 204, replica rows are gone, their space membership shows «عضو حذف‌شده», a `user.deleted` event is published, and the app restarts at S01 with an empty database.
3. **Given** the network is down, **Then** local data is destroyed anyway, and on next launch the pending server deletion is retried and then cleared.
4. **Given** a guest, **Then** the device is revoked server-side and local data destroyed.
5. **Given** a server backup taken before deletion, **When** restored in a test environment, **Then** the user's `*_enc` fields cannot be decrypted (DEK gone).

### Edge Cases

- App killed mid-wipe: on next launch, the presence of `shred_in_progress` in secure storage resumes the wipe before anything else.
- Keystore key deletion fails (OEM bug): the DB file is still deleted and overwritten-on-delete is not relied on; the failure is reported to Sentry without user data.
- Token expired at shred time: refresh first; if refresh fails, get a device token through 005's device-signature challenge and call `DELETE /v1/devices/me?delete_linked_user=true`. Proof of the linked device's private key is enough to delete its user (research R3).
- Admin attempts to view a deleted user: nothing to show (INV-9 already).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Route `/privacy` MUST implement S15 per the re-approved layout, reachable from S14 and c15.
- **FR-002**: The live scrubber MUST use the 006 parser + scrubber on device only, with the default-message rule and a synthetic fallback; no network, no logging of the text.
- **FR-010**: The 005 API client MUST record every request in device table `outbound_audit` (time, purpose, field names, size, status) via an interceptor, with 30-day / 500-row retention; c23 lists them.
- **FR-011**: Field-name extraction MUST walk the JSON body keys only; values are never stored.
- **FR-020**: Storage facts MUST be read live (`PRAGMA cipher_version`, Keystore `isInsideSecureHardware`, counts, file size, bundle template count).
- **FR-021**: The download action MUST call 014 `BackupExporter.exportJson()`.
- **FR-030**: M02 MUST require the exact phrase «حذف کامل» (normalized Persian characters) before enabling the action.
- **FR-031**: `ShredService` MUST follow the clarified order with `shred_in_progress` / `pending_deletion` markers and resume/retry on next launch.
- **FR-040**: `core-api` MUST implement `DELETE /v1/me` (user) and `DELETE /v1/devices/me` (guest or linked device), sealed in `openapi.yaml`, idempotent, returning 204.
- **FR-041**: `usecase/account/delete.go` MUST replace 007's placeholder: one UoW transaction nulls `dek_wrapped`, runs all registered `UserDeletionHandler`s, scrubs phone fields, writes audit + `user.deleted` outbox event.
- **FR-042**: A `UserDeletionRegistry` MUST let features register handlers at wiring time; 005 registers devices + refresh tokens; 013 and 016 register theirs.
- **FR-043**: The admin CLI `api user delete --phone` (007 T039) MUST call the same use case.
- **FR-050**: Rubric #30 evidence: document in `docs/security/data-protection.md` what is encrypted where (device SQLCipher, server envelope fields, backups) and how shredding works.

### Key Entities

Device: `outbound_audit`. Secure storage markers: `shred_in_progress`, `pending_deletion`. Server: no new tables (`users.dek_wrapped` becomes nullable; a `deleted_at` user row keeps only `id`).

## Success Criteria *(mandatory)*

- **SC-001**: After shredding, the device DB file, WAL, and Keystore alias don't exist, and 0 app files remain except the `pending_deletion` marker when the server call failed (instrumented test).
- **SC-002**: After `DELETE /v1/me`, 0 rows for the user in replica, spaces (except tombstoned members), devices, and Redis refresh keys; AI votes for the contributor are gone within 60 s (integration test with RabbitMQ).
- **SC-003**: A pre-deletion `pg_dump` restored after deletion yields 0 decryptable `*_enc` fields for the user.
- **SC-004**: 0 values (amounts, merchants, addresses, phones) in `outbound_audit` after the full E2E suite (scan).
- **SC-005**: The scrubber panel never makes a network call (network guard test).

## Assumptions

- 005 device signature auth, DEK provider; 006 parser/scrubber callable from UI; 007 `user.deleted` consumer and events; 013/016 register handlers when they land (017 ships first with 005's handler only); 014 backup exporter.
