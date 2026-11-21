# Data Model: 008

Uses device tables from [`docs/architecture/data-model.md`](../../docs/architecture/data-model.md). Adds the derived FTS5 table `ledger_fts(rowid = transactions rowid, merchant_text, note, reference_code, category_labels)` maintained by triggers (insert/update/delete), rebuilt on taxonomy version change. No schema change to synced tables.

Draft state (in memory): `TxnEditDraft {accountId, categoryId, userCategoryId, isBusiness, note, splits?}`; `SplitDraft` (research R4); `ManualEntryDraft {direction, amountMinor, accountId, toAccountId?, categoryId?, occurredAt, note}`.
