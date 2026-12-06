import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/ui/receipt/data/bank_card_slip.dart';

void main() {
  test(
    'Dashboard sums active account kinds and preserves last bank sync',
    () async {
      final latestBankMessage = DateTime.utc(2026, 12, 7);
      final container = _accountContainer([
        _balance('card', S07AccountKind.bankCard, reported: 300),
        _balance('deposit', S07AccountKind.deposit, computed: 125),
        _balance('cash', S07AccountKind.cash, computed: 25),
        _balance(
          'archived',
          S07AccountKind.bankCard,
          reported: 800,
          archived: true,
          messageAt: latestBankMessage,
        ),
      ]);
      addTearDown(container.dispose);
      await container.read(s07AccountSnapshotProvider.future);

      final dashboard = container.read(dashboardProvider).netWorth;
      expect(dashboard.bankSubtotalRials, 450);
      expect(dashboard.latestBankMessageAt, latestBankMessage);
      expect(container.read(s07AccountsProvider).cardSubtotalRials, 300);
    },
  );

  test('Dashboard keeps a known bank sync when a balance is missing', () async {
    final latestBankMessage = DateTime.utc(2026, 12, 7);
    final container = _accountContainer([
      _balance('known', S07AccountKind.bankCard, reported: 300),
      _balance(
        'missing',
        S07AccountKind.bankCard,
        messageAt: latestBankMessage,
      ),
    ]);
    addTearDown(container.dispose);
    await container.read(s07AccountSnapshotProvider.future);

    final dashboard = container.read(dashboardProvider).netWorth;
    expect(dashboard.status, DashboardSectionStatus.unavailable);
    expect(dashboard.bankSubtotalRials, isNull);
    expect(dashboard.latestBankMessageAt, latestBankMessage);
  });

  testWidgets('one account feed refreshes S07 and the Dashboard subtotal', (
    tester,
  ) async {
    final fixture = jsonDecode(
      File('../../testdata/demo-persona-arash.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final fixtureCards = (fixture['accounts'] as List)
        .cast<Map<String, dynamic>>();
    final source = StreamController<S07AccountSnapshot>.broadcast();
    addTearDown(source.close);
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);

    S07AccountSnapshot snapshot({int? firstBalance}) => S07AccountSnapshot(
      isFree: (fixture['persona'] as Map<String, dynamic>)['plan'] == 'free',
      accounts: [
        for (final (index, card) in fixtureCards.indexed)
          S07AccountRecord(
            id: card['id'] as String,
            kind: S07AccountKind.bankCard,
            bankName: index == 0 ? 'بانک ملت' : 'بلوبانک',
            alias: index == 0 ? 'کارت حقوق' : 'کارت روزمره',
            lastFour: (card['masked_pan'] as String).split(' ').last,
            reportedBalanceRials: index == 0 && firstBalance != null
                ? firstBalance
                : card['balance_minor'] as int,
          ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          s07AccountSnapshotProvider.overrideWith((ref) => source.stream),
          currencySettingsProvider.overrideWithValue(
            MemoryCurrencySettings(CurrencyMode.rial),
          ),
        ],
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    source.add(snapshot());
    await tester.pumpAndSettle();

    final bankSummary = find.byKey(const ValueKey('dashboard-accounts'));
    Finder displayedBankSubtotal(String amount) =>
        find.descendant(of: bankSummary, matching: find.textContaining(amount));
    expect(displayedBankSubtotal('۵۵۲,۵۰۰,۰۰۰'), findsOneWidget);

    await tester.tap(bankSummary);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    expect(find.byType(BankCardSlip), findsNWidgets(2));
    expect(find.text('•••• ۴۵۶۷'), findsOneWidget);
    expect(find.text('•••• ۸۸۱۲'), findsOneWidget);
    expect(find.textContaining('۵۵۲,۵۰۰,۰۰۰'), findsOneWidget);

    source.add(snapshot(firstBalance: 430000000));
    await tester.pumpAndSettle();
    expect(find.textContaining('۵۵۴,۰۰۰,۰۰۰'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SmartFinanceApp)),
    );
    final accountsBefore = container.read(s07AccountsProvider);
    await tester.tap(find.byKey(const ValueKey('accounts-add-card')));
    await tester.pumpAndSettle();
    expect(
      find.text('شما به سقف ۲ کارت نسخه رایگان رسیده‌اید'),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    final accountsAfter = container.read(s07AccountsProvider);
    expect(accountsAfter.isFree, isTrue);
    expect(
      accountsAfter.cards.map((card) => card.id),
      accountsBefore.cards.map((card) => card.id),
    );
    expect(accountsAfter.cardSubtotalRials, 554000000);

    await tester.tap(find.byKey(const ValueKey('accounts-back')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');
    expect(displayedBankSubtotal('۵۵۴,۰۰۰,۰۰۰'), findsOneWidget);
  });
}

ProviderContainer _accountContainer(List<S07AccountRecord> accounts) =>
    ProviderContainer(
      overrides: [
        s07AccountSnapshotProvider.overrideWith(
          (ref) => Stream.value(S07AccountSnapshot(accounts: accounts)),
        ),
      ],
    );

S07AccountRecord _balance(
  String id,
  S07AccountKind kind, {
  int? reported,
  int? computed,
  bool archived = false,
  DateTime? messageAt,
}) => S07AccountRecord(
  id: id,
  kind: kind,
  bankName: '',
  alias: id,
  lastFour: '',
  reportedBalanceRials: reported,
  computedBalanceRials: computed,
  isArchived: archived,
  lastMessageAt: messageAt,
);
