# Contracts: Accounts (009)

No REST/gRPC changes. Internal:

| Interface | Consumers |
|---|---|
| `accountsProvider({includeArchived})` (watch) | S07, M08 (008), S02 (011) |
| `hideBalancesProvider` (bool, persisted) | `AmountText` (004), S07, M08, S02 |
| `BinLookup.bankFor(bin6)` | M09 |
| Route `accountEdit` (`/accounts/:id/edit`, `new`, `new?kind=cash`) returns `String? accountId` | M08 (008), S07 |
