import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/dashboard/dashboard_spending_section.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';

void main() {
  testWidgets('Calm spending never invents a comparison or budget', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
          home: Scaffold(
            body: DashboardSpendingSection(
              snapshot: DashboardSpendSnapshot.available(
                totalSpendRial: 12_340,
                categories: const [
                  SpendBucket(categoryId: 'food', amountRial: 12_340),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('۱۲٪'), findsNothing);
    expect(find.textContaining('۷۵٪'), findsNothing);
    expect(find.text('تنظیم نشده'), findsOneWidget);
    expect(find.text('نمودار روند در دسترس نیست'), findsOneWidget);
  });

  testWidgets('Calm spending plots only a supplied local series', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
          home: Scaffold(
            body: DashboardSpendingSection(
              dailySpendRials: const [0, 40, 0, 20, 75],
              snapshot: DashboardSpendSnapshot.available(
                totalSpendRial: 135,
                categories: const [
                  SpendBucket(categoryId: 'food', amountRial: 135),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('spending-trend-chart')), findsOneWidget);
    expect(find.text('نمودار روند در دسترس نیست'), findsNothing);
  });

  testWidgets('Calm spending follows the selected currency mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currencyModeProvider.overrideWith(_TomanCurrencyMode.new)],
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
          home: Scaffold(
            body: DashboardSpendingSection(
              currencyMode: CurrencyMode.toman,
              snapshot: DashboardSpendSnapshot.available(
                totalSpendRial: 12_340,
                categories: const [
                  SpendBucket(categoryId: 'food', amountRial: 12_340),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('تومان'), findsOneWidget);
    expect(find.textContaining('۱,۲۳۴'), findsOneWidget);
  });

  testWidgets('shows an explicit unavailable treatment', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
          home: const Scaffold(
            body: DashboardSpendingSection(
              snapshot: DashboardSpendSnapshot.unavailable(),
            ),
          ),
        ),
      ),
    );

    expect(find.text('در دسترس نیست'), findsOneWidget);
    expect(find.text('۰'), findsNothing);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('dashboard-spending-details')))
          .height,
      greaterThanOrEqualTo(48),
    );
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
      expect(find.text('بقیه'), findsOneWidget);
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
