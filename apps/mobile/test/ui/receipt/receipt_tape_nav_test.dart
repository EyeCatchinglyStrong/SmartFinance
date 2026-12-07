import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/container/receipt_tape_nav.dart';

void main() {
  testWidgets('renders four labeled tabs with selected semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ReceiptTapeNav(currentIndex: 2, onTap: _noop),
        ),
      ),
    );
    for (var index = 0; index < ReceiptTapeNav.labels.length; index++) {
      expect(
        find.byKey(
          ValueKey(
            'receipt-tab-${['dashboard', 'ledger', 'budget', 'crypto'][index]}',
          ),
        ),
        findsOneWidget,
      );
    }
    final budget = tester.getSemantics(
      find.byKey(const ValueKey('receipt-tab-budget')),
    );
    expect(budget.label, 'بودجه');
    final data = budget.getSemanticsData();
    expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(data.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
  });
}

void _noop(int _) {}
