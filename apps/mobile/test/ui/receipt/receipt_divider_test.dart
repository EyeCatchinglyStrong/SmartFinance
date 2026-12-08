import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('ReceiptDivider renders all four styles cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            child: Column(
              children: [
                ReceiptDivider(style: ReceiptDividerStyle.dashed),
                SizedBox(height: 8),
                ReceiptDivider(style: ReceiptDividerStyle.dotted),
                SizedBox(height: 8),
                ReceiptDivider(style: ReceiptDividerStyle.total),
                SizedBox(height: 8),
                ReceiptDivider(style: ReceiptDividerStyle.seal),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ReceiptDivider), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
