import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/action/receipt_button.dart';

void main() {
  testWidgets('button meets Android hit target and dispatches activation', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReceiptButton(label: 'ادامه', onPressed: () => taps++),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(ReceiptButton)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.text('ادامه'));
    expect(taps, 1);
  });
  testWidgets('loading button disables activation', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReceiptButton(
            label: 'ادامه',
            onPressed: () => taps++,
            loading: true,
          ),
        ),
      ),
    );
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
  });
}
