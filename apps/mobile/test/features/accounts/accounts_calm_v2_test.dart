import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/ui/receipt/text/amount_text.dart';

void main() {
  testWidgets(
    'Calm accounts shows subtotal, pages and balance privacy control',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/accounts');
      addTearDown(router.dispose);
      final snapshot = S07AccountSnapshot(
        accounts: const [
          S07AccountRecord(
            id: 'one',
            kind: S07AccountKind.bankCard,
            bankName: 'بانک آزمایشی',
            alias: 'کارت اول',
            lastFour: '۱۲۳۴',
            computedBalanceRials: 100000,
          ),
          S07AccountRecord(
            id: 'two',
            kind: S07AccountKind.bankCard,
            bankName: 'بانک آزمایشی دوم',
            alias: 'کارت دوم',
            lastFour: '۵۶۷۸',
            computedBalanceRials: 200000,
          ),
          S07AccountRecord(
            id: 'wallet',
            kind: S07AccountKind.cash,
            bankName: '',
            alias: 'کیف پول آزمایشی',
            lastFour: '',
            computedBalanceRials: -1000,
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(snapshot),
            ),
            hideBalancesSettingsProvider.overrideWith(
              (ref) => MemoryHideBalancesSettings(false),
            ),
          ],
          child: SmartFinanceApp(
            router: router,
            demoMode: false,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('مجموع مانده تخمینی بانک‌ها'), findsOneWidget);
      await tester.tap(find.byTooltip('پنهان‌سازی موجودی‌ها'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('نمایش موجودی‌ها'), findsOneWidget);
      expect(find.text('••••••'), findsWidgets);
      await tester.tap(find.byTooltip('نمایش موجودی‌ها'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('پنهان‌سازی موجودی‌ها'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('کیف پول آزمایشی'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('کیف پول آزمایشی'), findsOneWidget);
      final balance = tester.widget<AmountText>(
        find.descendant(
          of: find.ancestor(
            of: find.text('کیف پول آزمایشی'),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(AmountText),
        ),
      );
      expect(balance.direction, AmountDirection.debit);
      expect(tester.takeException(), isNull);
    },
  );
}
