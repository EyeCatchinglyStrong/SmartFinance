import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/features/monetization/pro_upgrade_sheet.dart';

void main() {
  Widget wrapWithApp(Widget child) {
    return MaterialApp(
      theme: ReceiptTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('ProUpgradeSheet renders triggerReason, pricing, and perks', (
    tester,
  ) async {
    const customReason = 'شما به سقف ۲ کارت نسخه رایگان رسیده‌اید';

    await tester.pumpWidget(
      wrapWithApp(
        const SingleChildScrollView(
          child: ProUpgradeSheet(triggerReason: customReason),
        ),
      ),
    );

    expect(find.text('ارتقا به نسخه حرفه‌ای (Pro)'), findsOneWidget);
    expect(find.text(customReason), findsOneWidget);
    expect(find.text('۹۹,۰۰۰ تومان/ماه'), findsOneWidget);
    expect(find.text('یا ۸۹۰,۰۰۰ تومان/سال'), findsOneWidget);
    expect(find.text('حداکثر ۲ کارت'), findsOneWidget);
    expect(find.text('حداکثر ۱ کیف پول'), findsOneWidget);
    expect(find.text('اتصال درگاه پرداخت در اسپرینت ۴'), findsOneWidget);
  });

  testWidgets('ProUpgradeSheet.show opens modal and CTA displays snackbar', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithApp(
        Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => ProUpgradeSheet.show(
                context,
                triggerReason: ProUpgradeSheet.defaultCryptoLimitReason,
              ),
              child: const Text('باز کردن'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('باز کردن'));
    await tester.pumpAndSettle();

    expect(
      find.text(ProUpgradeSheet.defaultCryptoLimitReason),
      findsOneWidget,
    );

    final ctaFinder = find.text('فعالسازی دوره آزمایشی ۱۴ روزه (به‌زودی)');
    await tester.ensureVisible(ctaFinder);
    await tester.pumpAndSettle();
    await tester.tap(ctaFinder);
    await tester.pumpAndSettle();

    expect(find.text(ProUpgradeSheet.ctaSnackbarMessage), findsOneWidget);
  });
}
