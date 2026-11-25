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
