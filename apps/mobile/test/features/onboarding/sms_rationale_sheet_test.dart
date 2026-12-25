import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/features/onboarding/sms_rationale_sheet.dart';

void main() {
  testWidgets('M03 SmsRationaleSheet renders RTL copy and fires callbacks', (
    tester,
  ) async {
    var granted = false;
    var manual = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: CalmTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SmsRationaleSheet(
              onGrantPermissions: () => granted = true,
              onContinueManual: () => manual = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('چرا به دسترسی پیامک نیاز داریم؟'), findsOneWidget);
    final body = find.descendant(
      of: find.byType(SmsRationaleSheet),
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.color == CalmTokens.card,
      ),
    );
    expect(body, findsOneWidget);
    await tester.tap(find.byKey(const Key('m03_grant_button')));
    expect(granted, isTrue);

    await tester.tap(find.byKey(const Key('m03_manual_button')));
    expect(manual, isTrue);
  });
}
