# Data Model: 018

## Server `core` (migration `0000NN_core_admin`)

| Table | Columns | Notes |
|---|---|---|
| `admin_credentials` | `user_id uuid PK REFERENCES users`; `email citext UNIQUE NOT NULL`; `password_hash text NOT NULL`; `must_change_password bool`; `totp_seed_enc bytea NOT NULL`; `totp_last_step bigint`; `permissions text[] NOT NULL DEFAULT '{}'` (`catalog_publisher`); `failed_count int`; `locked_until timestamptz`; `created_at`, `updated_at` | `users.role = 'admin'` required (trigger) |
| `template_drafts` | `id uuid PK`; `bank_id text`; `base_template_id text NULL`; `proposal_id uuid NULL`; `yaml text NOT NULL`; `version int NOT NULL`; `last_test jsonb`; `created_by uuid`, `updated_by uuid`; `created_at`, `updated_at`; `published_in int NULL REFERENCES template_bundles` | |
| `template_proposals` | `id uuid PK`; `cluster_id text`; `bank_id text`; `base_template_id text NULL`; `current_pattern text NULL`; `proposed_pattern text`; `proposed_yaml text`; `cluster_devices int`; `provenance jsonb` (INV-6); `status text CHECK IN ('open','drafted','rejected')`; `reject_reason text`; `created_at` | Written by core-worker from `template.proposed` (idempotent via `processed_events`) |
| `template_parse_stats` | `day date`; `bundle_version int`; `template_id text`; `contributor_hmac bytea`; `matched int`; `fallback int` | `PRIMARY KEY (day, template_id, contributor_hmac)`; 90-day retention; read only as aggregates with k ≥ 5 |

## Server `ai` (AI service migration)

| Table | Columns |
|---|---|
| `template_skeletons` | `id uuid PK`, `bank_id`, `sender_id`, `skeleton_text`, `skeleton_hash UNIQUE`, `shape_key`, `contributor_hmac`, `bundle_version`, `created_at` (180-day retention, pseudonymous per existing AI retention rules) |
| `skeleton_clusters` | `cluster_id PK`, `bank_id`, `shape_key`, `device_count`, `muted_until`, `last_proposal_id` |
| `template_proposals_ai` | `id PK`, `cluster_id`, `proposed_yaml`, `provenance jsonb`, `status`, `created_at` + `ai.outbox_events` row per proposal |

## Device (drift schema step)

- `skeleton_queue(hash TEXT PK, bank_id, sender_id, skeleton_text, created_at, sent_at)`.
- `parse_stat_daily(day TEXT, template_id TEXT, matched INTEGER, fallback INTEGER, sent_at INTEGER, PRIMARY KEY(day, template_id))`.
- `app_settings.skeleton_upload_consent` (default `false`).
