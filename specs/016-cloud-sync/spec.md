# Feature Specification: Opt-In Encrypted Cloud Sync & Restore

**Feature Branch**: `016-cloud-sync` (implementation: `sprint4/feat/core-sync` [back], `sprint4/feat/app-sync` [front])

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope §3.8 (opt-in sync, UUIDv7, last-writer-wins, server stores encrypted replica); architecture §7.6, §9 replica, §14.2 rollups; ADR-0001, ADR-0007, ADR-0008, ADR-0013. 005 deferred backup/restore to "sync later". S14 sync block (015 stub). Roadmap: Sprint 4.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S14 sync block (`s14_settings_security.{html,png}`, re-approval pending from 015); M05 backup card (`m05_notifications_modal.{html,png}`, re-approval pending from 015).
- **Receipt design-system elements used**: `ReceiptSheet`, `LeaderRow`, `ReceiptSwitch`, `ReceiptButton`, `ReceiptStamp`, c04 error/snackbar, c02 progress.
- **Design-system additions required**: (1) **c20 Sync opt-in consent sheet**: what is uploaded (amounts, dates, categories readable by the server for summaries; merchant names, notes, card aliases and last-4 encrypted; raw SMS and crypto addresses never), enable/cancel. (2) **c21 Restore prompt** after sign-in on a device when the server holds a backup («بازیابی نسخه پشتیبان» with record count and date, restore/skip). (3) **c22 Turn off sync sheet** (keep vs delete the server copy). Each needs approval.
- **Human designer approval**: S14 / M05 pending re-approval (015 T001). c20–c22: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

The phone is the system of record (INV-3). Users who sign in can opt in to a server replica, so a lost or replaced phone doesn't lose their history, and so later features (read-only web, ADR-0013 phase 2) can read summaries. The MVP has a single writer per user (one phone), so last-writer-wins per record is enough.

## Clarifications

### Session 2026-11-15

- Q: Does signing in turn sync on? → A: No. Sync is a separate explicit opt-in (c20) after sign-in. Default off.
- Q: Which tables sync? → A: `accounts`, `transactions`, `transaction_splits`, `user_categories`, `rules`, `budgets` (012). Never: `raw_messages` (INV-1), `pending_classifications`, `notifications`, `app_settings`, `crypto_wallets`/`crypto_assets` (addresses stay on device in MVP), `space_cache`, `budget_alert_log`, `recurring_series` (recomputable).
- Q: What does the server encrypt? → A: Per ADR-0008, with the user's DEK: merchant name/key, note, account alias, `bin6`, `last4`, user category names, rule patterns. Plaintext (for rollups): amounts, currency, direction, type, category id, occurred_at, status, bank id. The device sends over TLS; the server encrypts before writing.
- Q: Conflict rule? → A: Last-writer-wins per record by `(updated_at, version, device_id)` lexicographic. Stale pushes are reported back as `stale` and the device pulls the newer copy. Deletes are tombstones (`deleted_at`) that win if newer.
- Q: When does sync run? → A: (a) «همگام‌سازی اکنون», (b) 30 s after the last local write while the app is in the foreground, (c) a WorkManager periodic job every 6 h on unmetered network or charging, (d) app start if the last success is > 6 h old.
- Q: Batches and limits? → A: Push ≤ 500 records per request, ≤ 1 MB; pull pages of ≤ 500 by server cursor. Rate limit 60 push requests per hour per user.
- Q: Restore on a new device? → A: After sign-in, if `GET /v1/sync/status` shows a replica, c21 offers restore. Restore pulls everything and merges with any local guest data using the same LWW rule; nothing local is deleted unless a newer server tombstone exists.
- Q: Two phones signed in to the same account? → A: Allowed (005), but the MVP assumes one writer. Both can sync; LWW may drop a concurrent edit. S14 shows «این حساب روی دستگاه دیگری هم فعال است» when the server sees > 1 syncing device in 30 days. Multi-writer is deferred (ADR-0013).
- Q: Turning sync off? → A: c22: «فقط توقف» keeps the server copy; «توقف و حذف نسخه ابری» calls `DELETE /v1/sync/replica`, which deletes replica rows and rollups (the user account remains). Full account deletion is 017.
- Q: Rollups? → A: `monthly_rollups(user_id, period_ym, category_id, direction) → sum_minor, count` updated in the same transaction as each push (UoW), serving `GET /v1/dashboard/summary` (QA-7, used by 020 performance work and the future read-only web).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Turn on backup (Priority: P1)

**Independent Test**: Signed-in test user with 300 synthetic transactions enables sync on emulator A; replica row count and decrypted fields match the device.

**Acceptance Scenarios**:

1. **Given** a signed-in user on S14, **When** they enable sync and accept c20, **Then** an initial push uploads all syncable rows in batches, S14 shows «آخرین همگام‌سازی موفق: …», and one M05 backup card appears.
2. **Given** a guest, **Then** the sync control leads to S16 first.
3. **Given** the push fails mid-way (network drop), **Then** the next run resumes from the unsent records; nothing is duplicated (Idempotency-Key per batch, upsert by id).

---

### User Story 2 - Keep in sync (Priority: P1)

**Acceptance Scenarios**:

1. **Given** sync on, **When** the user edits a transaction, **Then** it is pushed within ~30 s while foregrounded, or at the next periodic run.
2. **Given** a server copy newer than the local one, **When** the device pushes, **Then** the server reports `stale`, and the next pull applies the newer copy.
3. **Given** a soft-deleted transaction, **Then** the tombstone is pushed; a hard purge after 30 days (008) pushes nothing more.
4. **Given** «همگام‌سازی اکنون», **Then** push then pull run immediately with progress and c04 error on failure.

---

### User Story 3 - Restore on a new phone (Priority: P1)

**Acceptance Scenarios**:

1. **Given** emulator B, **When** the same user signs in, **Then** c21 shows the backup date and record count; restore pulls all pages and S02/S04/S07/S10 show the same data as A.
2. **Given** B had guest transactions before sign-in, **Then** they are kept and pushed after restore.
3. **Given** «بعداً», **Then** nothing is pulled; S14 offers restore later.

---

### User Story 4 - Turn off and delete the cloud copy (Priority: P2)

**Acceptance Scenarios**:

1. **Given** «فقط توقف», **Then** sync jobs stop; server data stays.
2. **Given** «توقف و حذف نسخه ابری», **Then** replica rows and rollups for the user are deleted, an audit entry is written, and `GET /v1/sync/status` shows no replica.

### Edge Cases

- Clock skew on the device: server stores its own `received_at`; LWW uses device `updated_at` but rejects timestamps > 5 min in the future (422 for that record).
- Push with a category id unknown to the server's taxonomy version: accepted (stored as text); rollup groups it under its own id.
- 20,000-transaction initial push: 40 batches, completes in < 2 min on a good connection; resumable.
- Token expiry mid-sync: 005 refresh flow, then retry.
- Account deleted (017) while a sync job runs: the job gets 401 and stops; local sync state is cleared.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `core-api` MUST implement `POST /v1/sync/push`, `GET /v1/sync/pull`, `GET /v1/sync/status`, `DELETE /v1/sync/replica`, and `GET /v1/dashboard/summary` as sealed in `openapi.yaml` (tag `sync`), for `user` tokens only.
- **FR-002**: Push MUST validate each record against a per-table schema (allow-listed fields only; unknown fields → 422), apply LWW, encrypt the listed fields with the user's DEK (AAD = `user_id|table|id|field`), assign a monotonically increasing `server_seq`, and update `monthly_rollups`, all in one transaction per batch.
- **FR-003**: Push MUST be idempotent per `Idempotency-Key` and per record (upsert by id + LWW).
- **FR-004**: Pull MUST return records with `server_seq > cursor` for the user, ≤ 500 per page, decrypted, with `next_cursor` and `has_more`.
- **FR-005**: Records with `updated_at` > now + 5 min MUST be rejected per record with reason `clock_skew`.
- **FR-010**: The device MUST track local changes via drift triggers into `sync_changes(table, row_id, changed_at)`, suppressed while applying pulled records.
- **FR-011**: `SyncEngine` MUST run push then pull under the schedule in the clarifications, with WorkManager for the periodic job, resumable batches, and exponential backoff on 5xx/429.
- **FR-012**: Pulled records MUST be applied with the same LWW rule inside one drift transaction per page.
- **FR-013**: `SyncEngine` MUST implement 015's `syncStatusProvider` (state, last success, `syncNow`).
- **FR-020**: Restore (c21) MUST pull all pages and merge; guest data is kept and pushed afterwards.
- **FR-030**: Raw SMS, crypto wallets, secrets, and non-listed tables MUST never be included in a push (deny-by-default allow-list; test scans the outgoing payloads).
- **FR-031**: `DELETE /v1/sync/replica` MUST delete the user's replica rows and rollups in one transaction and write an audit entry.
- **FR-032**: A `UserDeletionHandler` MUST be registered with 017's registry to delete replica rows and rollups.
- **FR-040**: `GET /v1/dashboard/summary?month=` MUST read only `monthly_rollups` (never raw replica rows) and return totals by category.
- **FR-041**: Admin endpoints MUST NOT expose replica data (INV-9); only aggregate counts (synced users, rows) may be added to `/admin/v1/stats`.

### Key Entities

Server `core`: `replica_accounts`, `replica_transactions`, `replica_transaction_splits`, `replica_user_categories`, `replica_rules`, `replica_budgets`, `sync_devices`, `monthly_rollups`. Device: `sync_changes`, `sync_state` (key/value: cursor, last success, enabled). See [data-model.md](data-model.md).

## Success Criteria *(mandatory)*

- **SC-001**: A restore on a second emulator reproduces 100% of syncable rows (field-by-field comparison on a 2,000-record fixture).
- **SC-002**: 0 plaintext merchant names, notes, aliases, or last-4 in replica tables (DB scan with synthetic markers).
- **SC-003**: 0 raw SMS bodies or crypto addresses in any outgoing sync payload (payload capture test).
- **SC-004**: An interrupted 20,000-record initial sync resumes and completes with no duplicates.
- **SC-005**: `POST /v1/sync/push` (500 records) p95 < 400 ms and `GET /v1/dashboard/summary` p95 < 300 ms at 50 VUs (measured in 020).

## Assumptions

- 005 user tokens, DEK per user (`users.dek_wrapped`), KEK provider, Idempotency middleware; 003 device tables carry `version`, `updated_at`, `deleted_at`; 012 `budgets`; 015 `syncStatusProvider`; 017 deletion registry.
