# Data Model: 015

No new tables. `app_settings` gains `hide_balances_on_start` (`true|false`, default `false`). Existing keys used: `app_lock_enabled`, `app_lock_timeout_s` (now one of 0/30/60/300), `biometric_enabled`, `currency_display`. PIN hash and tokens stay in secure storage (005). Update `docs/architecture/data-model.md` §2.13.
