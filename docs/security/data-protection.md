# SmartFinance Data Protection & Crypto-Shredding

This document describes how SmartFinance protects user financial data at rest, in transit, and in backups, and how full account deletion (crypto-shredding) works across device and server (FR-050, QA-1, QA-8, ADR-0008).

---

## 1. Device-Side Storage (`apps/mobile`)

- **Encrypted local database**: The authoritative transaction ledger (`smartfinance.db`) uses `drift` + `SQLCipher` (AES-256).
- **Hardware-backed key**: The database key is stored in Android Keystore (verified via `KeyInfo.isInsideSecureHardware` / `securityLevel` on API 23+/31+) and `flutter_secure_storage`.
- **On-device PII boundary (INV-1, INV-2)**: Raw SMS bodies, card numbers, IBANs, and person names are scrubbed on-device before any network call.

---

## 2. Server-Side Envelope Encryption (`services/core`)

For users who opt into cloud sync or shared spaces:
- **Per-user DEK**: Each user has a random 256-bit Data Encryption Key (AES-256-GCM) wrapped by a Key Encryption Key (KEK) stored outside PostgreSQL (Kubernetes Secret / Vault).
- **Isolated key table**: Wrapped DEKs are stored exclusively in `core.user_keys` (`user_id`, `dek_wrapped`, `kek_id`), separated from `core.users`.
- **Encrypted columns (`*_enc`)**: Free-text and identifying columns (`merchant_text_enc`, `note_enc`, `alias_enc`, `nickname_enc`) are encrypted with the user's DEK using table/row/field AAD binding.
- **Plaintext numeric/categorical columns**: `amount_minor` (`int64`), `category_id`, and `occurred_at` remain plaintext for SQL monthly rollups (`monthly_rollups`).

---

## 3. Key-Outside-Backup Rule

If wrapped DEKs were stored in `core.users`, every `pg_dump` backup would contain them, allowing a restored backup + KEK to decrypt a deleted user's fields.

To prevent this:
1. All automated `pg_dump` jobs **must** pass `--exclude-table=core.user_keys`.
2. `core.user_keys` is backed up separately to the secret store with **1-day retention**.
3. Verified in CI by `scripts/db/test_backup_shred.sh`.

---

## 4. Account Deletion & Crypto-Shredding Steps

### 4.1 Server Deletion (`DELETE /v1/me` or `DELETE /v1/devices/me?delete_linked_user=true`)
All steps execute inside a single `UnitOfWork` transaction (any handler failure rolls back the entire deletion, including key destruction, so the operation is safely retryable):
1. **Registered deletion handlers** run in order (`usecase/account/registry.go`):
   - Revoke device credentials and delete Redis refresh token families (`005`).
   - Delete synced replica rows, monthly rollups, and `sync_devices` (`016`).
   - Tombstone shared-space memberships (`kind = deleted`, `nickname_enc` replaced) while preserving settlement balances (`013`).
2. **Crypto-shred**: Delete the user's row from `core.user_keys` (and null any legacy fields). All `*_enc` fields in live storage and in every `pg_dump` backup become immediately unreadable.
3. **Hard purge & outbox**: Purge user-owned rows, write an ID-only `audit_log` entry, and stage a `user.deleted` outbox event (carrying only the contributor HMAC) so `services/ai` removes the contributor's votes within 60 s.

### 4.2 Device Wipe
1. Persist `shred_in_progress` marker (resumable if killed mid-wipe).
2. Call `DELETE /v1/me` (or `DELETE /v1/devices/me`); if offline, record `pending_deletion`.
3. Close `drift`, delete `smartfinance.db`, `-wal`, `-shm`, and `-journal`.
4. Delete the Keystore alias (`deleteKey`), clear `flutter_secure_storage` (except `pending_deletion`), cancel WorkManager jobs and notifications, and delete temp/export directories.

---

## 5. Retention Matrix (What Remains & For How Long)

| Data | After Deletion | Retention / Notes |
|---|---|---|
| Local SQLite DB, WAL/SHM, Keystore key | Deleted immediately | 0 s |
| `core.user_keys` (wrapped DEK) | Deleted immediately in DB | ≤ 1 day in separate secret-store key backup |
| Encrypted free-text in `pg_dump` backups | Unreadable immediately (no DEK) | Dump ages out in ≤ 7 days |
| Plaintext numeric/categorical rows in old backups | Present in old `pg_dump` only | Ages out in ≤ 7 days |
| AI per-contributor votes (`services/ai`) | Deleted via `user.deleted` event | ≤ 60 s |
| Merged anonymous category aggregates | Retained (non-identifying) | Indefinite; contains no user/device ID |
| Security `audit_log` | Retained (IDs & action only, zero PII) | Per audit policy |
