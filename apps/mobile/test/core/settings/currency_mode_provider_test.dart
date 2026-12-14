import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/ui/receipt/text/amount_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('memory settings persist the selected display mode', () async {
    final settings = MemoryCurrencySettings();
    expect(await settings.read(), CurrencyMode.rial);
    await settings.write(CurrencyMode.toman);
    expect(await settings.read(), CurrencyMode.toman);
  });

  test('publishes only after a serialized write succeeds', () async {
    final settings = _DelayedSettings();
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    final first = container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.toman);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.rial);
    final second = container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.rial);
    settings.writes[0].complete();
    await first;
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    settings.readResult.complete(CurrencyMode.rial);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    await Future<void>.delayed(Duration.zero);
    settings.writes[1].completeError(StateError('synthetic write failure'));
    await expectLater(second, throwsStateError);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
  });

  test('restores persisted mode after provider invalidation', () async {
    final settings = MemoryCurrencySettings();
    final container = ProviderContainer(
      overrides: [currencySettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(currencyModeProvider, (_, _) {});
    await container
        .read(currencyModeProvider.notifier)
        .setMode(CurrencyMode.toman);
    container.invalidate(currencyModeProvider);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(currencyModeProvider), CurrencyMode.toman);
    subscription.close();
  });

  group('Drift currency persistence', () {
    Future<AppDatabase> openInMemoryDb() async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      return db;
    }

    Future<String?> readRawCurrencySetting(AppDatabase db) async {
      final row = await (db.select(
        db.appSettings,
      )..where((row) => row.key.equals('currency_display'))).getSingleOrNull();
      return row?.value;
    }

    ProviderContainer createAndroidContainer(Future<AppDatabase> Function() db) {
      final container = ProviderContainer(
        overrides: [
          currencySupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) => db()),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('SettingsRepository readCurrencyDisplay distinguishes absent from explicit values', () async {
      final db = await openInMemoryDb();
      final repo = SettingsRepository(db);

      expect(await repo.readCurrencyDisplay(), isNull);
      expect(await repo.currencyDisplay(), CurrencyDisplay.toman);

      await repo.setCurrencyDisplay(CurrencyDisplay.rial);
      expect(await repo.readCurrencyDisplay(), CurrencyDisplay.rial);
      expect(await repo.currencyDisplay(), CurrencyDisplay.rial);

      await repo.setCurrencyDisplay(CurrencyDisplay.toman);
      expect(await repo.readCurrencyDisplay(), CurrencyDisplay.toman);
      expect(await repo.currencyDisplay(), CurrencyDisplay.toman);
    });

    test('missing settings default to Rial', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final db = await openInMemoryDb();
      final container = createAndroidContainer(() async => db);

      final subscription = container.listen(currencyModeProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(currencyModeProvider.notifier).settle();

      expect(container.read(currencyModeProvider), CurrencyMode.rial);
      expect(await readRawCurrencySetting(db), isNull);
      expect(
        await SettingsRepository(db).currencyDisplay(),
        CurrencyDisplay.toman,
      );
    });

    test('legacy explicit Toman is imported only for an absent Drift key', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});
      final db = await openInMemoryDb();
      final container = createAndroidContainer(() async => db);

      final subscription = container.listen(currencyModeProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(currencyModeProvider.notifier).settle();

      expect(container.read(currencyModeProvider), CurrencyMode.toman);
      expect(await readRawCurrencySetting(db), 'toman');
    });

    test('explicit Drift Rial wins over legacy Toman', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});
      final db = await openInMemoryDb();
      await SettingsRepository(db).setCurrencyDisplay(CurrencyDisplay.rial);
      final container = createAndroidContainer(() async => db);

      final subscription = container.listen(currencyModeProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(currencyModeProvider.notifier).settle();

      expect(container.read(currencyModeProvider), CurrencyMode.rial);
      expect(await readRawCurrencySetting(db), 'rial');
    });

    test('two fast writes persist the final selection after remount', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});
      final db = await openInMemoryDb();
      final dbGate = Completer<AppDatabase>();

      final firstContainer = ProviderContainer(
        overrides: [
          currencySupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) => dbGate.future),
        ],
      );
      final firstSub = firstContainer.listen(currencyModeProvider, (_, _) {});
      final firstWrite = firstContainer
          .read(currencyModeProvider.notifier)
          .setMode(CurrencyMode.toman);
      final secondWrite = firstContainer
          .read(currencyModeProvider.notifier)
          .setMode(CurrencyMode.rial);
      dbGate.complete(db);
      await Future.wait([firstWrite, secondWrite]);
      await firstContainer.read(currencyModeProvider.notifier).settle();
      expect(firstContainer.read(currencyModeProvider), CurrencyMode.rial);
      expect(await readRawCurrencySetting(db), 'rial');
      firstSub.close();
      firstContainer.dispose();

      final remounted = createAndroidContainer(() async => db);
      final remountSub = remounted.listen(currencyModeProvider, (_, _) {});
      addTearDown(remountSub.close);
      await remounted.read(currencyModeProvider.notifier).settle();

      expect(remounted.read(currencyModeProvider), CurrencyMode.rial);
      expect(await readRawCurrencySetting(db), 'rial');
    });

    test('handles database read and write errors without resetting an explicit preference', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});

      // 1. DB open failure during initial load keeps explicit legacy Toman.
      final brokenOpenContainer = createAndroidContainer(
        () => Future<AppDatabase>.error(StateError('db unavailable')),
      );
      final brokenSub = brokenOpenContainer.listen(
        currencyModeProvider,
        (_, _) {},
      );
      addTearDown(brokenSub.close);
      await brokenOpenContainer.read(currencyModeProvider.notifier).settle();
      expect(brokenOpenContainer.read(currencyModeProvider), CurrencyMode.toman);

      // 2. DB closed before write: setMode fails without resetting state,
      //    and reading afterwards still preserves the explicit preference.
      final db = await openInMemoryDb();
      final container = createAndroidContainer(() async => db);
      final sub = container.listen(currencyModeProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(currencyModeProvider.notifier).settle();
      expect(container.read(currencyModeProvider), CurrencyMode.toman);

      await db.close();
      await expectLater(
        container.read(currencyModeProvider.notifier).setMode(CurrencyMode.rial),
        throwsA(anything),
      );
      expect(container.read(currencyModeProvider), CurrencyMode.toman);

      container.invalidate(currencyModeProvider);
      await container.read(currencyModeProvider.notifier).settle();
      expect(container.read(currencyModeProvider), CurrencyMode.toman);
    });

    test('marks migration complete only after persisting imported value', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});
      var shouldFailOpen = true;
      final db = await openInMemoryDb();

      final settings = DriftCurrencySettings(
        openDatabase: () async {
          if (shouldFailOpen) {
            throw StateError('transient db open failure');
          }
          return db;
        },
      );

      expect(await settings.read(), CurrencyMode.toman);
      expect(settings.migrationCompleted, isFalse);
      expect(await readRawCurrencySetting(db), isNull);

      shouldFailOpen = false;
      expect(await settings.read(), CurrencyMode.toman);
      expect(settings.migrationCompleted, isTrue);
      expect(await readRawCurrencySetting(db), 'toman');
    });

    test('retries legacy read after a secure-store read failure', () async {
      final db = await openInMemoryDb();
      var failLegacyRead = true;
      final settings = DriftCurrencySettings(
        openDatabase: () async => db,
        legacy: _FlakyLegacySettings(() {
          if (failLegacyRead) throw StateError('secure store unavailable');
          return CurrencyMode.toman;
        }),
      );

      expect(await settings.read(), CurrencyMode.rial);
      expect(settings.migrationCompleted, isFalse);
      expect(await readRawCurrencySetting(db), isNull);

      failLegacyRead = false;
      expect(await settings.read(), CurrencyMode.toman);
      expect(settings.migrationCompleted, isTrue);
      expect(await readRawCurrencySetting(db), 'toman');
    });

    test('retains explicit legacy mode and retries failed migration write', () async {
      final db = await openInMemoryDb();
      await db.customStatement('''
        CREATE TRIGGER reject_currency_setting
        BEFORE INSERT ON app_settings
        WHEN NEW.key = 'currency_display'
        BEGIN SELECT RAISE(FAIL, 'synthetic migration write failure'); END
      ''');
      var legacyMode = CurrencyMode.toman;
      final settings = DriftCurrencySettings(
        openDatabase: () async => db,
        legacy: _FlakyLegacySettings(() => legacyMode),
      );

      expect(await settings.read(), CurrencyMode.toman);
      expect(settings.migrationCompleted, isFalse);
      legacyMode = CurrencyMode.rial; // legacy read now looks absent
      await db.customStatement('DROP TRIGGER reject_currency_setting');

      expect(await settings.read(), CurrencyMode.toman);
      expect(settings.migrationCompleted, isTrue);
      expect(await readRawCurrencySetting(db), 'toman');
    });

    test('unsupported platform uses SecureCurrencySettings without touching localDatabaseProvider', () async {
      FlutterSecureStorage.setMockInitialValues({'currency_display': 'toman'});
      var databaseOpened = false;
      final container = ProviderContainer(
        overrides: [
          currencySupportsDatabaseProvider.overrideWithValue(false),
          localDatabaseProvider.overrideWith((ref) async {
            databaseOpened = true;
            return openInMemoryDb();
          }),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(currencyModeProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(currencyModeProvider.notifier).settle();

      expect(databaseOpened, isFalse);
      expect(container.read(currencyModeProvider), CurrencyMode.toman);

      await container
          .read(currencyModeProvider.notifier)
          .setMode(CurrencyMode.rial);
      expect(databaseOpened, isFalse);
      expect(container.read(currencyModeProvider), CurrencyMode.rial);
    });

    testWidgets('synthetic AmountText updates across Rial and Toman modes', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({});
      late AppDatabase db;
      await tester.runAsync(() async {
        db = AppDatabase(NativeDatabase.memory());
        await db.customSelect('SELECT 1').get();
      });
      addTearDown(() => tester.runAsync(db.close));

      final container = ProviderContainer(
        overrides: [
          currencySupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) async => db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: AmountText(
                minor: -2840000,
                direction: AmountDirection.debit,
                showCurrency: true,
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => container.read(currencyModeProvider.notifier).settle(),
      );
      await tester.pump();
      expect(find.text('۲,۸۴۰,۰۰۰- ریال'), findsOneWidget);

      await tester.runAsync(
        () => container
            .read(currencyModeProvider.notifier)
            .setMode(CurrencyMode.toman),
      );
      await tester.pump();
      expect(find.text('۲۸۴,۰۰۰- تومان'), findsOneWidget);
      expect(await tester.runAsync(() => readRawCurrencySetting(db)), 'toman');
    });
  });
}

class _DelayedSettings implements CurrencySettings {
  final readResult = Completer<CurrencyMode>();
  final writes = <Completer<void>>[];
  @override
  Future<CurrencyMode> read() => readResult.future;
  @override
  Future<void> write(CurrencyMode mode) {
    final completer = Completer<void>();
    writes.add(completer);
    return completer.future;
  }
}

class _FlakyLegacySettings implements CurrencySettings {
  _FlakyLegacySettings(this.readMode);
  final CurrencyMode Function() readMode;

  @override
  Future<CurrencyMode> read() async => readMode();

  @override
  Future<void> write(CurrencyMode mode) async {}
}
