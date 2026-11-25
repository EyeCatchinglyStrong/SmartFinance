# Data Model: 016

## Server `core` (migration `0000NN_core_replica`)

All replica tables: `user_id uuid NOT NULL REFERENCES users`, `id uuid` (device UUIDv7), `version int`, `updated_at timestamptz`, `device_id uuid`, `deleted_at timestamptz NULL`, `server_seq bigint NOT NULL`, `received_at timestamptz DEFAULT now()`; `PRIMARY KEY (user_id, id)`; index `(user_id, server_seq)`.

| Table | Plaintext fields | Encrypted (`*_enc bytea`, user DEK) |
|---|---|---|
| `replica_accounts` | `kind`, `bank_id`, `initial_balance_minor bigint`, `reported_balance_minor bigint`, `reported_at`, `is_primary`, `archived_at`, `color_token` | `alias`, `bin6`, `last4` |
| `replica_transactions` | `account_id`, `occurred_at`, `amount_minor bigint`, `currency`, `direction`, `type`, `category_id`, `user_category_id`, `class_level`, `status`, `source`, `transfer_group_id` | `merchant_name`, `merchant_key`, `note`, `reference_code` |
| `replica_transaction_splits` | `transaction_id`, `category_id`, `user_category_id`, `amount_minor bigint`, `is_business` | `note` |
| `replica_user_categories` | `parent_category_id`, `icon`, `color_token` | `name` |
| `replica_rules` | `category_id`, `user_category_id`, `match_kind`, `priority` | `pattern` |
| `replica_budgets` | `category_id`, `user_category_id`, `limit_amount_minor bigint`, `currency`, `effective_from_ym int`, `removed_from_ym int` | — |
| `sync_devices` | `user_id`, `device_id`, `last_push_at`, `last_pull_at` | — |
| `monthly_rollups` | `user_id`, `period_ym int`, `category_id text`, `direction text`, `sum_minor bigint`, `count int`; PK `(user_id, period_ym, category_id, direction)` | — |

Sequence `core.replica_seq`. Grants: `sf_core_app` SELECT/INSERT/UPDATE/DELETE on replica tables (DELETE needed for replica delete and account deletion).

## Device (drift schema step)

- `sync_changes(table TEXT, row_id TEXT, changed_at INTEGER, PRIMARY KEY(table,row_id))`.
- `sync_state` keys in `app_settings`: `sync_enabled`, `sync_cursor`, `sync_last_success_at`, `sync_last_error`.
- Temp table `sync_apply_guard` (created per connection).

Update `docs/architecture/data-model.md` §2, §3 (replace "Planned: sync replica").
