import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/ui/receipt/data/bank_card_slip.dart';

void main() {
  testWidgets('Calm card uses a rounded surface and 38dp monogram', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: CalmTheme.light(),
          home: Scaffold(
            body: BankCardSlip.data(
              data: BankCardSlipData(
                kind: BankCardSlipKind.bankCard,
                bankOrMonogram: 'بانک آزمایشی',
                alias: 'کارت آزمایشی',
                lastFour: '۱۲۳۴',
              ),
            ),
          ),
        ),
      ),
    );
    // Locate the monogram by its enclosing fixed-size decoration.
    final badge = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.constraints ==
              const BoxConstraints.tightFor(width: 38, height: 38),
    );
    expect(badge, findsOneWidget);
    final surface = tester.widget<Container>(find.byType(Container).first);
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.color, CalmTokens.card);
    expect(decoration.borderRadius, BorderRadius.circular(CalmTokens.radius));
    expect(tester.takeException(), isNull);
  });
}
