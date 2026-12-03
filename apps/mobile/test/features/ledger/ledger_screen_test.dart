import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/features/ledger/data/smart_search_service.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/domain/money_format.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';
import 'package:smartfinance/features/monetization/pro_upgrade_sheet.dart';

void main() {
  test('MoneyFormat formats integer Rials to Tomans without floats', () {
    expect(
      MoneyFormat.formatTomans(2840000, direction: TransactionDirection.debit),
      '284,000- تومان'.replaceAllMapped(
        RegExp(r'\d'),
        (m) => MoneyFormat.toPersianDigits(m.group(0)!),
      ),
    );
    expect(
      MoneyFormat.formatTomans(550000000, direction: TransactionDirection.credit),
      '۵۵,۰۰۰,۰۰۰+ تومان',
    );
    expect(MoneyFormat.normalizeSearchText('كافه لمیز'), 'کافه لمیز');
  });

  test('SmartSearchService.scrubQuery removes PANs, IBANs, and phone numbers', () {
    const raw =
        'خرید کارت 6037-9918-1234-5678 شماره شبا IR120540102000000012345678 و تلفن 09123456789';
    final scrubbed = SmartSearchService.scrubQuery(raw);
    expect(scrubbed, isNot(contains('6037')));
    expect(scrubbed, isNot(contains('IR120540102000000012345678')));
    expect(scrubbed, isNot(contains('09123456789')));
    expect(scrubbed, contains('[CARD]'));
    expect(scrubbed, contains('[IBAN]'));
    expect(scrubbed, contains('[PHONE]'));
  });

  Widget buildLedgerApp() {
    return ProviderScope(
      child: MaterialApp(
        theme: ReceiptTheme.light(),
        home: const LedgerScreen(),
      ),
    );
  }

  testWidgets('LedgerScreen renders Jalali date groups and filters chips', (
    tester,
  ) async {
    await tester.pumpWidget(buildLedgerApp());
    await tester.pumpAndSettle();

    expect(find.text('دفتر تراکنش‌ها'), findsOneWidget);
    expect(find.text('امروز'), findsOneWidget);
    expect(find.text('دیروز'), findsOneWidget);
    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('کافه لمیز'), findsOneWidget);

    // Filter to income only
    await tester.tap(find.text('واریزها'));
    await tester.pumpAndSettle();

    expect(find.text('واریز حقوق ماهانه'), findsOneWidget);
    expect(find.text('اسنپ‌فود'), findsNothing);

    // Reset back to all
    await tester.tap(find.text('همه'));
    await tester.pumpAndSettle();

    // Local search
    await tester.enterText(find.byType(TextField), 'کافه');
    await tester.pumpAndSettle();

    expect(find.text('کافه لمیز'), findsOneWidget);
    expect(find.text('اسنپ‌فود'), findsNothing);
  });

  testWidgets('LedgerScreen Pro export button opens ProUpgradeSheet', (
    tester,
  ) async {
    await tester.pumpWidget(buildLedgerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('خروجی گزارش (Pro)'));
    await tester.pumpAndSettle();

    expect(
      find.text(ProUpgradeSheet.defaultExportLimitReason),
      findsOneWidget,
    );
  });
}
