import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('leader row renders label, value, and emphasis', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                LeaderRow(
                  label: Text('شماره پیگیری'),
                  value: Text('۷۸۲۱'),
                ),
                LeaderRow(
                  label: Text('جمع کل'),
                  value: Text('۲۸۴,۰۰۰ ریال'),
                  emphasis: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('شماره پیگیری'), findsOneWidget);
    expect(find.text('۷۸۲۱'), findsOneWidget);
    final emphasizedText = tester.widget<Text>(find.text('۲۸۴,۰۰۰ ریال'));
    final defaultStyle = DefaultTextStyle.of(
      tester.element(find.text('۲۸۴,۰۰۰ ریال')),
    ).style;
    expect(defaultStyle.fontWeight, FontWeight.bold);
    expect(emphasizedText.data, '۲۸۴,۰۰۰ ریال');
  });

  testWidgets('leader row handles narrow label and signed int64 max without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currencySettingsProvider.overrideWithValue(MemoryCurrencySettings()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: 240,
                child: LeaderRow(
                  fillLeaderRemainder: true,
                  minimumLeaderWidth: 12,
                  label: Text('جمع'),
                  value: AmountText(
                    minor: 9223372036854775807,
                    direction: AmountDirection.debit,
                    size: AmountSize.l,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('جمع'), findsOneWidget);
    expect(find.byType(AmountText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leader row truncates long label with ellipsis', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: SizedBox(
              width: 220,
              child: LeaderRow(
                fillLeaderRemainder: true,
                minimumLeaderWidth: 16,
                label: Text('عنوان بسیار طولانی برای آزمون برش متن در ردیف رسید'),
                value: Text('۱۲۰,۰۰۰ ریال'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('۱۲۰,۰۰۰ ریال'), findsOneWidget);
  });
}
