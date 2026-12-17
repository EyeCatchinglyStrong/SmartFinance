import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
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

  testWidgets('ReceiptDivider uses CalmTokens.line under Calm v2', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
        home: const Scaffold(
          body: SizedBox(
            width: 280,
            child: Column(
              children: [
                ReceiptDivider(),
                SizedBox(height: 8),
                ReceiptDivider(style: ReceiptDividerStyle.seal, height: 2),
              ],
            ),
          ),
        ),
      ),
    );

    final containers = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(ReceiptDivider),
            matching: find.byType(Container),
          ),
        )
        .toList();
    expect(containers, hasLength(2));
    for (final container in containers) {
      expect(container.color, CalmTokens.line);
    }
    expect(
      tester.getSize(find.byType(ReceiptDivider).first).height,
      1,
    );
    expect(
      tester.getSize(find.byType(ReceiptDivider).last).height,
      2,
    );
    expect(tester.takeException(), isNull);
  });
}
