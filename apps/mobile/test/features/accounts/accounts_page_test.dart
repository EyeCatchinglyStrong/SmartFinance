import 'dart:async';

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
import 'package:smartfinance/features/monetization/pro_upgrade_sheet.dart';
import 'package:smartfinance/ui/receipt/data/bank_card_slip.dart';

void main() {
  testWidgets('S02 opens S07 and Back returns to the same dashboard branch', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(Stream.value(_demoAccounts())),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();

    expect(find.bySemanticsLabel('بازگشت به داشبورد'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    expect(find.text('حساب‌ها و کارت‌ها'), findsOneWidget);
    expect(find.bySemanticsLabel('بازگشت به داشبورد'), findsOneWidget);
    semantics.dispose();
    expect(find.byType(BankCardSlip), findsNWidgets(2));
    expect(find.text('کارت حقوق'), findsOneWidget);
    expect(find.text('کارت روزمره'), findsOneWidget);
    expect(find.text('•••• ۴۵۶۷'), findsOneWidget);
    expect(find.text('•••• ۸۸۱۲'), findsOneWidget);
    expect(find.textContaining('۵۵۲,۵۰۰,۰۰۰'), findsOneWidget);
    expect(find.text('آخرین مانده اعلامی'), findsOneWidget);
    expect(find.text('مانده تخمینی'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('accounts-back')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');
  });

  testWidgets('S07 shows unavailable data without treating it as zero', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(
          Stream<S07AccountSnapshot>.error(StateError('offline')),
        ),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اطلاعات حساب‌ها در دسترس نیست'), findsOneWidget);
    expect(find.text('۰ ریال'), findsNothing);
    expect(find.byType(BankCardSlip), findsNothing);
    await tester.tap(find.byKey(const ValueKey('accounts-back')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');
  });

  testWidgets('S07 remains readable at 1.3x text scale', (tester) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(
      () => tester.binding.platformDispatcher.clearTextScaleFactorTestValue(),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(Stream.value(_demoAccounts())),

        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('کارت حقوق'), findsOneWidget);
    final card = tester.element(
      find.byKey(const ValueKey('bank-card-mellat-1')),
    );
    expect(MediaQuery.textScalerOf(card).scale(10), 13);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const ValueKey('accounts-add-card'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('S07 has an explicit loading state', (tester) async {
    final source = StreamController<S07AccountSnapshot>();
    addTearDown(source.close);
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(source.stream),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pump();

    expect(find.text('در حال خواندن اطلاعات کارت‌ها'), findsOneWidget);
    expect(find.text('۰ ریال'), findsNothing);
  });
  testWidgets('empty S07 does not show a subtotal as zero', (tester) async {
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(Stream.value(S07AccountSnapshot(accounts: []))),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('هنوز کارتی ثبت نشده است'), findsOneWidget);
    expect(find.text('۰ ریال'), findsNothing);
  });

  testWidgets('S07 interactions work at 390x844 for 1.0x and 1.3x scales', (
    tester,
  ) async {
    for (final scale in [1.0, 1.3]) {
      final router = buildAppRouter(initialLocation: '/dashboard');
      try {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        tester.binding.platformDispatcher.textScaleFactorTestValue = scale;

        final capSnapshot = S07AccountSnapshot(
          isFree: true,
          accounts: _demoAccounts().accounts,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: _overrides(Stream.value(capSnapshot)),
            child: SmartFinanceApp(router: router, demoMode: false),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/accounts');

        await tester.tap(find.byKey(const ValueKey('accounts-add-card')));
        await tester.pumpAndSettle();
        expect(find.byType(ProUpgradeSheet), findsOneWidget);

        final dismiss = find.text('ادامه با نسخه رایگان');
        await tester.ensureVisible(dismiss);
        await tester.pumpAndSettle();
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
        expect(find.byType(ProUpgradeSheet), findsNothing);

        await tester.tap(find.byKey(const ValueKey('accounts-back')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/dashboard');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    }
  });
}

List<Override> _overrides(Stream<S07AccountSnapshot> stream) => [
  currencySettingsProvider.overrideWithValue(
    MemoryCurrencySettings(CurrencyMode.rial),
  ),
  dashboardAccountsProvider.overrideWithValue(
    AccountsSnapshot.available(
      accounts: const [DisplayAccountBalance(balanceRials: 552500000)],
    ),
  ),
  s07AccountSnapshotProvider.overrideWith((ref) => stream),
];

S07AccountSnapshot _demoAccounts() => S07AccountSnapshot(
  accounts: [
    S07AccountRecord(
      id: 'mellat-1',
      kind: S07AccountKind.bankCard,
      bankName: 'بانک ملت',
      alias: 'کارت حقوق',
      lastFour: '۴۵۶۷',
      reportedBalanceRials: 428500000,
      lastMessageAt: DateTime.utc(2026, 12, 7, 6, 45),
      isPrimary: true,
    ),
    S07AccountRecord(
      id: 'blu-1',
      kind: S07AccountKind.bankCard,
      bankName: 'بلوبانک',
      alias: 'کارت روزمره',
      lastFour: '۸۸۱۲',
      computedBalanceRials: 124000000,
    ),
  ],
);
