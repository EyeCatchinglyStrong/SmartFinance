# Research: Ledger (008)

## R1. List performance
- drift `watch()` query with keyset paging (`WHERE (occurred_at, id) < (?, ?) ORDER BY occurred_at DESC, id DESC LIMIT 100`), day groups computed in SQL with the Tehran offset (`date((occurred_at/1000) + 12600, 'unixepoch')`), mapped to Jalali in Dart per group header only. `ListView.builder` with `SliverList` + sticky headers (`flutter_sticky_header` not needed; custom `SliverPersistentHeader`), `itemExtent` fixed per row type for cheap layout. `RepaintBoundary` per row.
- Totals: a separate aggregate query on the same filter (`SUM(CASE …)`), with split expansion via `LEFT JOIN transaction_splits` when a category filter is active.

## R2. Local search
- SQLite FTS5 is available in SQLCipher builds; an FTS5 table `ledger_fts(merchant_text, note, reference_code, category_labels)` is maintained by triggers on `transactions`. Normalization is applied before insert and to the query (shared normalizer from 006 `merchant_key` utilities, without stripping digits). Amount search: digits-only query → `amount_minor` match in Rial or ×10 Toman.
- **Data-model note**: `ledger_fts` is a derived index table, documented as an addition to data-model §2 (owner 008, rebuildable, not synced).

## R3. NL search application
- Map `LedgerFilter` → the same internal `LedgerQuery` object that M06 produces. Merchant matches → `merchant_key IN (…)`; categories → root/leaf expansion; Jalali → UTC range via the 004 formatter; `text_terms` → FTS `MATCH`. "Sentence-like" heuristic: ≥ 3 tokens or a match on the time/amount lexicon (`ماه، هفته، امروز، دیروز، امسال، هزار، میلیون، تومان، ریال، بالای، زیر`).

## R4. Split editor state
- An immutable `SplitDraft(parentMinor, rows: [SplitRowDraft(categoryId, isBusiness, note, amountMinor)])` in a Riverpod `Notifier`. `remainder = parent - sum(rows)`, computed with `int`. Equal split uses the Dart port of 001 `Allocate` (same vectors in `testdata/money-allocate-vectors.json`, added here, shared with Go).

## R5. Undo & trash
- Undo = the inverse operation recorded by `corrections.dart`/delete (restore `deleted_at = NULL`, re-link the pair). Trash query: `deleted_at IS NOT NULL ORDER BY deleted_at DESC`; days left = 30 − floor((now − deleted_at)/1 day).

## R8. FTS5 trigger synchronization
- SQLite FTS5 table `ledger_fts` is synchronized via triggers on the `transactions` table:
  - `AFTER INSERT`: populates normalized `merchant_name`, `note`, `reference_code`, and `category_labels` when `deleted_at IS NULL`.
  - `AFTER UPDATE`: deletes old entry by `rowid` and re-inserts updated values if `deleted_at IS NULL`; soft-deleted rows remain absent from FTS.
  - `AFTER DELETE`: deletes matching entry by `rowid`.
  - Rebuilding: on taxonomy update or database upgrade, a full re-index runs via `INSERT INTO ledger_fts(ledger_fts) VALUES('rebuild')`.

