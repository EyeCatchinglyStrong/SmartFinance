# Quickstart & Validation: Ingestion (006)

```bash
make catalog-validate                  # Go: RE2 + fixtures + scrub-check
make mobile-test                       # Dart: template fixtures parity, scrubber, merchant key, dedupe, matcher, pipeline
```

Run T031 on a fresh Google APIs emulator with `sqlite3` available in the Android shell.
From `apps/mobile`, build the Patrol debug APKs and run the host script with the emulator's serial.

```bash
patrol build android --debug --target integration_test/ingestion_test.dart --dart-define=SYNTHETIC_INBOX=true
python integration_test/sms_capture.py emulator-5554
```

The script sends two synthetic SMS messages with the app process stopped. It
checks that the unlisted sender leaves the native inbox unchanged. For the
allow-listed sender, it waits up to 30 seconds for the background worker and
then uses Patrol to verify the persisted transaction.

1. **Live SMS (US1)**: app killed → `adb emu sms send 3000xxxx "<fixture input>"` → within 30 s the debug ingestion log (gallery) shows `parsed`, and the transaction plus auto-discovered card exist.
2. **Noise (US1 AS2)**: `adb emu sms send 0912xxxxxxx "سلام"` → nothing stored (inbox count unchanged).
3. **Dedupe (US2)**: inject SMS + matching debug notification within 2 min → 1 transaction. Two identical SMS 5 min apart → 2.
4. **Transfer (US3)**: debit card A + credit card B, same amount, 4 min apart → shared `transfer_group_id`.
5. **Backfill (US4)**: `scripts/dev/seed-sms-inbox.sh 300` then grant permission → ≤ 60 s, summary notification.
6. **Bundles (US5)**: `go run ./cmd/api catalog publish --dir catalog/templates` → app start online → `template_bundles.version = 2` active. Serve a tampered bundle via the `make mock-catalog` proxy → rejected, v1 kept.
7. **Soak (SC-002, SC-006)**: `scripts/dev/sms-soak.sh 1000` with random kills → inbox+raw counts equal; mitmproxy capture contains no fixture text.

## Synthetic notification capture

Build from `apps/mobile` and install on a disposable Android emulator.

```bash
flutter build apk --debug --dart-define=SYNTHETIC_NOTIFICATION_CAPTURE=true
```

The notification fixture app must use application ID `ir.smartfinance.notifyhelper`.
Request notification access from SmartFinance so it publishes the current allow-list.
Fixture notifications resolve against the signed Mellat catalog entry and
retain the helper package as their source. Ordinary debug builds and all
profile and release builds reject that package.

Run this focused test from `apps/mobile` with and without the build flag.

```bash
flutter test test/ingestion/synthetic_notification_capture_test.dart
flutter test --dart-define=SYNTHETIC_NOTIFICATION_CAPTURE=true test/ingestion/synthetic_notification_capture_test.dart
```

## SC-005 backfill benchmark

Use a disposable Android emulator with an empty inbox and a fresh app install.
Set ANDROID_SERIAL when multiple devices are connected. From the repository root run

```bash
scripts/dev/seed-sms-inbox.sh 300
cd apps/mobile
patrol test --target integration_test/backfill_test.dart --dart-define=SYNTHETIC_INBOX=true
```

Seed once per clean emulator. The test grants SMS history permission and imports
through the native inbox into the local vault. It excludes permission prompt
time and network sync. Check the SC-005 logs for elapsed microseconds and frame
build durations during the animated progress indicator. Compare with the
device frame budget in profile mode before drawing conclusions about jank.
