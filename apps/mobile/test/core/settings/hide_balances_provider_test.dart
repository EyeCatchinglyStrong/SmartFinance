import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/ui/receipt/text/amount_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('memory settings default to visible and persist updates', () async {
    final settings = MemoryHideBalancesSettings();
    expect(await settings.read(), isFalse);
    await settings.write(true);
    expect(await settings.read(), isTrue);
    await settings.write(false);
    expect(await settings.read(), isFalse);
  });

  test('fails closed while async read is loading and settles to saved value', () async {
    final settings = _DelayedHideBalancesSettings();
    final container = ProviderContainer(
      overrides: [hideBalancesSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    final sub = container.listen(hideBalancesProvider, (_, _) {});
    addTearDown(sub.close);

    // Fail-closed while loading.
    expect(container.read(hideBalancesProvider), isTrue);

    settings.readResult.complete(false);
    await container.read(hideBalancesProvider.notifier).settle();
    expect(container.read(hideBalancesProvider), isFalse);
  });

  test('stays masked fail-closed if initial async read fails', () async {
    final settings = _DelayedHideBalancesSettings();
    final container = ProviderContainer(
      overrides: [hideBalancesSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    final sub = container.listen(hideBalancesProvider, (_, _) {});
    addTearDown(sub.close);
    expect(container.read(hideBalancesProvider), isTrue);

    settings.readResult.completeError(StateError('read failed'));
    await container.read(hideBalancesProvider.notifier).settle();
    expect(container.read(hideBalancesProvider), isTrue);
  });

  test('publishes only after serialized write succeeds and ignores failed writes', () async {
    final settings = _DelayedHideBalancesSettings();
    final container = ProviderContainer(
      overrides: [hideBalancesSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    settings.readResult.complete(false);
    await container.read(hideBalancesProvider.notifier).settle();
    expect(container.read(hideBalancesProvider), isFalse);

    final first = container.read(hideBalancesProvider.notifier).setHidden(true);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(hideBalancesProvider), isFalse);

    final second = container.read(hideBalancesProvider.notifier).setHidden(false);
    settings.writes[0].complete();
    await first;
    expect(container.read(hideBalancesProvider), isTrue);

    await Future<void>.delayed(Duration.zero);
    settings.writes[1].completeError(StateError('write failed'));
    await expectLater(second, throwsStateError);
    expect(container.read(hideBalancesProvider), isTrue);
  });

  test('rapid consecutive toggles flip target sequentially', () async {
    final settings = _DelayedHideBalancesSettings();
    final container = ProviderContainer(
      overrides: [hideBalancesSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    settings.readResult.complete(false);
    await container.read(hideBalancesProvider.notifier).settle();
    expect(container.read(hideBalancesProvider), isFalse);

    final firstToggle = container.read(hideBalancesProvider.notifier).toggle();
    final secondToggle = container.read(hideBalancesProvider.notifier).toggle();
    await Future<void>.delayed(Duration.zero);
    expect(settings.writeValues, [true]);
    settings.writes[0].complete();
    await firstToggle;
    await Future<void>.delayed(Duration.zero);
    expect(settings.writeValues, [true, false]);
    settings.writes[1].complete();
    await secondToggle;
    expect(container.read(hideBalancesProvider), isFalse);
  });

  test('restores persisted hidden state after provider invalidation', () async {
    final settings = MemoryHideBalancesSettings();
    final container = ProviderContainer(
      overrides: [hideBalancesSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);

    final sub = container.listen(hideBalancesProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(hideBalancesProvider.notifier).setHidden(true);
    container.invalidate(hideBalancesProvider);
    await container.read(hideBalancesProvider.notifier).settle();
    expect(container.read(hideBalancesProvider), isTrue);
  });

  group('Drift hide balances persistence', () {
    Future<AppDatabase> openInMemoryDb() async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      return db;
    }

    Future<String?> readRawHideBalances(AppDatabase db) async {
      final row = await (db.select(
        db.appSettings,
      )..where((row) => row.key.equals('hide_balances'))).getSingleOrNull();
      return row?.value;
    }

    ProviderContainer createAndroidContainer(Future<AppDatabase> Function() db) {
      final container = ProviderContainer(
        overrides: [
          hideBalancesSupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) => db()),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('missing setting settles to false without writing to DB', () async {
      final db = await openInMemoryDb();
      final container = createAndroidContainer(() async => db);

      final sub = container.listen(hideBalancesProvider, (_, _) {});
      addTearDown(sub.close);
      expect(container.read(hideBalancesProvider), isTrue);

      await container.read(hideBalancesProvider.notifier).settle();
      expect(container.read(hideBalancesProvider), isFalse);
      expect(await readRawHideBalances(db), isNull);
    });

    test('persisted true survives reopen across containers', () async {
      final db = await openInMemoryDb();
      final first = createAndroidContainer(() async => db);
      final firstSub = first.listen(hideBalancesProvider, (_, _) {});
      await first.read(hideBalancesProvider.notifier).settle();
      await first.read(hideBalancesProvider.notifier).setHidden(true);
      expect(first.read(hideBalancesProvider), isTrue);
      expect(await readRawHideBalances(db), 'true');
      firstSub.close();

      final reopened = createAndroidContainer(() async => db);
      final reopenedSub = reopened.listen(hideBalancesProvider, (_, _) {});
      addTearDown(reopenedSub.close);
      await reopened.read(hideBalancesProvider.notifier).settle();
      expect(reopened.read(hideBalancesProvider), isTrue);
    });

    test('two fast writes persist final value after remount', () async {
      final db = await openInMemoryDb();
      final dbGate = Completer<AppDatabase>();
      final first = ProviderContainer(
        overrides: [
          hideBalancesSupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) => dbGate.future),
        ],
      );
      addTearDown(first.dispose);

      final sub = first.listen(hideBalancesProvider, (_, _) {});
      addTearDown(sub.close);
      final w1 = first.read(hideBalancesProvider.notifier).setHidden(true);
      final w2 = first.read(hideBalancesProvider.notifier).setHidden(false);
      dbGate.complete(db);
      await Future.wait([w1, w2]);
      await first.read(hideBalancesProvider.notifier).settle();

      expect(first.read(hideBalancesProvider), isFalse);
      expect(await readRawHideBalances(db), 'false');
    });

    test('DB errors fail closed before explicit preference and preserve known preference afterwards', () async {
      final broken = createAndroidContainer(
        () => Future<AppDatabase>.error(StateError('db unavailable')),
      );
      final brokenSub = broken.listen(hideBalancesProvider, (_, _) {});
      addTearDown(brokenSub.close);
      await broken.read(hideBalancesProvider.notifier).settle();
      expect(broken.read(hideBalancesProvider), isTrue);

      final db = await openInMemoryDb();
      await SettingsRepository(db).setHideBalances(false);
      final container = createAndroidContainer(() async => db);
      final sub = container.listen(hideBalancesProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(hideBalancesProvider.notifier).settle();
      expect(container.read(hideBalancesProvider), isFalse);

      await db.close();
      await expectLater(
        container.read(hideBalancesProvider.notifier).setHidden(true),
        throwsA(anything),
      );
      expect(container.read(hideBalancesProvider), isFalse);

      container.invalidate(hideBalancesProvider);
      await container.read(hideBalancesProvider.notifier).settle();
      expect(container.read(hideBalancesProvider), isFalse);
    });

    test('unsupported platform does not open localDatabaseProvider', () async {
      var opened = false;
      final container = ProviderContainer(
        overrides: [
          hideBalancesSupportsDatabaseProvider.overrideWithValue(false),
          localDatabaseProvider.overrideWith((ref) async {
            opened = true;
            return openInMemoryDb();
          }),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(hideBalancesProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(hideBalancesProvider.notifier).settle();
      expect(opened, isFalse);
      expect(container.read(hideBalancesProvider), isFalse);

      await container.read(hideBalancesProvider.notifier).setHidden(true);
      expect(opened, isFalse);
      expect(container.read(hideBalancesProvider), isTrue);
    });

    testWidgets('AmountText with isBalance masks via Drift persistence', (
      tester,
    ) async {
      late AppDatabase db;
      await tester.runAsync(() async {
        db = AppDatabase(NativeDatabase.memory());
        await db.customSelect('SELECT 1').get();
        await SettingsRepository(db).setHideBalances(true);
      });
      addTearDown(() => tester.runAsync(db.close));

      final container = ProviderContainer(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
          hideBalancesSupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((ref) async => db),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  AmountText(
                    minor: 5500000,
                    direction: AmountDirection.neutral,
                    isBalance: true,
                  ),
                  AmountText(
                    minor: -2840000,
                    direction: AmountDirection.debit,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => container.read(hideBalancesProvider.notifier).settle(),
      );
      await tester.pump();

      expect(find.text('••••••'), findsOneWidget);
      expect(find.textContaining('۵,۵۰۰,۰۰۰'), findsNothing);
      expect(find.text('۲,۸۴۰,۰۰۰- ریال'), findsOneWidget);

      await tester.runAsync(
        () => container.read(hideBalancesProvider.notifier).setHidden(false),
      );
      await tester.pump();
      expect(find.text('••••••'), findsNothing);
      expect(find.text('۵,۵۰۰,۰۰۰ ریال'), findsOneWidget);
    });
  });
}

class _DelayedHideBalancesSettings implements HideBalancesSettings {
  final readResult = Completer<bool>();
  final writes = <Completer<void>>[];
  final writeValues = <bool>[];

  @override
  Future<bool> read() => readResult.future;

  @override
  Future<void> write(bool hidden) {
    writeValues.add(hidden);
    final completer = Completer<void>();
    writes.add(completer);
    return completer.future;
  }
}
