import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('DeskBackground applies the desk token behind its child', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DeskBackground(
          child: Center(child: Text('رسید')),
        ),
      ),
    );

    final box = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(DeskBackground),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(box.color, ReceiptTokens.desk);
    expect(find.text('رسید'), findsOneWidget);
  });
}
