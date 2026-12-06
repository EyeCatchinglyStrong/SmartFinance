import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/data/receipt_stamp.dart';

void main() {
  testWidgets('stamp keeps Persian text visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ReceiptStamp(text: 'فقط‌خواندنی')),
      ),
    );
    expect(find.text('فقط‌خواندنی'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
