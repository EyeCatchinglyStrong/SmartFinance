# Research: Accounts (009)

- **R1 Luhn & BIN**: pure Dart `luhnValid(String digits)`; BIN map built from the active bundle `banks[].bins` into a `Map<String, String>` (bin6 → bank_id) at bundle activation. Unknown BIN → bank picker from `banks[]`.
- **R2 Sensitive input**: `ReceiptTextField` with `enableSuggestions: false`, `autocorrect: false`, `keyboardType: number`, `enableIMEPersonalizedLearning: false`; the controller is disposed on sheet close; Sentry `beforeBreadcrumb` (001 T090) already drops UI-text breadcrumbs. A widget test asserts that `dispose()` clears the text.
- **R3 Balance rule**: `displayBalance = reported ?? computed`; the label indicates which. Total = Σ over non-archived cards.
- **R4 Archive**: `archived_at` column via drift schema step v2 → v3 (after 008's v2 FTS step), with a migration test.
