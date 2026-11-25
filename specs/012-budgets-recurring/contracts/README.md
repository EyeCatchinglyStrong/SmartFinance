# Contracts: Budgets & Recurring (012)

No REST/gRPC changes (device only). Internal:

| Interface | Consumers |
|---|---|
| `budgetMonthProvider(periodYm)` → `BudgetMonth{totalSpent, totalLimit, rows[]}` | S10, S02 (011 category spend may link here) |
| `BudgetRepository` (`activeFor(periodYm)`, `setLimit`, `remove`) | c09 editor, 016 sync |
| `BudgetAlertEvaluator.onLedgerWrite(Set<String> txnIds)` | 006 ingestion, 008 manual/edit, 007 re-classification |
| `recurringSeriesProvider` | c10 slip, 014 analytics (optional) |
| Route `/budget?category=<id>` | M05 «مشاهده بودجه», Android notification tap |
