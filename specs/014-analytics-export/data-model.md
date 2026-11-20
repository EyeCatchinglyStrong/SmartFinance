# Data Model: 014

No new tables. Export formats:

- **XLSX** sheet «تراکنش‌ها»: `تاریخ (شمسی)`, `زمان (ISO)`, `مبلغ (ریال)` (int), `مبلغ (تومان)` (display text), `جهت`, `شناسه دسته`, `دسته`, `پذیرنده`, `حساب`, `چهار رقم آخر`, `یادداشت`, `کد پیگیری`, `وضعیت`. Sheet «تفکیک‌ها»: `شناسه تراکنش`, `شناسه دسته`, `دسته`, `مبلغ (ریال)`, `تجاری`.
- **backup.json**: `{schema_version: 1, exported_at, app_version, tables: {accounts:[], transactions:[], transaction_splits:[], user_categories:[], rules:[], budgets:[], crypto_wallets:[]}}`; money fields as integer strings.
- **Allow-list** of exported tables is the list above; `raw_messages`, `pending_classifications`, `notifications`, `app_settings`, `space_cache`, `ledger_fts` are excluded.
