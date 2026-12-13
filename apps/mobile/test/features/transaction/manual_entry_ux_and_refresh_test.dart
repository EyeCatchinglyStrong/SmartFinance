import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';
import 'package:smartfinance/features/transaction/presentation/manual_entry_screen.dart';

void main() {
  testWidgets('ManualEntryScreen keeps amount display visible while scrolled to numpad',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: CalmTheme.light(),
          home: const ManualEntryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Keypad is immediately visible directly beneath the pinned amount display.
    await tester.tap(find.text('۵'));
    await tester.tap(find.text('۰۰۰'));
    await tester.pumpAndSettle();

    // Amount display is immediately visible alongside the keypad.
    final amountFinder = find.text('معادل: ۵۰۰ تومان');
    expect(amountFinder, findsOneWidget);
    final rectBefore = tester.getRect(amountFinder);
    expect(rectBefore.top, greaterThanOrEqualTo(0));
    expect(rectBefore.bottom, lessThanOrEqualTo(844));

    // Even after scrolling all the way down to the save button, amount display stays pinned & visible.
    await tester.scrollUntilVisible(
      find.text('ثبت و ذخیره در دفتر تراکنش‌ها'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final rectAfter = tester.getRect(amountFinder);
    expect(rectAfter.top, greaterThanOrEqualTo(0));
    expect(rectAfter.bottom, lessThanOrEqualTo(844));
  });

  testWidgets('LedgerScreen pull-to-refresh preserves newly added manual transaction',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final now = DateTime.now();
    final newTx = LedgerTransaction(
      id: 'manual-refresh-regression-1',
      accountId: container.read(ledgerProvider).accounts.first.id,
      accountTitle: container.read(ledgerProvider).accounts.first.title,
      merchant: 'کافه تست رفرش',
      categoryId: 'food',
      categoryLabelFa: 'خوراک',
      direction: TransactionDirection.debit,
      amountMinor: 450000,
      occurredAt: now,
      jalaliDayLabel: 'امروز',
      jalaliDateText: 'امروز',
      timeText: '۱۲:۰۰',
      source: TransactionSource.manual,
      level: ClassificationLevel.manual,
      modelId: 'local-manual',
      promptVersion: 'v1',
      confidencePercent: 100,
    );

    await container.read(ledgerProvider.notifier).addTransaction(newTx);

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

    expect(find.text('کافه تست رفرش'), findsOneWidget);

    // Trigger refresh and verify the newly added transaction is NOT lost.
    await container.read(ledgerProvider.notifier).refresh();
    await tester.pumpAndSettle();

    expect(find.text('کافه تست رفرش'), findsOneWidget);
    expect(
      container.read(ledgerProvider).findById('manual-refresh-regression-1'),
      isNotNull,
    );
  });
}
