# Quickstart & Validation: Dashboard (011)

## Android T005 controlled profile run

`apps/mobile/integration_test/dashboard_test.dart` mounts the production `SmartFinanceApp` on `/dashboard` over the real SQLCipher vault and Android capture receiver. Its setup inserts exactly 2,000 deterministic synthetic ledger rows into an empty vault and verifies the production `transactions_recent` index exists. It refuses to seed if any transaction is present. The startup clock covers app mount until both the ready-only Calm net-worth key and persisted startup transaction marker exist; it excludes fixture creation and is a profile-test frame measure, not Android process cold-start time. S02 is the approved Calm v2 dashboard shown in [`s02_dashboard_v2.png`](../../docs/design-system/screens/s02_dashboard_v2.png).

Run only against a newly created AVD named `T005-Disposable-<model-and-api>`. Never use a physical device, personal profile, existing SmartFinance install, or existing vault. Do not uninstall, clear app data, or reset an emulator to prepare it; create a fresh disposable AVD for every run. Before seeding, the test reads only row counts for accounts, transactions, raw messages, crypto wallets/assets and notifications and refuses a nonempty vault. Install pinned Patrol CLI 4.10.0 (`dart pub global activate patrol_cli 4.10.0`) and add its `bin` directory to the current process `PATH`; the run script resolves the command from `PATH` and rejects any other version.

Run the following single PowerShell script from `apps/mobile`. It requires an explicitly selected `emulator-NNNN`, verifies it is a running emulator with the required disposable AVD name and no existing SmartFinance app/install package, then routes every ADB write and Patrol run to that same serial. Any failed preflight stops before a device write.

```powershell
$env:ANDROID_SDK_ROOT = 'D:\android\sdk'
$env:PATH = "E:\flutter\bin;D:\android\sdk\platform-tools;$env:PATH"
$adb = 'D:\android\sdk\platform-tools\adb.exe'
$patrolCommand = Get-Command patrol -ErrorAction Stop
$patrol = $patrolCommand.Source
$patrolVersion = (& $patrol --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $patrolVersion -notmatch 'patrol_cli v4\.10\.0') {
  throw "Expected Patrol CLI 4.10.0, found '$patrolVersion'. No device writes made."
}
$available = & $adb devices -l
if ($LASTEXITCODE -ne 0) { throw 'adb devices -l failed. No device writes made.' }
$available
$serial = Read-Host 'Enter the selected disposable emulator serial (emulator-NNNN)'
if ($serial -notmatch '^emulator-[0-9]+$') { throw 'T005 accepts only an explicit emulator-NNNN serial.' }
$escapedSerial = [regex]::Escape($serial)
if (-not ($available | Where-Object { $_ -match "^\s*$escapedSerial\s+device\s" })) {
  throw "Selected serial $serial is not in adb devices -l in state=device. No device writes made."
}
$qemu = (& $adb -s $serial shell getprop ro.kernel.qemu | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $qemu -ne '1') { throw 'Selected target is not a running Android emulator. No device writes made.' }
$avdLines = & $adb -s $serial emu avd name
if ($LASTEXITCODE -ne 0) { throw 'Could not verify the selected emulator AVD name. No device writes made.' }
$avdName = ($avdLines | Select-Object -First 1).Trim()
if ($avdName -notmatch '^T005-Disposable-.+') { throw "AVD name '$avdName' is not a dedicated T005-Disposable-* AVD. No device writes made." }
$confirmation = Read-Host "Confirm this disposable AVD by typing T005-DISPOSABLE:$avdName"
if ($confirmation -cne "T005-DISPOSABLE:$avdName") { throw 'Disposable AVD confirmation did not match. No device writes made.' }
$packages = & $adb -s $serial shell pm list packages 2>&1
if ($LASTEXITCODE -ne 0 -or $packages -match '(^|\s)(Error|Exception):') {
  throw 'Could not verify installed packages on the selected emulator. No device writes made.'
}
$existingPackages = $packages | Where-Object { $_ -in @('package:ir.smartfinance.smartfinance', 'package:ir.smartfinance.smartfinance.test') }
if ($existingPackages) { throw "SmartFinance package already exists on $serial. Use a fresh disposable AVD; no app data was changed." }
$model = (& $adb -s $serial shell getprop ro.product.model | Out-String).Trim()
$api = (& $adb -s $serial shell getprop ro.build.version.sdk | Out-String).Trim()
$appSha = git rev-parse HEAD
"T005_DEVICE app_sha=$appSha avd=$avdName model=$model android_api=$api serial=$serial fixture=dashboard-2000-v1 patrol=4.12.0 cli=4.10.0"

E:\flutter\bin\flutter.bat pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
E:\flutter\bin\flutter.bat analyze integration_test/dashboard_test.dart
if ($LASTEXITCODE -ne 0) { throw 'Harness analysis failed.' }
E:\flutter\bin\flutter.bat build apk --profile
if ($LASTEXITCODE -ne 0) { throw 'Profile APK build failed.' }
& $adb -s $serial install build\app\outputs\flutter-apk\app-profile.apk
if ($LASTEXITCODE -ne 0) { throw 'Profile APK installation failed.' }
& $adb -s $serial shell pm grant ir.smartfinance.smartfinance android.permission.RECEIVE_SMS
if ($LASTEXITCODE -ne 0) { throw 'Could not grant SMS capture permission on the selected disposable emulator.' }

$env:ORG_GRADLE_PROJECT_smartfinanceDashboardTestBuildType = 'profile'
$runId = [Guid]::NewGuid().ToString('N')
$stdout = Join-Path $env:TEMP "t005-patrol-$runId.stdout.log"
$stderr = Join-Path $env:TEMP "t005-patrol-$runId.stderr.log"
$run = Start-Process -FilePath $patrol `
  -ArgumentList @('test', '--target', 'integration_test/dashboard_test.dart', '--profile', '--device', $serial, '--show-flutter-logs', '--no-uninstall') `
  -WorkingDirectory (Get-Location).Path -NoNewWindow -PassThru `
  -RedirectStandardOutput $stdout -RedirectStandardError $stderr
$sent = $false
while ($true) {
  $run.Refresh()
  $logFiles = @($stdout, $stderr) | Where-Object { Test-Path $_ }
  $ready = $logFiles | ForEach-Object { Get-Content $_ } | Select-String 'T005_SMS_READY sender=(\S+) body="([^"]+)"' | Select-Object -Last 1
  if ($ready) {
    $sender = $ready.Matches[0].Groups[1].Value
    $body = $ready.Matches[0].Groups[2].Value
    $injectStarted = [Diagnostics.Stopwatch]::StartNew()
    & $adb -s $serial emu sms send $sender $body
    if ($LASTEXITCODE -ne 0) { throw "adb -s $serial emu sms send failed: $LASTEXITCODE" }
    $injectCommandMs = $injectStarted.ElapsedMilliseconds
    $injectUtc = [DateTime]::UtcNow.ToString('o')
    "T005_HOST_SMS_INJECTED_AT_UTC=$injectUtc"
    "T005_HOST_SMS_INJECT_COMMAND_MS=$injectCommandMs"
    $sent = $true
    break
  }
  if ($run.HasExited) { break }
  Start-Sleep -Milliseconds 25
}
$run.WaitForExit()
Get-Content $stdout
if (Test-Path $stderr) { Get-Content $stderr }
Remove-Item Env:ORG_GRADLE_PROJECT_smartfinanceDashboardTestBuildType
if (-not $sent) { throw 'Patrol exited before the SMS ready marker; no SMS sample was injected.' }
if ($run.ExitCode -ne 0) { throw "Patrol failed with exit code $($run.ExitCode)." }
```

Before the run, the harness parses the exact synthetic SMS body through the bundled Mellat template and checks its merchant, amount and debit direction. The numeric synthetic sender is included in that bundle and works with the emulator SMS console. The watcher triggers only the generated marker once, avoiding manual copy/paste delay. The test waits for the marker in the actual S02 recent-transaction row, prints `T005_SMS_READY_TO_VISIBLE_MS`, and fails with `T005_SMS_SAMPLE_MISSING` if no row arrives; the ready-to-visible clock starts immediately before the host notification and remains a conservative orchestration-to-visible upper bound. Preserve both Patrol logs and host timing lines together. A run with no marker is a missing sample, never a zero-millisecond result.

### T005 evidence status

- Fixture: `dashboard-2000-v1`; startup records the mount-to-ready-hero-and-persisted-marker duration in Calm v2. SMS uses a unique synthetic marker, the bundled Mellat sender, an actual emulator SMS event, the encrypted native inbox and the app's local ingestion path.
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

### Current verified outcomes (`sprint1/feat/aria-ready-mobile-tasks`)

- **Toolchain**: Windows Flutter 3.50.2 / Dart 3.14.2 (`E:\flutter\bin\flutter.bat`).
- **S02 Calm v2 review dock**: one `chevron_right_rounded` icon lets Flutter mirror the forward chevron in RTL. Widget coverage passes at 375×812 portrait and 812×375 landscape; the RTL review-row test asserts the logical icon.
- **S02 golden matrix**: all six Calm v2 cases (`hidden_balances`, `review_populated`, `review_zero`, at 1.0× and 1.3×) captured at 420×1350 and verified without update mode. The six Receipt v1 populated, zero-review, and stale-crypto snapshots at 420×1320 are known baseline failures and are not currently verified as passing.
- **S02 masking and M05**: the Drift-backed `AmountText` masking test passes. M05 populated and empty Calm v2 goldens at 1.0× and 1.3× and the complete `notifications_sheet_test.dart` pass.
- **Receipt golden baseline**: Receipt v1 goldens are maintained separately from Calm v2. Ten Receipt S02 goldens fail within the 23 total legacy golden failures in the final-fix whole-suite candidate (641 passed); every failure name matches base `6e32a80`, with no new full-suite failures. The Receipt matrix is not fully green until those baseline diffs are resolved or explicitly rebaselined.
- **Native evidence**: Patrol now gates startup on a ready-only Calm hero key plus the persisted startup marker before scrolling to receive the SMS. This gate change has not been run on a native device; Android timing and SMS evidence remain open.
- **Focused commands passed**: `test/features/dashboard/dashboard_golden_test.dart --plain-name "S02 Calm v2"` (6 assertions); `test/features/dashboard/dashboard_page_test.dart` for RTL review row and 375px portrait/landscape; `test/data/local/account_archive_test.dart` (+6, including reopening v2 with existing `archived_at`); `test/features/accounts/bin_lookup_test.dart` (+7); `test/features/dashboard/month_spend_provider_test.dart` (+10); `test/features/dashboard/notifications_sheet_test.dart` (+10); `test/core/settings/hide_balances_provider_test.dart` (+12, including Drift-backed `AmountText` masking).
- **Still pending**: native Android APK/startup and SMS ready-to-visible timings, device TalkBack checks, and the three-person usability study (`011/T005`, `011/T012`). No native-device result is claimed here.

### Historical evidence from `sprint1/feat/aria-sprint1-receipt`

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
