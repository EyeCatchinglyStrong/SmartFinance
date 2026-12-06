import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/surface/receipt_slip.dart';

void main() {
  testWidgets('slip keeps child within paper surface at narrow width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(280, 600));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReceiptSlip(edge: ReceiptEdge.both, child: Text('رسید')),
        ),
      ),
    );
    expect(find.text('رسید'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
