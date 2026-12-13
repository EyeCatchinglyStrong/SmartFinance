import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/transaction/presentation/manual_entry_screen.dart';
import 'package:smartfinance/features/transaction/presentation/transaction_detail_screen.dart';

void main() {
  testWidgets(
      'S05 TransactionDetailScreen renders AI provenance and integer split balance',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ReceiptTheme.light(),
          home: const TransactionDetailScreen(
            transactionId: '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4d01',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('پیامک بانکی'), findsOneWidget);
    expect(
      find.textContaining('multilingual-e5-small'),
      findsOneWidget,
    );
    expect(
      find.textContaining('۹۸٪'),
      findsOneWidget,
    );
    expect(
      find.textContaining('متن خام پیامک روی حافظه امن دستگاه باقی مانده است'),
      findsOneWidget,
    );

    await tester.tap(find.text('تقسیم مساوی به ۲ ردیف'));
    await tester.pumpAndSettle();

    expect(find.text('۰ تومان (تطبیق کامل)'), findsOneWidget);
  });

  testWidgets('S06 ManualEntryScreen rejects zero amount and saves valid int',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final initialCount = container.read(ledgerProvider).transactions.length;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ReceiptTheme.light(),
          home: const ManualEntryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Attempt save with 0 amount
    final saveFinder = find.text('ثبت و ذخیره در دفتر تراکنش‌ها');
    await tester.scrollUntilVisible(
      saveFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(saveFinder);
    await tester.pumpAndSettle();

    final errorFinder = find.text('مبلغ باید بزرگ‌تر از صفر ریال باشد.');
    await tester.scrollUntilVisible(
      errorFinder,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(errorFinder, findsOneWidget);
    expect(container.read(ledgerProvider).transactions.length, initialCount);

    // Enter 250,000 Rials (25,000 Tomans) via keypad (pinned near top beneath amount)
    for (final key in ['۲', '۵', '۰', '۰۰۰']) {
      final keyFinder = find.text(key);
      await tester.scrollUntilVisible(
        keyFinder,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(keyFinder);
      await tester.pumpAndSettle();
      await tester.tap(keyFinder);
    }
    await tester.pumpAndSettle();

    // Amount display stays pinned at the top, immediately visible without scrolling.
    expect(find.text('معادل: ۲۵,۰۰۰ تومان'), findsOneWidget);

    await tester.scrollUntilVisible(
      saveFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(saveFinder);
    await tester.pumpAndSettle();

    expect(
      container.read(ledgerProvider).transactions.length,
      initialCount + 1,
    );
    expect(
      container.read(ledgerProvider).transactions.first.amountMinor,
      250000,
    );
  });
}
