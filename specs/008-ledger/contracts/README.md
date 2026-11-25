# Contracts: Ledger (008)

No new REST/gRPC contracts. Consumes `POST /v1/search/interpret` (007, sealed).

## Internal (Dart) interfaces provided

| Interface | Consumers |
|---|---|
| `LedgerQuery {range, directions, accountIds, categoryIds (root or leaf), amountMinMinor, amountMaxMinor, merchantKeys, ftsTerms, includeTransfers}` + `ledgerProvider(LedgerQuery)` (paged) + `ledgerTotalsProvider(LedgerQuery)` | S04, S02 recent list (011), S07 «گردش کارت» (009) |
| `computedBalanceProvider(accountId)` → `{computedMinor, reportedMinor?, reportedAt?}` | M08, S07 (009), S02 (011) |
| Route `txnDetail` `/ledger/:id?mode=split` | S03 (007) split action, S02 rows (011) |
| Route `ledger?account=<id>` (pre-filtered) | S07 «گردش کارت» (009) |
| Route `accountPicker` returns `String? accountId` | S05, S06 |

## Data-model addition

`ledger_fts` (FTS5 virtual table, device only, derived/rebuildable; owner 008) — added to `docs/architecture/data-model.md` §2 by task T003.
