# Data Model: 017

## Device

| Table | Columns | Notes |
|---|---|---|
| `outbound_audit` | `id INTEGER PK AUTOINCREMENT`; `at INTEGER`; `purpose TEXT` (`classify`, `search`, `catalog`, `crypto`, `sync`, `spaces`, `auth`, `other`); `method TEXT`; `path_template TEXT` (e.g. `/v1/spaces/{id}`, never concrete IDs); `field_names TEXT` (JSON array); `body_bytes INTEGER`; `status INTEGER` | ≤ 500 rows, ≤ 30 days; never synced; excluded from exports |

Secure storage keys: `shred_in_progress` (bool), `pending_deletion` (`{user_id?, device_id}`; the device private key stays in Keystore until confirmed).

## Server `core`

- New `core.user_keys(user_id uuid PK REFERENCES users, dek_wrapped bytea, kek_id text, created_at)`; `users.dek_wrapped` moves here (migration copies then drops the column). Excluded from `pg_dump` backups (research R2).
- `users` on deletion: `phone_hmac`, `phone_enc` set NULL, `deleted_at` set, `role` kept; `user_keys` row deleted.

Update `docs/architecture/data-model.md` §2, §3 and ADR-0008 "Consequences" (backup exclusion of keys).
