# Quickstart & Validation: Dashboard (011)

```bash
make mobile-test            # 20-case figures matrix, percentages, notifications rendering, goldens
make mobile-e2e TEST=dashboard
```
1. Seed (accounts, crypto fake prices, 3 months of txns, 3 reviews) → S02 numbers match `test/fixtures/dashboard_expected.json` (SC-001).
2. Toggle ریال/تومان and hide balances → all amounts update.
3. Inject an SMS via adb with S02 open → recent list and totals update within 1 s (SC-002).
4. Bell → M05 lists review/income/template items → badge clears → «پاک کردن همه».
5. Lock button with the lock on → M04; off → PIN setup.

## Measured

- **Task**: `011/T011` on branch `sprint1/feat/aria-sprint1-receipt` (checkbox remains `[ ]` in `specs/011-dashboard/tasks.md` until unavailable `S02`/`M05` states land).
- **Toolchain**: `Flutter 3.50.2` / `Dart 3.14.2` (`E:\flutter\bin\flutter.bat`).
- **Verified Commands**:
  - `E:\flutter\bin\flutter.bat test --tags golden test/features/dashboard test/features/accounts` → **passed** (`+15: All tests passed!`, including all `10` `dashboard_golden_test.dart` assertions).
  - `E:\flutter\bin\flutter.bat test test/features/dashboard test/features/accounts` → **passed** (`+102: All tests passed!`).
  - `E:\flutter\bin\flutter.bat analyze` → **passed** (`No issues found!`, `2.7s`).
  - `D:\Git\bin\bash.exe scripts/check-design-tokens.sh` → **passed** (exit `0`, `design token guard: no violations outside apps/mobile/lib/core/theme/`).
- **FR-021 Golden Matrix (`420` logical px, `devicePixelRatio: 2.0`, `1.0×` & `1.3×`)**:
  - `S02 populated (with review)`: **captured & passing** (`apps/mobile/test/features/dashboard/goldens/ci/dashboard_populated_scale_{1_0,1_3}.png`, `420×1320`; regenerated for the `'هوش‌مالی'` → `'حسابچی'` header rename from commit `d3a0f7d`).
  - `S02 zero review`: **captured & passing** (`apps/mobile/test/features/dashboard/goldens/ci/dashboard_zero_review_scale_{1_0,1_3}.png`, `420×1320`; regenerated for `'حسابچی'` header rename).
  - `S02 stale crypto`: **captured & passing** (`apps/mobile/test/features/dashboard/goldens/ci/dashboard_stale_crypto_scale_{1_0,1_3}.png`, `420×1320`; `CryptoSnapshot.available(..., freshness: DataFreshness.stale)` in `dashboardCryptoProvider`, rendering `'داده قدیمی است'` in `_NetWorthCard`).
  - `S02 confirmed empty`: **captured & passing** (`apps/mobile/test/features/dashboard/goldens/ci/dashboard_empty_permission_denied_scale_{1_0,1_3}.png` and `dashboard_empty_permission_granted_scale_{1_0,1_3}.png`, `420×844`; `EmptySlip.dashboard`).
  - `S02 hidden balances`: **unavailable** — awaiting `hideBalancesProvider` (`009/T003`) and `011/T003` wiring.
  - `M05 notifications (items, empty)`: **unavailable** — `notification_renderer.dart` (`011/T008`) landed, awaiting `notifications_sheet.dart` and `m05_notifications_modal.png` goldens (`011/T009`).
  - **Visual inspection vs [`docs/design-system/screens/s02_dashboard.png`](../../docs/design-system/screens/s02_dashboard.png)**: Matches the RTL receipt card stack, yellow net-worth bar, dashed blue review banner with tilted `ReceiptStamp`, 4-segment spending tape, `LedgerRow` recent items, barcode footer, and `ReceiptTapeNav`. At `1.3×` (`420×1320`), `SingleChildScrollView` scrolls the bottom barcode/footer slightly past the viewport with zero layout overflow; intentional unimplemented differences are the disabled lock/bell/menu header placeholders (`011/T004`) and omitted budget line (`FR-005`).
- **`390×844` Interaction Check (`1.0×` & `1.3×`)**:
  - `apps/mobile/test/features/dashboard/dashboard_page_test.dart` (`narrow Dashboard handles long merchant and int64 values` at `1.3×`, plus `narrow 390x844 Dashboard interactions work at 1.0x and 1.3x` at `1.0×` and `1.3×`): verified currency toggle (`ریال`/`تومان`), `dashboard-accounts` → `/accounts` → pop, `dashboard-review` → `/dashboard/review` → pop, `dashboard-view-ledger` → `/ledger` → `receipt-tab-dashboard`, and `dashboard-crypto` → `/crypto` with zero exceptions on S02, `/accounts`, `/dashboard/review`, and `/crypto` at both scales. Navigating into `/ledger` at `390×844` surfaces a pre-existing `RenderFlex` overflow inside `008` `LedgerScreen`'s header row across both `1.0×` (`38 pixels`) and `1.3×` after merging `origin/main` filter/trash header actions (outside `011` scope; asserted explicitly in the test).
- **Shared Receipt Kit Audit (`DashboardPage` & `DashboardSpendingSection`)**:
  - **Shared kit widgets in use**: `EmptySlip.dashboard` (`011/T006`), `AmountText`, `ReceiptStamp`, `LedgerRow` (wrapping `LeaderRow` + `AmountText`), plus `CurrencyMode` / `currencyModeProvider` / `formatTime` / `toPersianDigits` / `ReceiptTokens`.
  - **Pre-existing custom pieces (mapped to owning tasks)**:
    - `_DashboardHeader`, `_PendingHeaderAction`, `_CurrencyChoice` → `ReceiptTopBar` + `SegmentedToggle` (`011/T004`).
    - `_NetWorthCard` container, `_LeaderLine`/`_DottedLinePainter`, inline `'داده قدیمی است'` text, `_RecentActivity` container, `_ReceiptBarcode`, `_countStamp`, custom category badge box → `ReceiptSlip`, `LeaderRow`, `StaleBanner`, `CountBadge`, `CategoryBadge` (`011/T003`, `004/T018`).
    - `_ReviewBanner` `_DashedBorderPainter` + raw `ElevatedButton`, and `_RecentActivity` raw `OutlinedButton` → `ReceiptSlip` / `ReceiptButton` (`011/T007`, `011/T003`).
    - `DashboardSpendingSection` custom card, segmented bar, legend, and message container → (`011/T003`).
