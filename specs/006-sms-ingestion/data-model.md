# Data Model: 006

No new persistent tables beyond [`docs/architecture/data-model.md`](../../docs/architecture/data-model.md) (`raw_messages`, `transactions`, `accounts`, `template_bundles`, `notifications`, `app_settings`, `pending_classifications`; core `template_bundles`, `taxonomy_*`).

New `app_settings` keys: `backfill_cursor` (`{lastId, sinceMillis, done}`), `transfer_unlinks_json`, `last_bundle_check_at`.

Native inbox (transient, Kotlin): `inbox(content_hash TEXT PK, channel TEXT, sender TEXT, body_enc BLOB, iv BLOB, received_at INTEGER)`; rows deleted on `ack`.

`raw_messages.parse_status` transitions: `pending → parsed | fallback | ignored | failed`; `failed → pending` on retry (max 5, then stays `failed`).
