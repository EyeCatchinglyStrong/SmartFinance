# Data Model: 018

## Server `core` (migration `0000NN_core_admin`)

| Table | Columns | Notes |
|---|---|---|
| `admin_credentials` | `user_id uuid PK REFERENCES users`; `email citext UNIQUE NOT NULL`; `password_hash text NOT NULL`; `must_change_password bool`; `totp_seed_enc bytea NOT NULL`; `totp_last_step bigint`; `permissions text[] NOT NULL DEFAULT '{}'` (`catalog_publisher`); `failed_count int`; `locked_until timestamptz`; `created_at`, `updated_at` | `users.role = 'admin'` required (trigger) |
| `template_drafts` | `id uuid PK`; `bank_id text`; `base_template_id text NULL`; `proposal_id uuid NULL`; `yaml text NOT NULL`; `version int NOT NULL`; `last_test jsonb`; `created_by uuid`, `updated_by uuid`; `created_at`, `updated_at`; `published_in int NULL REFERENCES template_bundles` | |
| `template_proposals` | `id uuid PK`; `cluster_id text`; `bank_id text`; `base_template_id text NULL`; `current_pattern text NULL`; `proposed_pattern text`; `proposed_yaml text`; `cluster_devices int`; `provenance jsonb` (INV-6); `status text CHECK IN ('open','drafted','rejected')`; `reject_reason text`; `created_at` | Written by core-worker from `template.proposed` (idempotent via `processed_events`) |
| `template_parse_stats` | `day date`; `bundle_version int`; `template_id text`; `contributor_hmac bytea`; `matched int`; `fallback int` | `PRIMARY KEY (day, template_id, contributor_hmac)`; 90-day retention; read only as aggregates with k ≥ 5 |

## Server `ai` (AI service migration `0005_template_induction`)

| Table | Columns |
|---|---|
| `skeleton_clusters` | `cluster_id PK` (hash of bank and shape key), `bank_id`, `shape_key`, `muted_until`, `attempted_devices`, `leased_until`, `created_at` |
| `template_skeletons` | `id uuid PK`, `cluster_id FK`, `sender_id`, `skeleton_text`, `skeleton_hash`, `contributor_hmac`, `bundle_version`, `created_at`; unique per cluster, contributor, and hash (90-day retention) |
| `template_proposals_ai` | `id PK`, `cluster_id FK`, `proposed_pattern`, `proposed_yaml`, `provenance jsonb`, `status`, `reject_reason`, `created_at`, `closed_at` + `ai.outbox_events` row per proposal; one open proposal per cluster |

Built differently from the plan, and why:

- `skeleton_hash` is not unique on its own. The same skeleton from three devices is exactly what k = 3 counts, so a hash is unique per device.
- `device_count` is not stored. Skeletons expire, and a stored number would not shrink with them.
- Retention is 90 days, not 180. That is what architecture §9.1 and the data-model document say for masked skeletons, and the stricter of the two.
- `bank_id` and `shape_key` are on the cluster only.

## Device (drift schema step)

- `skeleton_queue(hash TEXT PK, bank_id, sender_id, skeleton_text, created_at, sent_at)`.
- `parse_stat_daily(day TEXT, template_id TEXT, matched INTEGER, fallback INTEGER, sent_at INTEGER, PRIMARY KEY(day, template_id))`.
- `app_settings.skeleton_upload_consent` (default `false`).
