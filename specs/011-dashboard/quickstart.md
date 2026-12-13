# Quickstart & Validation: Dashboard (011)

## Android T005 controlled profile run

`apps/mobile/integration_test/dashboard_test.dart` mounts the production `SmartFinanceApp` on `/dashboard` over the real SQLCipher vault and Android capture receiver. Its setup inserts exactly 2,000 deterministic synthetic ledger rows into an empty vault and verifies the production `transactions_recent` index exists. It refuses to seed if any transaction is present. The startup clock covers app mount through the first populated S02 balance frame; it excludes fixture creation and is a profile-test frame measure, not Android process cold-start time. S02 is the approved Calm v2 dashboard shown in [`s02_dashboard_v2.png`](../../docs/design-system/screens/s02_dashboard_v2.png).

Run only against a new, disposable Android emulator/user profile. Never point this at a personal device, an existing SmartFinance install, or a vault with data. Do not clear app data to prepare a device. Recreate a disposable AVD instead. Before seeding, the test checks row counts for accounts, transactions, raw messages, crypto wallets/assets and notifications, without selecting their contents, and refuses a nonempty vault.

From `apps/mobile` in PowerShell, with the emulator booted and `adb devices` showing its serial:

```powershell
$env:ANDROID_SDK_ROOT = 'D:\android\sdk'
$env:PATH = "E:\flutter\bin;D:\android\sdk\platform-tools;$env:PATH"
adb devices
E:\flutter\bin\flutter.bat pub get
E:\flutter\bin\flutter.bat analyze integration_test/dashboard_test.dart
E:\flutter\bin\flutter.bat build apk --profile
adb install build\app\outputs\flutter-apk\app-profile.apk
adb shell pm grant ir.smartfinance.smartfinance android.permission.RECEIVE_SMS
```

Use this host watcher to trigger the actual emulator SMS as soon as the test emits its synthetic fixture. Set `$serial` to the emulator shown by `adb devices`:

```powershell
$env:ORG_GRADLE_PROJECT_smartfinanceDashboardTestBuildType = 'profile'
$serial = '<emulator-serial>'
$appSha = git rev-parse HEAD
$model = & 'D:\android\sdk\platform-tools\adb.exe' -s $serial shell getprop ro.product.model
$api = & 'D:\android\sdk\platform-tools\adb.exe' -s $serial shell getprop ro.build.version.sdk
"T005_DEVICE app_sha=$appSha model=$model android_api=$api serial=$serial fixture=dashboard-2000-v1 patrol=4.12.0 cli=4.10.0"
$patrol = 'C:\Users\NooraGP\AppData\Local\Temp\smartfinance-patrol-01a26f34\bin\patrol.bat'
$adb = 'D:\android\sdk\platform-tools\adb.exe'
$stdout = Join-Path $env:TEMP 't005-patrol.stdout.log'
$stderr = Join-Path $env:TEMP 't005-patrol.stderr.log'
Remove-Item $stdout, $stderr -ErrorAction SilentlyContinue
$run = Start-Process -FilePath $patrol `
  -ArgumentList @('test', '--target', 'integration_test/dashboard_test.dart', '--profile', '--device', $serial) `
  -WorkingDirectory (Get-Location).Path -NoNewWindow -PassThru `
  -RedirectStandardOutput $stdout -RedirectStandardError $stderr
$sent = $false
while ($true) {
  $run.Refresh()
  if (Test-Path $stdout) {
    $ready = Get-Content $stdout | Select-String 'T005_SMS_READY sender=(\S+) body="([^"]+)"' | Select-Object -Last 1
    if ($ready) {
      $sender = $ready.Matches[0].Groups[1].Value
      $body = $ready.Matches[0].Groups[2].Value
      $injectStarted = [Diagnostics.Stopwatch]::StartNew()
      & $adb -s $serial emu sms send $sender $body
      if ($LASTEXITCODE -ne 0) { throw "adb emu sms send failed: $LASTEXITCODE" }
      $injectCommandMs = $injectStarted.ElapsedMilliseconds
      $injectUtc = [DateTime]::UtcNow.ToString('o')
      "T005_HOST_SMS_INJECTED_AT_UTC=$injectUtc"
      "T005_HOST_SMS_INJECT_COMMAND_MS=$injectCommandMs"
      $sent = $true
      break
    }
  }
  if ($run.HasExited) { break }
  Start-Sleep -Milliseconds 25
}
$run.WaitForExit()
Get-Content $stdout
if (Test-Path $stderr) { Get-Content $stderr }
if (-not $sent) { throw 'Patrol exited before the SMS ready marker; no SMS sample was injected.' }
if ($run.ExitCode -ne 0) { throw "Patrol failed with exit code $($run.ExitCode)." }
Remove-Item Env:ORG_GRADLE_PROJECT_smartfinanceDashboardTestBuildType
```

Before the run, the harness parses the exact synthetic SMS body through the bundled Mellat template and checks its merchant, amount and debit direction. The numeric synthetic sender is included in that bundle and works with the emulator SMS console. The watcher triggers only the generated marker once, avoiding manual copy/paste delay. The test waits for the marker in the actual S02 recent-transaction row, prints `T005_SMS_READY_TO_VISIBLE_MS`, and fails with `T005_SMS_SAMPLE_MISSING` if no row arrives; the ready-to-visible clock starts immediately before the host notification and remains a conservative orchestration-to-visible upper bound. Preserve both Patrol logs and host timing lines together. A run with no marker is a missing sample, never a zero-millisecond result.

### T005 evidence status

- Fixture: `dashboard-2000-v1`; startup records the mount-to-populated-S02-frame duration in Calm v2. SMS uses a unique synthetic marker, the bundled Mellat sender, an actual emulator SMS event, the encrypted native inbox and the app's local ingestion path.
- Required device record: app Git SHA, AVD model/device profile, Android API level, emulator serial, Patrol package `4.12.0` / CLI `4.10.0`, startup milliseconds, SMS ready-to-visible upper-bound milliseconds, and host injection command duration.
- Current measured status: **pending Android evidence**. No connected ADB device was available for this run, so no duration or pass is claimed; FR-020/SC-002 remain unchecked until the controlled device run produces both samples under their thresholds.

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
