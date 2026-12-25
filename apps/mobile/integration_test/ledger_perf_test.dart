import 'dart:ui' show FrameTiming;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

const _fixtureCount = 2000;
const _accountId = 'ledger-perf-account';
const _frameBudgetUs = 16667;

String _merchant(int index) => 'Ledger fixture $index';

void main() {
  patrolTest('S04 renders and scrolls past page one with 2,000 entries', (
    $,
  ) async {
    // Use the same native SQLite library as the Android vault.
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    final db = AppDatabase(NativeDatabase.memory());
    await _seedLedger(db);
    final router = buildAppRouter(initialLocation: '/ledger');
    final tester = $.tester;
    final timings = <FrameTiming>[];
    final recordTimings = timings.addAll;
    final binding = tester.binding;

    try {
      final coldClock = Stopwatch()..start();
      await $.pumpWidget(
        ProviderScope(
          overrides: [localDatabaseProvider.overrideWith((ref) async => db)],
          child: SmartFinanceApp(
            router: router,
            demoMode: false,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      final coldRow = find.text(_merchant(_fixtureCount - 1));
      await _pumpUntil(tester, coldRow);
      coldClock.stop();
      print('S04_COLD_FIRST_ROW_US=${coldClock.elapsedMicroseconds}');
      expect(coldRow, findsOneWidget);
      router.go('/accounts');
      await tester.pumpAndSettle();
      final historyAction = find.byKey(
        const ValueKey('s07-ledger-selected-card'),
      );
      await _pumpUntil(tester, historyAction);
      expect(historyAction, findsOneWidget);
      await tester.ensureVisible(historyAction);
      await tester.pumpAndSettle();

      final firstRow = find.text(_merchant(_fixtureCount - 1));
      final startup = Stopwatch()..start();
      await tester.tap(historyAction);
      await _pumpUntil(tester, firstRow);
      startup.stop();
      // ignore: avoid_print
      print(
        'S04_FIRST_ROW_US=${startup.elapsedMicroseconds} rows=$_fixtureCount',
      );
      expect(firstRow, findsOneWidget);
      expect(router.state.uri.queryParameters['account'], _accountId);

      binding.addTimingsCallback(recordTimings);
      try {
        await tester.scrollUntilVisible(
          find.text(_merchant(_fixtureCount - 101)),
          450,
          scrollable: find
              .descendant(
                of: find.byType(LedgerScreen),
                matching: find.byType(Scrollable),
              )
              .last,
          maxScrolls: 60,
          duration: const Duration(milliseconds: 32),
        );
        await tester.pumpAndSettle();
        // Frame timing reports can be batched by the engine.
        await tester.pump(const Duration(seconds: 1));
      } finally {
        binding.removeTimingsCallback(recordTimings);
      }
      expect(find.text(_merchant(_fixtureCount - 101)), findsOneWidget);
      expect(timings, isNotEmpty, reason: 'Run the benchmark on a device.');
      final buildUs =
          timings.map((t) => t.buildDuration.inMicroseconds).toList()..sort();
      final rasterUs =
          timings.map((t) => t.rasterDuration.inMicroseconds).toList()..sort();
      final p95Index = (timings.length * 95 + 99) ~/ 100 - 1;
      // ignore: avoid_print
      print(
        'S04_SCROLL_FRAMES=${timings.length} '
        'build_p95_us=${buildUs[p95Index]} raster_p95_us=${rasterUs[p95Index]} '
        'build_max_us=${buildUs.last} raster_max_us=${rasterUs.last}',
      );
      for (final timing in timings.where(
        (frame) => frame.buildDuration.inMicroseconds > _frameBudgetUs,
      )) {
        print(
          'S04_SLOW_FRAME build_us=${timing.buildDuration.inMicroseconds} '
          'raster_us=${timing.rasterDuration.inMicroseconds} '
          'frame=${timing.frameNumber}',
        );
      }
      expect(coldClock.elapsedMicroseconds, lessThan(300000));
      expect(startup.elapsedMicroseconds, lessThan(300000));
      expect(buildUs[p95Index], lessThanOrEqualTo(_frameBudgetUs));
      expect(buildUs.last, lessThanOrEqualTo(_frameBudgetUs));
      expect(rasterUs[p95Index], lessThanOrEqualTo(_frameBudgetUs));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      await db.close();
    }
  });
}

Future<void> _pumpUntil(WidgetTester tester, Finder finder) async {
  final timeout = DateTime.now().add(const Duration(seconds: 5));
  while (!tester.any(finder) && DateTime.now().isBefore(timeout)) {
    await tester.pump(const Duration(milliseconds: 8));
  }
}

Future<void> _seedLedger(AppDatabase db) async {
  final now = DateTime.utc(2026, 12, 1, 10).millisecondsSinceEpoch;
  await db.transaction(() async {
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: _accountId,
            kind: 'card',
            bankId: const Value('bank-mellat'),
            last4: const Value('0064'),
            alias: const Value('Ledger fixture card'),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.batch((batch) {
      batch.insertAll(db.transactions, [
        for (var index = 0; index < _fixtureCount; index++)
          _fixtureTransaction(index, now),
      ]);
    });
  });
}

TransactionsCompanion _fixtureTransaction(int index, int now) {
  final hoursAgo = (_fixtureCount - 1 - index) * 2;
  final occurred = now - Duration(hours: hoursAgo).inMilliseconds;
  return TransactionsCompanion.insert(
    id: 'ledger-perf-$index',
    accountId: const Value(_accountId),
    occurredAt: occurred,
    capturedAt: occurred,
    amountMinor: 10000 + index,
    direction: 'debit',
    type: 'purchase',
    merchantText: Value(_merchant(index)),
    status: 'confirmed',
    source: 'manual',
    fingerprint: 'ledger-perf-$index',
    createdAt: occurred,
    updatedAt: occurred,
  );
}
