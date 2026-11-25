# Data Model: 003

The authoritative model for this feature, and for all of Sprint 1, lives in [`docs/architecture/data-model.md`](../../docs/architecture/data-model.md), so there is one copy for every feature to reference. The taxonomy lives in [`catalog/taxonomy/v1.yaml`](../../catalog/taxonomy/v1.yaml).

Summary of entities in scope for 003:

| Store | Tables built in Sprint 1 | Planned only (ERD) |
|---|---|---|
| Device | accounts, transactions, transaction_splits, taxonomy_versions, taxonomy_categories, user_categories, rules, raw_messages, template_bundles, merchant_dictionary, pending_classifications, crypto_wallets, crypto_assets, notifications, app_settings | budgets, spaces, space_members, space_expenses, settlements, sync_state |
| `core` | users, devices, audit_log, taxonomy_versions, taxonomy_categories, template_bundles, outbox_events, processed_events | sync replica (accounts, transactions, splits, user_categories, rules with `user_id` + `*_enc`), monthly_rollups, template_proposals, spaces |
| `ai` | dictionary_entries, merchant_embeddings, votes, conflicts, promotion_log, classification_log, skeleton_samples, induction_attempts, processed_events (AI service base) + outbox_events (to add) | — (template induction tables already exist in the AI service) |
| Redis | OTP challenges, refresh tokens, rate limits, idempotency keys, crypto cache | — |

State transitions:

- `transactions.status`: `auto` ⇄ (cloud result raises confidence) → `confirmed` on user edit; `needs_review` → `confirmed` on accept/edit; `deleted_at` set → restorable 30 days → hard purge.
- `raw_messages.parse_status`: `pending` → `parsed` | `fallback` | `ignored` | `failed`; `body` → NULL at `purge_after`.
- `outbox_events.status`: `pending` → `published` | `failed` (retry) → pruned 7 days after publish.
- `template_bundles` (device): downloaded → `verified_at` set → `is_active` (exactly one).
