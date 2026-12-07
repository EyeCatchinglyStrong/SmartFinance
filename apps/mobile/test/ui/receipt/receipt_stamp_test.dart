import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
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

  testWidgets('every stamp ink meets contrast on its rendered paper tint', (
    tester,
  ) async {
    for (final ink in ReceiptInk.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: ReceiptTokens.paper,
            body: ReceiptStamp(text: ink.name, ink: ink, rotation: 0),
          ),
        ),
      );

      final stamp = find.byType(ReceiptStamp);
      final text = tester.widget<Text>(
        find.descendant(of: stamp, matching: find.byType(Text)),
      );
      final outer = tester.widget<Container>(
        find.descendant(of: stamp, matching: find.byType(Container)).first,
      );
      final decoration = outer.decoration! as BoxDecoration;
      final renderedBackground = Color.alphaBlend(
        decoration.color!,
        ReceiptTokens.paper,
      );

      expect(
        _contrast(text.style!.color!, renderedBackground),
        greaterThanOrEqualTo(4.5),
        reason: '${ink.name} stamp text must contrast with its rendered tint',
      );
    }
  });

  testWidgets('stamp uses the approved 1px double-outline geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ReceiptStamp(text: 'مهر', rotation: 0)),
      ),
    );

    final containers = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(ReceiptStamp),
            matching: find.byType(Container),
          ),
        )
        .toList();
    final outer = containers.first;
    final inner = containers.last;
    final outerDecoration = outer.decoration! as BoxDecoration;
    final innerDecoration = inner.decoration! as BoxDecoration;

    expect(outerDecoration.border!.top.width, 1);
    expect(outer.padding, const EdgeInsets.all(1));
    expect(innerDecoration.border!.top.width, 1);
    expect(
      inner.padding,
      const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    );
  });
}

double _contrast(Color text, Color background) {
  final luminances = [text.computeLuminance(), background.computeLuminance()]
    ..sort();
  return (luminances.last + .05) / (luminances.first + .05);
}
