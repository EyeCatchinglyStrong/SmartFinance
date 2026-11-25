# Data Model: 013

Server `core` schema, one migration `0000NN_core_spaces`. Replaces `features-and-scope.md` §5.3 spaces tables (JSONB `split_details` normalized into `space_expense_shares` for 3NF; `phone_number` dropped). Update `docs/architecture/data-model.md` §3 and the core ERD.

| Table | Columns | Constraints / notes |
|---|---|---|
| `spaces` | `id uuid PK`; `name_enc bytea NOT NULL`; `dek_wrapped bytea NOT NULL`; `kek_id text NOT NULL`; `invite_code_hmac bytea UNIQUE`; `invite_expires_at timestamptz`; `currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency='IRR')`; `created_by uuid REFERENCES users`; `created_at`, `updated_at timestamptz`; `deleted_at timestamptz` | |
| `space_members` | `id uuid PK`; `space_id uuid NOT NULL REFERENCES spaces ON DELETE CASCADE`; `user_id uuid NULL REFERENCES users ON DELETE SET NULL`; `nickname_enc bytea`; `role text CHECK IN ('owner','member')`; `kind text CHECK IN ('user','placeholder','deleted')`; `joined_at`, `left_at timestamptz` | `UNIQUE(space_id, user_id) WHERE user_id IS NOT NULL AND left_at IS NULL`; exactly one active owner per space (partial unique index) |
| `space_expenses` | `id uuid PK`; `space_id uuid FK`; `paid_by_member_id uuid FK space_members`; `created_by_member_id uuid FK`; `total_amount_minor bigint NOT NULL CHECK (> 0)`; `currency char(3)`; `description_enc bytea NOT NULL`; `split_type text CHECK IN ('equal','exact','percent')`; `occurred_at timestamptz`; `created_at`; `deleted_at` | index `(space_id, occurred_at DESC, id)` for cursor paging |
| `space_expense_shares` | `expense_id uuid FK ON DELETE CASCADE`; `member_id uuid FK`; `amount_minor bigint NOT NULL CHECK (>= 0)`; `percent_bp int NULL` | `PRIMARY KEY (expense_id, member_id)`; deferred constraint trigger: Σ shares = total |
| `space_settlements` | `id uuid PK`; `space_id uuid FK`; `from_member_id`, `to_member_id uuid FK` (`<>`); `amount_minor bigint CHECK (> 0)`; `currency`; `method text`; `status text CHECK IN ('pending','confirmed','cancelled')`; `created_by_member_id`; `created_at`, `confirmed_at` | |

Device (drift): `space_cache(space_id TEXT PK, json TEXT, fetched_at INTEGER)`; `transactions.space_expense_id TEXT NULL` (schema step).

Grants: `sf_core_app` SELECT/INSERT/UPDATE on all; no DELETE except via cascade from `spaces` (soft delete in app).
