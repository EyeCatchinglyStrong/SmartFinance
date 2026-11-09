# Contracts: Dashboard (011)

No REST/gRPC changes. Providers consumed: `netWorthProvider` (new here) ← 009 `accountsProvider`, 008 `computedBalanceProvider`, 010 `cryptoTotalProvider`; `monthSpendProvider` (new) ← 008 queries; 007 `reviewBannerProvider`; 008 `ledgerProvider`; 005 `appLockProvider`; 004 `currencyModeProvider`; 009 `hideBalancesProvider`; 003 `NotificationRepository`. Routes: `notifications` (M05), `review`, `txnDetail`, `ledger`, `lock`.

Notification kinds produced in Sprint 1: `review_needed`, `income_received` (006), `template_updated` (006 hook, this feature).
