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
  testWidgets('Free at two cards opens one real c09 sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 56);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(Stream.value(_snapshot(isFree: true, count: 2))),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    final addLabel = find.text('افزودن کارت بانکی جدید');
    final addFocus = Focus.of(tester.element(addLabel));
    addFocus.requestFocus();
    await tester.pump();
    expect(addFocus.hasPrimaryFocus, isTrue);

    await tester.tap(find.byKey(const ValueKey('accounts-add-card')));
    await tester.tap(
      find.byKey(const ValueKey('accounts-add-card')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProUpgradeSheet), findsOneWidget);
    expect(addFocus.hasPrimaryFocus, isFalse);
    expect(find.text(ProUpgradeSheet.defaultCardLimitReason), findsOneWidget);
    expect(find.text('۹۹,۰۰۰ تومان/ماه'), findsOneWidget);
    expect(find.text('اتصال درگاه پرداخت در اسپرینت ۴'), findsOneWidget);
    expect(find.byType(BankCardSlip), findsNWidgets(2));
    expect(router.state.uri.path, '/accounts');

    final freeOption = find.text('ادامه با نسخه رایگان');
    await tester.ensureVisible(freeOption);
    await tester.pumpAndSettle();
    expect(tester.getRect(freeOption).bottom, lessThanOrEqualTo(788));
    await tester.tap(freeOption);
    await tester.pumpAndSettle();
    expect(find.byType(ProUpgradeSheet), findsNothing);
    expect(addFocus.hasPrimaryFocus, isTrue);
    expect(find.byType(BankCardSlip), findsNWidgets(2));
    expect(router.state.uri.path, '/accounts');
  });

  testWidgets('Pro and under-cap Free users get no c09 sheet', (tester) async {
    for (final isFree in [false, true]) {
      final router = buildAppRouter(initialLocation: '/accounts');
      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(
            Stream.value(_snapshot(isFree: isFree, count: 1)),
          ),
          child: SmartFinanceApp(router: router, demoMode: false),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('accounts-add-card')));
      await tester.pumpAndSettle();

      expect(find.byType(ProUpgradeSheet), findsNothing);
      expect(find.text('افزودن کارت'), findsOneWidget);
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
      expect(find.byType(BankCardSlip), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  });

  testWidgets('unknown entitlement and count get no c09 sheet', (tester) async {
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _overrides(
          Stream.value(S07AccountSnapshot(accounts: const [])),
        ),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('accounts-add-card')));
    await tester.pumpAndSettle();

    expect(find.byType(ProUpgradeSheet), findsNothing);
    expect(find.text('افزودن کارت فعلاً در دسترس نیست'), findsOneWidget);
  });
}

List<Override> _overrides(Stream<S07AccountSnapshot> stream) => [
  currencySettingsProvider.overrideWithValue(
    MemoryCurrencySettings(CurrencyMode.rial),
  ),
  s07NowUtcProvider.overrideWithValue(() => DateTime.utc(2026, 12, 7, 6, 45)),
  dashboardAccountsProvider.overrideWithValue(
    AccountsSnapshot.available(
      accounts: const [DisplayAccountBalance(balanceRials: 552500000)],
    ),
  ),
  s07AccountSnapshotProvider.overrideWith((ref) => stream),
];

S07AccountSnapshot _snapshot({required bool isFree, required int count}) =>
    S07AccountSnapshot(
      isFree: isFree,
      accounts: [
        for (var index = 0; index < count; index++)
          S07AccountRecord(
            id: 'card-$index',
            kind: S07AccountKind.bankCard,
            bankName: 'بانک ملت',
            alias: 'کارت ${index + 1}',
            lastFour: '۱۲$index۴',
            reportedBalanceRials: 1000,
          ),
      ],
    );
