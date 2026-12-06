import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  testWidgets('ledger row displays merchant, amount and dispatches tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LedgerRow(
              merchant: 'اسنپ‌فود',
              categoryBadge: const Text('خوراک'),
              amountMinor: -2840000,
              direction: AmountDirection.debit,
              subtitle: 'بانک • ۱۰:۱۵',
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('۲,۸۴۰,۰۰۰-'), findsOneWidget);
    expect(find.text('ریال'), findsOneWidget);
    await tester.tap(find.text('اسنپ‌فود'));
    expect(taps, 1);
  });

  testWidgets('ledger ornaments stay beside the merchant in Persian RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: receiptGoldenHome(
            home: Scaffold(
              body: SizedBox(
                width: 390,
                child: LedgerRow(
                  merchant: 'Northstar Payments International Services',
                  categoryBadge: Container(
                    key: ValueKey('row-badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.orange),
                    ),
                    child: const Text('خوراک'),
                  ),
                  amountMinor: -2840000,
                  direction: AmountDirection.debit,
                  subtitle: 'بانک • ۱۰:۱۵',
                  stamp: const ReceiptStamp(
                    key: ValueKey('row-stamp'),
                    text: '! بررسی',
                    ink: ReceiptInk.blue,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final amount = tester.getCenter(find.byType(AmountText));
    final badge = tester.getCenter(find.byKey(const ValueKey('row-badge')));
    final stamp = tester.getCenter(find.byKey(const ValueKey('row-stamp')));
    final subtitle = tester.getCenter(find.text('بانک • ۱۰:۱۵'));
    final merchantText = tester.widget<Text>(
      find.text('Northstar Payments International Services'),
    );
    expect(tester.getSize(find.byWidget(merchantText)).width, greaterThan(24));
    expect(badge.dx, greaterThan(amount.dx));
    expect(stamp.dx, greaterThan(amount.dx));
    expect((badge.dy - amount.dy).abs(), lessThan(12));
    expect((stamp.dy - amount.dy).abs(), lessThan(12));
    expect((stamp.dy - subtitle.dy).abs(), greaterThan(12));
    expect(
      Directionality.of(tester.element(find.byWidget(merchantText))),
      TextDirection.ltr,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ledger amount stays anchored for short and long merchants', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: receiptGoldenHome(
            home: Scaffold(
              body: SizedBox(
                width: 390,
                child: Column(
                  children: [
                    LedgerRow(
                      merchant: 'کافه',
                      categoryBadge: const Text('خوراک'),
                      amountMinor: -2840000,
                      direction: AmountDirection.debit,
                      subtitle: 'بانک • ۱۰:۱۵',
                    ),
                    LedgerRow(
                      merchant: 'فروشگاه بسیار طولانی برای آزمون چینش رسید',
                      categoryBadge: const Text('خوراک'),
                      amountMinor: -2840000,
                      direction: AmountDirection.debit,
                      subtitle: 'بانک • ۱۰:۱۵',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final amounts = tester.getCenter(find.byType(AmountText).first).dx;
    final longAmount = tester.getCenter(find.byType(AmountText).last).dx;
    expect((amounts - longAmount).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });
}
