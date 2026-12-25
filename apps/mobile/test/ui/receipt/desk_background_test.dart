import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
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

  testWidgets('DeskBackground applies CalmTokens.bg under Calm v2', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
        home: const DeskBackground(
          child: Center(child: Text('آرام')),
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
    expect(box.color, CalmTokens.bg);
    expect(find.text('آرام'), findsOneWidget);
  });
}
