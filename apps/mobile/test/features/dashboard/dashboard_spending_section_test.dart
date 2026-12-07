import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_spending_section.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';

void main() {
  testWidgets('shows an explicit unavailable treatment', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DashboardSpendingSection(
            snapshot: DashboardSpendSnapshot.unavailable(),
          ),
        ),
      ),
    );

    expect(find.text('هزینه‌های این ماه در دسترس نیست'), findsOneWidget);
  });

  testWidgets(
    'uses shared currency, Persian digits, RTL legend, and fits at 390px',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencyModeProvider.overrideWith(_TomanCurrencyMode.new),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
                child: Center(
                  child: SizedBox(
                    width: 390,
                    child: DashboardSpendingSection(
                      snapshot: DashboardSpendSnapshot.available(
                        totalSpendRial: 40,
                        categories: const [
                          SpendBucket(categoryId: 'other', amountRial: 10),
                          SpendBucket(categoryId: 'food', amountRial: 9),
                          SpendBucket(categoryId: 'transport', amountRial: 8),
                          SpendBucket(categoryId: 'shopping', amountRial: 7),
                          SpendBucket(categoryId: 'bills', amountRial: 6),
                        ],
                      ),
                      categoryLabel: (id) =>
                          const {
                            'other': 'سایر',
                            'food': 'خوراک',
                            'transport': 'حمل و نقل',
                            'shopping': 'خرید',
                            'bills': 'قبوض',
                          }[id] ??
                          id,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('سایر'), findsOneWidget);
      expect(find.text('سایر مصارف'), findsOneWidget);
      expect(find.text('۲۵٪'), findsOneWidget);
      expect(find.textContaining('تومان'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _TomanCurrencyMode extends CurrencyModeController {
  @override
  CurrencyMode build() => CurrencyMode.toman;
}
