import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/ui/receipt/action/check_row.dart';
import 'package:smartfinance/ui/receipt/input/numeric_keypad.dart';
import 'package:smartfinance/ui/receipt/input/jalali_date_time_field.dart';
import 'package:smartfinance/ui/receipt/state/inline_error_banner.dart';

void main() {
  testWidgets('Calm calendar opens rounded sheet and confirms selected day', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 844);
    addTearDown(tester.view.reset);
    final initial = DateTime.utc(2025, 3, 18, 8);
    DateTime? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: CalmTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showJalaliPicker(
                  context,
                  value: initial,
                  min: DateTime.utc(2025, 3, 1),
                  max: DateTime.utc(2025, 4, 20),
                  clock: () => initial,
                );
              },
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
    expect(sheet.backgroundColor, CalmTokens.card);
    expect(
      (sheet.shape! as RoundedRectangleBorder).borderRadius,
      const BorderRadius.vertical(top: Radius.circular(CalmTokens.radiusSheet)),
    );
    await tester.ensureVisible(find.text('۲۹'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۲۹'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'تأیید و انتخاب'));
    await tester.pumpAndSettle();
    expect(result, DateTime.utc(2025, 3, 19, 8));
  });

  testWidgets('Calm shared controls retain actions and rounded surfaces', (
    tester,
  ) async {
    NumericKey? key;
    bool? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: CalmTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              NumericKeypad(
                variant: NumericKeypadVariant.amount,
                onKey: (k) => key = k,
              ),
              CheckRow(
                label: 'انتخاب',
                value: true,
                onChanged: (v) => selected = v,
              ),
              const InlineErrorBanner(message: 'خطای آزمایشی'),
            ],
          ),
        ),
      ),
    );
    final keys = tester.widgetList<Ink>(find.byType(Ink));
    expect(
      keys.any(
        (ink) =>
            ink.decoration is BoxDecoration &&
            (ink.decoration as BoxDecoration).borderRadius != null,
      ),
      isTrue,
    );
    final error = tester
        .widgetList<Container>(find.byType(Container))
        .where(
          (container) =>
              container.decoration is BoxDecoration &&
              (container.decoration as BoxDecoration).color == CalmTokens.red50,
        );
    expect(error, isNotEmpty);
    await tester.tap(find.text('۱'));
    expect(key, const NumericKey.digit(1));
    await tester.tap(find.text('انتخاب'));
    expect(selected, isFalse);
  });
}
