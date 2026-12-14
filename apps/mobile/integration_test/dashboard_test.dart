import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/vault.dart';
import 'package:smartfinance/ingestion/parse/template_engine.dart';

const _fixtureVersion = 'dashboard-2000-v1';
const _startupMarker = 'SFTEST-011-STARTUP';
const _bankSender = '+98200033';

void main() {
  patrolTest('S02 local startup and native SMS update stay within budget', (
    $,
  ) async {
    final seedDatabase = await openLocalVault();

    // A nonempty vault is evidence that this is not the required disposable
    // test install. Never truncate or clear it.
    final existing = await seedDatabase.customSelect('''
      SELECT
        (SELECT COUNT(*) FROM accounts) AS accounts,
        (SELECT COUNT(*) FROM transactions) AS transactions,
        (SELECT COUNT(*) FROM raw_messages) AS raw_messages,
        (SELECT COUNT(*) FROM crypto_wallets) AS crypto_wallets,
        (SELECT COUNT(*) FROM crypto_assets) AS crypto_assets,
        (SELECT COUNT(*) FROM notifications) AS notifications
    ''').getSingle();
    expect(
      existing.read<int>('accounts'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    expect(
      existing.read<int>('transactions'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    expect(
      existing.read<int>('raw_messages'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    expect(
      existing.read<int>('crypto_wallets'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    expect(
      existing.read<int>('crypto_assets'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    expect(
      existing.read<int>('notifications'),
      0,
      reason: 'T005 requires an isolated disposable vault.',
    );
    await _seedSyntheticDashboard(seedDatabase);

    final smsMarker = 'SFTEST-011-${DateTime.now().microsecondsSinceEpoch}';
    final smsBody = 'برداشت از حساب 0001 مبلغ 123,000 ریال فروشگاه $smsMarker';
    final bundle = jsonDecode(
      await rootBundle.loadString('assets/catalog/bundle.v1.json'),
    ) as Map<String, dynamic>;
    final engine = TemplateEngine(
      (bundle['templates'] as List).cast<Map<String, dynamic>>(),
    );
    final parsedFixture = engine.parse(
      smsBody,
      bankId: 'bank-mellat',
      channel: 'sms',
    );
    expect(parsedFixture?.fields['merchant'], smsMarker);
    expect(parsedFixture?.amountMinor, 123000);
    expect(parsedFixture?.direction, 'debit');
    await seedDatabase.close();

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    final startupClock = Stopwatch()..start();
    await $.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    try {
      while (startupClock.elapsed < const Duration(milliseconds: 500) &&
          (!$.tester.any(
                find.byKey(const ValueKey('dashboard-net-worth-ready')),
              ) ||
              !$.tester.any(find.text(_startupMarker)))) {
        await $.tester.pump(const Duration(milliseconds: 10));
      }
      if (!$.tester.any(
            find.byKey(const ValueKey('dashboard-net-worth-ready')),
          ) ||
          !$.tester.any(find.text(_startupMarker))) {
        fail('S02 ready hero and persisted startup marker exceeded 500 ms.');
      }
    } catch (_) {
      fail('S02 populated startup sample exceeded 500 ms or never appeared.');
    }
    final startupMs = startupClock.elapsedMilliseconds;
    // Report the duration before asserting so an over-budget measurement is
    // retained in Patrol's device log.
    // ignore: avoid_print
    print('T005_STARTUP_MS=$startupMs fixture=$_fixtureVersion rows=2000');
    expect(
      find.byKey(const ValueKey('dashboard-net-worth-ready')),
      findsOneWidget,
    );
    expect(find.text(_startupMarker), findsOneWidget);
    expect(startupMs, lessThan(500), reason: 'FR-020 startup budget');

    // Scroll the dashboard's real recent-transaction list into view before the
    // native event. This marker is from the SMS that the host injects below.
    await $(find.byKey(const ValueKey('dashboard-view-ledger'))).scrollTo();
    final smsClock = Stopwatch()..start();
    // Host runbook watches for this exact fixture and sends it with
    // `adb emu sms send`. Timestamp begins before orchestration, making this
    // a conservative ready-to-visible duration rather than a fabricated ack.
    // ignore: avoid_print
    print('T005_SMS_READY sender=$_bankSender body="$smsBody"');
    try {
      await $(find.text(smsMarker))
          .waitUntilVisible(timeout: const Duration(seconds: 10));
    } catch (_) {
      // ignore: avoid_print
      print('T005_SMS_SAMPLE_MISSING marker=$smsMarker');
      fail(
        'No displayed transaction matched the injected synthetic SMS marker.',
      );
    }
    final readyToVisibleMs = smsClock.elapsedMilliseconds;
    // ignore: avoid_print
    print(
      'T005_SMS_READY_TO_VISIBLE_MS=$readyToVisibleMs marker=$smsMarker fixture=$_fixtureVersion',
    );
    expect(
      readyToVisibleMs,
      lessThan(1000),
      reason: 'SC-002 ready-to-visible upper-bound budget',
    );
  });
}

Future<void> _seedSyntheticDashboard(AppDatabase db) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.transaction(() async {
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 't005-synthetic-account',
            kind: 'card',
            bankId: const Value('bank-mellat'),
            last4: const Value('0001'),
            alias: const Value('حساب آزمایشی T005'),
            initialBalanceMinor: const Value(500000000),
            createdAt: now - 86400000,
            updatedAt: now,
          ),
        );

    await db.batch((batch) {
      final rows = <Insertable<Transaction>>[];
      for (var index = 0; index < 1999; index++) {
        final occurred = now - (1999 - index) * 1000;
        rows.add(
          TransactionsCompanion.insert(
            id: 't005-synthetic-$index',
            accountId: const Value('t005-synthetic-account'),
            occurredAt: occurred,
            capturedAt: occurred,
            amountMinor: 10000 + index,
            direction: 'debit',
            type: 'purchase',
            merchantText: Value('Synthetic Merchant $index'),
            status: 'confirmed',
            source: 'manual',
            fingerprint: 't005-fingerprint-$index',
            createdAt: occurred,
            updatedAt: occurred,
          ),
        );
      }
      rows.add(
        TransactionsCompanion.insert(
          id: 't005-startup-marker',
          accountId: const Value('t005-synthetic-account'),
          occurredAt: now,
          capturedAt: now,
          amountMinor: 99999,
          direction: 'debit',
          type: 'purchase',
          merchantText: const Value(_startupMarker),
          status: 'confirmed',
          source: 'manual',
          fingerprint: 't005-fingerprint-startup',
          createdAt: now,
          updatedAt: now,
        ),
      );
      batch.insertAll(db.transactions, rows);
    });
  });

  final count = await db
      .customSelect('SELECT COUNT(*) AS n FROM transactions')
      .getSingle();
  if (count.read<int>('n') != 2000) {
    throw StateError('T005 fixture setup did not persist exactly 2,000 rows.');
  }
  final recentIndex = await db
      .customSelect(
        "SELECT COUNT(*) AS n FROM sqlite_master WHERE type = 'index' AND name = 'transactions_recent'",
      )
      .getSingle();
  if (recentIndex.read<int>('n') != 1) {
    throw StateError('T005 requires the real transactions_recent index.');
  }
}
