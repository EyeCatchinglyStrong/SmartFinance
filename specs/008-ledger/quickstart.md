# Quickstart & Validation: Ledger (008)

```bash
make mobile-test                         # queries, filters matrix, split editor, manual entry, search mapping, goldens
make mobile-e2e TEST=ledger              # patrol: browse/filter, split, delete/undo/trash, manual entry, NL search
```

1. Run the S04 benchmark below to seed 2,000 rows and measure the first page and scroll frame timings (SC-001).
2. Filter matrix in `test/data/local/ledger_queries_test.dart` → 40/40 (SC-002).
3. S05: split 480,000 → 320,000 + 160,000; try 300,000 + 160,000 → save disabled (SC-003).
4. Delete → undo; delete → trash → restore; FakeClock +31 d → purged.
5. S06: cash expense timed by 3 teammates (SC-004); transfer → pair linked, totals unchanged.
6. NL search with the stack running: 007 golden queries → expected rows (SC-005); airplane mode → local fallback; mitmproxy shows only the query (SC-006).

## Device benchmark

From `apps/mobile`, set Gradle project properties
`smartfinanceLedgerBenchmark=true` and
`smartfinanceDashboardTestBuildType=profile`. Use Patrol CLI 4.10.0 to build
the benchmark first and use `aapt dump badging` on
`build/app/outputs/apk/profile/app-profile.apk` to verify the package name is
`ir.smartfinance.smartfinance.ledgerbench`. Then run the benchmark on the
Android device selected by ADB.

```bash
patrol test --target integration_test/ledger_perf_test.dart --profile \
  --device "$ANDROID_SERIAL" --package-name ir.smartfinance.smartfinance.ledgerbench \
  --show-flutter-logs --no-uninstall
```

The benchmark uses a separate package and an in-memory synthetic Drift database.
It times the first matching Ledger row from the Accounts card-history action,
then scrolls across the first page boundary. Capture `S04_FIRST_ROW_US` and
`S04_SCROLL_FRAMES` from the device output.

## Measured

- The [40-case SQLite matrix](../../apps/mobile/test/data/local/ledger_queries_test.dart) covers shared list and aggregate filters. The [seeded Accounts handoff test](../../apps/mobile/test/features/accounts/account_lifecycle_ui_test.dart) asserts the selected account's visible row, transaction count, and spending total through the real routes.
- The focused Ledger, Accounts, persistence, and transaction-detail run passed 290 tests. The S06 run passed 11 tests, including the clean, filled expense, validation, and transfer Calm v2 goldens.
- The full mobile suite passed 942 tests. Ten Dashboard and two privacy goldens failed with the same case names already recorded in the workspace validation notes. The Ledger, Accounts, and transaction suites passed.
- The final focused migration, FTS, filter, and [smart-search](../../apps/mobile/test/features/ledger/nl_search_test.dart) run passed 21 tests on Windows with Dart 3.14.2. The tests cover Toman amounts, interpreted constraints and fallback, and the scrubbed request shape. Live query accuracy and capture against a running core stack require the seeded stack.
- The design token guard passed. A static scan of Ledger, Accounts, and transaction feature code found no floating-point amount conversions or amount division with `/`.
- A separate cold-app launch into S04 on the Galaxy A53 (SM-A536E, Android API 36) took 609.7 ms to show the first row with 2,000 synthetic transactions. This sample includes app initialization and exceeds the 300 ms target.
- The same device rendered the first account-filtered row 106.2 ms after tapping card history in the profile build. The run scrolled past page one and captured 80 frames. Build times were 8.4 ms at p95 and 50.8 ms at maximum. Raster times were 7.7 ms at p95 and 13.7 ms at maximum. The harness passed its p95 threshold. The strict per-frame build target in SC-001 remains open.
- A follow-up profile run on the same device measured cold first row at 238.9 ms and account navigation at 79.3 ms. Across 75 scroll frames, build time was 12.0 ms at p95 and 24.0 ms at maximum, and raster time was 7.3 ms at p95 and 13.3 ms at maximum. The test passed its p95 threshold. The maximum build time still exceeds the strict 16 ms target, and the cause has not been isolated.
- Three-person manual entry timings remain pending.
- Galaxy A53 Patrol follow-up on the isolated `ir.smartfinance.smartfinance.ledgerbench` profile package reached the live stack through an ADB reverse tunnel. `nl_search_test.dart` failed before search because `POST /api/v1/devices/challenge` returned HTTP 404. Golden-query accuracy, offline fallback, and request-capture acceptance remain unverified.
- The initial `manual_entry_test.dart` device run did not complete because its Save tap missed the target. It did not establish the expense, income, or transfer result.
- A retry with viewport waits stalled inside the device test and was stopped. The flow and its offline behavior remain unverified.
