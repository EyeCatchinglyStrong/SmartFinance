import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/crypto/wallet_field.dart';

void main() {
  for (final label in [true, false]) {
    testWidgets('reject before truncation, label=$label', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WalletField(
              controller: controller,
              isLabel: label,
              enabled: true,
            ),
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextField),
        List.filled(12, 'abandon').join(' '),
      );
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(find.text(WalletField.warning), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        label ? 'wallet' : '0x1234',
      );
      await tester.pump();
      expect(controller.text, isNotEmpty);
      expect(find.text(WalletField.warning), findsNothing);
    });
  }
}
