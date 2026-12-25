import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';

void main() {
  testWidgets('008/T015 LedgerScreen debounces search by 250 ms', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: CalmTheme.light(),
          home: const LedgerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('کافه لمیز'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'کافه');
    // At 100ms (< 250ms), list has not filtered yet
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('کافه لمیز'), findsOneWidget);

    // At 200ms total (< 250ms), still not filtered
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('اسنپ‌فود'), findsOneWidget);

    // Crossing 250ms triggers local search filter
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(find.text('کافه لمیز'), findsOneWidget);
    expect(find.text('اسنپ‌فود'), findsNothing);
  });

  testWidgets('008/T015 LedgerScreen supports Toman-aware amounts and Arabic/ZWNJ normalization', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(ledgerProvider.notifier).addTransaction(
          LedgerTransaction(
            id: 'norm-digikala',
            accountId: container.read(ledgerProvider).accounts.first.id,
            accountTitle: container.read(ledgerProvider).accounts.first.title,
            merchant: 'دیجی\u200cکالا',
            categoryId: 'shopping',
            categoryLabelFa: 'خرید',
            direction: TransactionDirection.debit,
            amountMinor: 7500000,
            occurredAt: DateTime.now(),
            jalaliDayLabel: 'امروز',
            jalaliDateText: 'امروز',
            timeText: '۱۱:۱۱',
            source: TransactionSource.manual,
            level: ClassificationLevel.manual,
            modelId: 'local-manual',
            promptVersion: 'v1',
            confidencePercent: 100,
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CalmTheme.light(),
          home: const LedgerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Toman scale word: "۲۸۴ هزار" matches اسنپ‌فود (2,840,000 Rials = 284,000 Toman)
    await tester.enterText(find.byType(TextField), '۲۸۴ هزار');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('کافه لمیز'), findsNothing);

    // Raw Toman digits: "284000" matches اسنپ‌فود
    await tester.enterText(find.byType(TextField), '284000');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('اسنپ‌فود'), findsOneWidget);
    expect(find.text('کافه لمیز'), findsNothing);

    // Arabic ي / ك without ZWNJ matches Persian دیجی‌کالا
    await tester.enterText(find.byType(TextField), 'ديجي كالا');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('دیجی\u200cکالا'), findsOneWidget);
    expect(find.text('اسنپ‌فود'), findsNothing);
  });
}
