import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/transaction/presentation/manual_entry_screen.dart';

import '../../helpers/golden.dart';

void main() {
  group('S06 Calm v2 goldens', () {
    receiptGoldenTest(
      description: 'S06 clean',
      fileName: 's06_clean_calm_v2',
      builder: _goldenHost,
    );
    receiptGoldenTest(
      description: 'S06 filled expense',
      fileName: 's06_filled_calm_v2',
      builder: _goldenHost,
      whilePerforming: (tester) async {
        await tester.tap(find.text('۲'));
        await tester.tap(find.text('۵'));
        await tester.tap(find.text('۰۰۰'));
        await tester.pumpAndSettle();
        return null;
      },
    );
    receiptGoldenTest(
      description: 'S06 validation',
      fileName: 's06_validation_calm_v2',
      builder: _goldenHost,
      whilePerforming: (tester) async {
        await tester.scrollUntilVisible(
          find.text('ثبت و ذخیره در دفتر تراکنش‌ها'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('ثبت و ذخیره در دفتر تراکنش‌ها'));
        await tester.pumpAndSettle();
        return null;
      },
    );
    receiptGoldenTest(
      description: 'S06 transfer',
      fileName: 's06_transfer_calm_v2',
      builder: _goldenHost,
      whilePerforming: (tester) async {
        await tester.tap(find.text('انتقال بین حساب'));
        await tester.pumpAndSettle();
        return null;
      },
    );
  });

  Future<ProviderContainer> mount(WidgetTester tester) async {
    final container = ProviderContainer();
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
    return container;
  }

  Future<void> revealSave(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('ثبت و ذخیره در دفتر تراکنش‌ها'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('S06 clean and validation states are distinct', (tester) async {
    final container = await mount(tester);
    addTearDown(container.dispose);
    expect(find.text('مبلغ باید بزرگ‌تر از صفر ریال باشد.'), findsNothing);
    await revealSave(tester);
    await tester.tap(find.text('ثبت و ذخیره در دفتر تراکنش‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('مبلغ باید بزرگ‌تر از صفر ریال باشد.'), findsOneWidget);
    expect(container.read(ledgerProvider).transactions.length, greaterThan(0));
  });

  testWidgets('S06 saves an expense as an integer Rial debit', (tester) async {
    final container = await mount(tester);
    addTearDown(container.dispose);
    final initial = container.read(ledgerProvider).transactions.length;
    for (final key in ['۲', '۵', '۰۰۰']) {
      await tester.tap(find.text(key));
    }
    await revealSave(tester);
    await tester.tap(find.text('ثبت و ذخیره در دفتر تراکنش‌ها'));
    await tester.pumpAndSettle();
    final tx = container.read(ledgerProvider).transactions.first;
    expect(tx.direction, TransactionDirection.debit);
    expect(tx.amountMinor, 25000);
    expect(container.read(ledgerProvider).transactions, hasLength(initial + 1));
  });

  testWidgets(
    'S06 income and transfer modes expose the correct account controls',
    (tester) async {
      final container = await mount(tester);
      addTearDown(container.dispose);
      await tester.tap(find.text('واریز (درآمد)'));
      await tester.pumpAndSettle();
      expect(find.text('واریز (درآمد)'), findsOneWidget);

      await tester.tap(find.text('انتقال بین حساب'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('از حساب:'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('از حساب:'), findsOneWidget);
      expect(find.text('به حساب:'), findsOneWidget);
      final buttons = find.byType(TextButton);
      expect(buttons, findsWidgets);
    },
  );
}

Widget _goldenHost() => ProviderScope(
  child: MaterialApp(
    theme: CalmTheme.light(),
    home: ManualEntryScreen(clock: () => DateTime.utc(2026, 11, 6, 9, 30)),
  ),
);
