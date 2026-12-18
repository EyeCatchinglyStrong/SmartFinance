import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/digits.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/observability/crash_reporting.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/features/accounts/account_edit_sheet.dart';
import 'package:smartfinance/features/accounts/accounts_controller.dart';
import 'package:smartfinance/features/accounts/bin_lookup.dart';
import 'package:smartfinance/features/accounts/luhn.dart';

/// Generates a synthetic 16-digit Luhn-valid PAN from a 15-digit prefix.
String _makeSyntheticLuhnPan(String prefix15) {
  assert(prefix15.length == 15);
  for (var check = 0; check <= 9; check++) {
    final candidate = '$prefix15$check';
    if (isValidCardNumber(candidate)) return candidate;
  }
  throw StateError('No Luhn check digit found for $prefix15');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'PAN never leaks to SQLite rows, raw SQLite file bytes, debugPrint, crash reporter, or lingering controller (009/T008)',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('sf_pan_leak_');
      final dbFile = File('${tempDir.path}/vault.sqlite');
      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(() async {
        await db.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final catalog = await tester.runAsync(loadVerifiedBundledCatalog);
      final lookup = BinLookup.fromCatalog(catalog!);

      // Two synthetic 16-digit Luhn-valid PANs (known BIN 610433 + unknown BIN 411111)
      final panKnown = _makeSyntheticLuhnPan('610433770012345');
      final panUnknown = _makeSyntheticLuhnPan('411111880054321');
      final panKnownFormatted =
          '${panKnown.substring(0, 4)}-${panKnown.substring(4, 8)}-${panKnown.substring(8, 12)}-${panKnown.substring(12, 16)}';

      final debugLogs = <String>[];
      final origDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) debugLogs.add(message);
      };
      addTearDown(() {
        debugPrint = origDebugPrint;
      });

      final crashPayloads = <Map<String, Object?>>[];
      final crashReporter = CrashReporter(
        enabled: true,
        environment: 'ci',
        sink: crashPayloads.add,
      );

      final container = ProviderContainer(
        overrides: [
          localVaultOpenerProvider.overrideWithValue(() async => db),
          binLookupProvider.overrideWith((ref) => Stream.value(lookup)),
          catalogBankOptionsProvider.overrideWith(
            (ref) async => defaultBankCatalogOptions,
          ),
          currencySettingsProvider.overrideWithValue(
            MemoryCurrencySettings(CurrencyMode.rial),
          ),
        ],
      );
      addTearDown(container.dispose);

      // 1. Save via AccountEditController directly (persisted columns & controller memory clearing)
      final ctrl = AccountEditController(
        binLookup: lookup,
        persistence: container.read(accountPersistenceProvider),
      );
      ctrl.setCardNumberInput(panUnknown);
      ctrl.selectManualBank('bank-saderat');
      ctrl.setAlias('کارت مصنوعی');
      final savedCtrlId = await ctrl.save();
      expect(savedCtrlId, isNotNull);
      expect(ctrl.digits, isEmpty);
      ctrl.dispose();

      // 2. Save via AccountEditSheet UI with an inspected TextEditingController
      final cardNumberController = TextEditingController();
      addTearDown(cardNumberController.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CalmTheme.light(),
            locale: const Locale('fa'),
            supportedLocales: const [Locale('fa'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAccountEditSheet(
                    context,
                    cardNumberController: cardNumberController,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final panField = find.byKey(const ValueKey('m09-card-number-field'));
      expect(panField, findsOneWidget);
      final textFieldWidget = tester.widget<TextField>(panField);
      expect(textFieldWidget.enableSuggestions, isFalse);
      expect(textFieldWidget.autocorrect, isFalse);
      expect(textFieldWidget.enableIMEPersonalizedLearning, isFalse);
      expect(textFieldWidget.keyboardType, TextInputType.number);

      await tester.enterText(panField, panKnownFormatted);
      await tester.pumpAndSettle();
      expect(find.text('معتبر ✓'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('m09-alias-field')),
        'کارت تست ملت',
      );
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('m09-save-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Sheet closed & disposed -> TextEditingController must be emptied!
      expect(cardNumberController.text, isEmpty);

      // Simulate crash report after card entry
      await crashReporter.captureEvent(
        CrashReportEvent(
          message: 'post_card_save',
          tags: const {'feature': 'ledger'},
          extra: {'pan': panKnown, 'operation': 'upsert_tx'},
          breadcrumbs: [
            CrashBreadcrumb(
              category: 'state',
              type: 'state',
              message: panKnownFormatted,
              data: {'pan': panUnknown, 'state': 'resumed'},
            ),
          ],
        ),
      );

      // Force WAL checkpoint into main sqlite file before scanning bytes
      await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');

      final forbiddenPatterns = [
        panKnown,
        panKnownFormatted,
        toPersianDigits(panKnown),
        panUnknown,
        toPersianDigits(panUnknown),
        panKnown.substring(6, 12), // middle 6 digits
        panUnknown.substring(6, 12),
      ];

      // (a) Verify DB accounts rows contain 0 PAN leaks
      final rows = await db.select(db.accounts).get();
      expect(rows, hasLength(2));
      for (final row in rows) {
        final serialized = row.toString();
        for (final forbidden in forbiddenPatterns) {
          expect(serialized, isNot(contains(forbidden)));
        }
      }

      // (b) Verify raw SQLite file bytes contain 0 PAN leaks (contiguous ASCII & UTF-8)
      final rawBytes = dbFile.readAsBytesSync();
      final rawLatin1 = String.fromCharCodes(rawBytes);
      final rawUtf8 = utf8.decode(rawBytes, allowMalformed: true);
      for (final forbidden in forbiddenPatterns) {
        expect(rawLatin1, isNot(contains(forbidden)));
        expect(rawUtf8, isNot(contains(forbidden)));
      }

      // (c) Verify debugPrint logs contain 0 PAN leaks
      final allLogs = debugLogs.join('\n');
      for (final forbidden in forbiddenPatterns) {
        expect(allLogs, isNot(contains(forbidden)));
      }

      // (d) Verify crash reporter payloads contain 0 PAN leaks
      final allCrash = crashPayloads.toString();
      for (final forbidden in forbiddenPatterns) {
        expect(allCrash, isNot(contains(forbidden)));
      }
    },
  );
}
