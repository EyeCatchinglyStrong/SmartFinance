# Data Model: 012

Device tables (drift, SQLCipher), one schema step. Amends `features-and-scope.md` §5.3 `budgets` (research R7). Update `docs/architecture/data-model.md` §2 and the device ERD.

| Table | Columns | Constraints / notes |
|---|---|---|
| `budgets` | `id TEXT PK` (UUIDv7); `category_id TEXT NULL FK taxonomy_categories`; `user_category_id TEXT NULL FK user_categories`; `limit_amount_minor INTEGER NOT NULL` (> 0, Rials); `currency TEXT NOT NULL DEFAULT 'IRR'`; `effective_from_ym INTEGER NOT NULL` (Jalali `yyyymm`, e.g. 140307); `removed_from_ym INTEGER NULL`; `version`, `created_at`, `updated_at`, `deleted_at` | Exactly one of `category_id`/`user_category_id`; `UNIQUE(category_id, user_category_id, effective_from_ym)`; sync-ready for 016 |
| `budget_alert_log` | `id TEXT PK`; `budget_id TEXT FK budgets`; `period_ym INTEGER`; `threshold_bp INTEGER` (8000 / 10000); `spent_minor INTEGER`; `fired_at INTEGER` | `UNIQUE(budget_id, period_ym, threshold_bp)`; never synced |
| `recurring_series` | `id TEXT PK`; `merchant_key TEXT NOT NULL`; `cadence TEXT CHECK IN ('weekly','monthly','yearly')`; `typical_amount_minor INTEGER`; `last_seen_at INTEGER`; `next_expected_at INTEGER`; `occurrences INTEGER`; `state TEXT CHECK IN ('suggested','confirmed','dismissed','missed')`; `dismissed_amount_minor INTEGER NULL`; `updated_at INTEGER` | `UNIQUE(merchant_key, cadence)` |

`app_settings` new key `budget_alerts_enabled`. M05 `budget_threshold` params: `{category_id, threshold_bp, spent_minor, limit_minor}`.
