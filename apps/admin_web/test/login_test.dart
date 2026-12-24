import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfinance_admin/main.dart';

void main() {
  testWidgets('A01 is RTL and refuses empty credentials', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: Portal()));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(Form))),
      TextDirection.rtl,
    );
    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('مقدار نامعتبر است'), findsNWidgets(3));
  });
}
