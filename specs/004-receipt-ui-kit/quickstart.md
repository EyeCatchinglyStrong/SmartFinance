# Quickstart & Validation: Receipt UI Kit (004)

```bash
make mobile-test                                   # widget tests + formatter vectors + goldens
cd apps/mobile && flutter test --tags golden       # goldens only
flutter run --dart-define=SF_GALLERY=true          # open /_gallery
```

1. **Formatters (US2, SC-003)**: `test/core/format/` passes all `money-format-vectors.json` and `jalali-vectors.json` cases. `scripts/check-design-tokens.sh` and the float-money check report 0.
2. **Kit (US1, SC-001, SC-004)**: every widget in contracts §1 has `test/ui/receipt/<widget>_test.dart` + goldens in `test/ui/receipt/goldens/` at 1.0× and 1.3×. Coverage of `lib/ui/receipt/` ≥ 85 % (`make mobile-coverage`).
3. **S04 reconstruction (SC-002)**: `test/ui/receipt/reconstruction/s04_test.dart` golden next to `docs/design-system/screens/s04_ledger_history.png`. The designer approves visual equivalence in the PR.
4. **Shell (US3)**: launch the app, tap the 4 tabs (active inverse print, scroll kept), Budget shows the placeholder, Android back from Ledger → Dashboard.
5. **Gallery (US4)**: debug build shows `/_gallery`; `flutter build apk --release` without the define has no gallery route (test `gallery_gate_test.dart`).
6. **Design additions (US5, SC-006)**: `SCREEN_CATALOG.md` "Components & States" table lists c01–c05 as APPROVED before the state widgets merge.

## Measured

- **Measured at commit**: `3c0e81bb6b94df42adb708b1237fef2583e3fe4b` (`sprint1/feat/aria-sprint1-receipt`)
- **Toolchain**: `Flutter 3.50.2` (`stable`, framework `7ba05ddf9b`), `Dart 3.14.2`, `DevTools 2.61.0` (Windows)
- **§1 Formatters & Token Guard**:
  - `flutter test test/core/format test/core/l10n`: **passed** (`+22: All tests passed!`).
  - `flutter test test/core/settings/currency_mode_provider_test.dart`: **passed** (`+3: All tests passed!`).
  - `bash scripts/check-design-tokens.sh`: **passed** (exit `0`, `design token guard: no violations outside apps/mobile/lib/core/theme/`).
  - Float-money check (`double`/`float`/`num` scan across `apps/mobile/lib/core/format/`, `apps/mobile/lib/ui/receipt/text/amount_text.dart`, `apps/mobile/lib/ui/receipt/input/amount_field.dart`): **0 matches**. Across `apps/mobile/lib/ui/receipt/`, `double` is used only for UI geometry/paint/animation parameters.
- **§2 Kit, Static Analysis & Coverage**:
  - Note: root `Makefile` defines `mobile-lint` and `mobile-coverage` (no `mobile-test` target; widget and golden suites run directly via `flutter test`).
  - `flutter test test/ui/receipt`: **passed** (`+214: All tests passed!`, covering widget/unit tests and all 100 kit + S04 golden assertions across `1.0×` and `1.3×` scales: 98 PNGs in `apps/mobile/test/ui/receipt/goldens/ci/` + 2 PNGs in `apps/mobile/test/ui/receipt/reconstruction/goldens/ci/`).
  - `flutter analyze`: **passed** (`No issues found!`, `31.7s`).
  - `make mobile-coverage FLUTTER=E:/flutter/bin/flutter.bat FLUTTER_TEST_ARGS="--exclude-tags golden"`: **passed** (`+250: All tests passed!`, `mobile coverage (lib/ui/receipt/** + lib/core/format/**): 2683/2885 (93.00%) [required >= 85.00%]`, `mobile coverage gate PASSED`; `apps/mobile/coverage/` removed after run).
  - Full-repo `flutter test --tags golden` note: `101` passed (all `100` `test/ui/receipt/**` goldens + `1` `test/features/accounts/accounts_golden_test.dart` golden); `4` feature-`011` goldens in `apps/mobile/test/features/dashboard/dashboard_golden_test.dart` failed (`0.09%`–`0.15%` pixel diff, outside `004` kit scope; transient `failures/` cleaned up).
- **§3 S04 Reconstruction**:
  - `flutter test test/ui/receipt/reconstruction/s04_test.dart`: **passed** (`+4: All tests passed!`).
  - Golden outputs for side-by-side designer review against [`docs/design-system/screens/s04_ledger_history.png`](../../docs/design-system/screens/s04_ledger_history.png):
    - `apps/mobile/test/ui/receipt/reconstruction/goldens/ci/s04_ledger_history_scale_1_0.png`
    - `apps/mobile/test/ui/receipt/reconstruction/goldens/ci/s04_ledger_history_scale_1_3.png`
- **§4 App Shell & Routes**:
  - `flutter test test/app/shell_test.dart test/app/routes_test.dart`: **passed** (`+13: All tests passed!`), covering 4-tab switching, `c05` Budget placeholder (`SF-BUDGET-V1`), indexed branch stack and scroll-offset preservation at `1.3×`, `/ledger/:id` deep-link Back behavior, Android Back (`non-Dashboard root -> Dashboard -> SystemNavigator.pop`), and all non-gallery contract routes.
- **§5 Component Gallery Gate**:
  - `flutter test --dart-define=SF_GALLERY=true test/app/gallery_gate_test.dart`: **passed** (`+4: All tests passed!`), verifying `/_gallery` mounts `ReceiptGalleryPage`, isolates preview `1.0×`/`1.3×` scale and Rial/Toman currency switching, and demonstrates `c01` / `c04` interactive actions.
  - `flutter test test/app/gallery_gate_test.dart`: **passed** (`+2: All tests passed!`), verifying `/_gallery` is unregistered (`namedLocation('gallery')` throws, route match is empty, and `ReceiptGalleryPage` does not mount) when `SF_GALLERY` is omitted.
- **§6 Design Additions (`c01`–`c05`)**:
  - Verified in [`docs/design-system/SCREEN_CATALOG.md`](../../docs/design-system/SCREEN_CATALOG.md): `c01`–`c05` are all `**APPROVED**` by `Mohammad Yavari (Human Designer)` on `2026-11-10` with local `.png` and `.html` assets under `docs/design-system/screens/`; `S04` is `**APPROVED**` by `Mohammad Yavari (Human Designer)` on `2026-10-31`.

### Receipt acceptance follow-up

- The focused mobile run passed the section-header, surface, modal, badge, and Budget checks. This includes the Receipt v1 goldens at 1.0× and 1.3× for T013, T023, and T030, plus the Calm v2 Budget route.
- The Receipt bank-card snapshots use the original 36 dp monogram. Calm uses 38 dp and has a separate geometry test. The Calm Accounts and badge snapshots exercise the current subtotal, carousel indicators and rounded notification action.

### Open Items (Tracked by Owning Task ID)

- **`004/T010`**: `CurrencySettings` in `apps/mobile/lib/core/settings/currency_mode_provider.dart` currently uses `SecureCurrencySettings` (`FlutterSecureStorage`) and has not yet been handed off to the `003` `SettingsRepository` (`currency_display` key).
- **`004/T018`**: `CategoryBadge`, `ConfidenceMeter`, and `CountBadge` are not yet implemented or exported in `apps/mobile/lib/ui/receipt/receipt.dart` or `/_gallery` (synthetic placeholder badges remain in use).
- **`004/T025`**: Designer visual equivalence signoff in the PR comparing `s04_ledger_history_scale_{1_0,1_3}.png` against `docs/design-system/screens/s04_ledger_history.png`.
- **`004/T037`**: `.github/workflows/ci.yml` does not yet define the `002` `mobile` CI job or upload the `goldens-diff` artifact and designer review summary on `test/**/goldens/**` changes.
- **`004/T040`**: Physical/emulator Android app launch (4-tab navigation, scroll, and hardware Back) and `flutter build apk --release` verification were not executed in this environment; keep `004/T040` open in `specs/004-receipt-ui-kit/tasks.md` until those checks and the upstream open items above land.
