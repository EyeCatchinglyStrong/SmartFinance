# Research: Dashboard (011)

- **R1 Composition**: S02 is a `CustomScrollView` of independent slivers, each watching one provider (`netWorthProvider`, `monthSpendProvider`, `reviewBannerProvider`, recent `ledgerProvider(limit:5)`), so one slice updating doesn't rebuild the others. Each slice has its own loading/empty state.
- **R2 Month window**: Jalali month start/end in Tehran time → UTC range via the 004 formatter; one aggregate SQL query grouped by root category (`substr(category_id, 1, instr(category_id || '.', '.') - 1)`), with splits expanded by `LEFT JOIN transaction_splits`.
- **R3 Percentages**: integer largest-remainder over spend amounts (shared allocate logic from 008 R4) so bars sum to exactly 100.
- **R4 Notifications rendering**: `notifications.kind` → ARB key (`notif_<kind>_title`, `notif_<kind>_body`) with ICU placeholders; amount params are minor-unit strings formatted by 004 `formatMoney` at render time (currency mode respected).
