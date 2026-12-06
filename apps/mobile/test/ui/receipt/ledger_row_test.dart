import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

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
}
