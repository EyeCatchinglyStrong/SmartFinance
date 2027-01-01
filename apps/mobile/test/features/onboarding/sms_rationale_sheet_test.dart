import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/features/onboarding/sms_rationale_sheet.dart';
import 'package:smartfinance/features/onboarding/sms_rationale_sheet_v2.dart';

void main() {
  testWidgets(
    'M03 V2 keeps bank senders readable and actions accessible on small screens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: CalmTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SmsRationaleSheetV2(
                examples: const [
                  (label: 'بانک نمونه', sender: 'SyntheticBank'),
                ],
                onGrant: () => fail('Back must not request SMS'),
                onClose: () => closed = true,
              ),
            ),
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.text('SyntheticBank')).textDirection,
        TextDirection.ltr,
      );
      await tester.tap(find.byKey(const Key('m03_back_button')));
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('M03 SmsRationaleSheet renders RTL copy and fires callbacks', (
    tester,
  ) async {
    var granted = false;
    var manual = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ReceiptTheme.light(),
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
    await tester.tap(find.byKey(const Key('m03_grant_button')));
    expect(granted, isTrue);

    await tester.tap(find.byKey(const Key('m03_manual_button')));
    expect(manual, isTrue);
  });
}
