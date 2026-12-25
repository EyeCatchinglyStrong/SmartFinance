import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_filter_sheet.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';

LedgerTransaction _tx({
  required String id,
  required String accountId,
  required String categoryId,
  required TransactionDirection direction,
  required int amountMinor,
  required DateTime occurredAt,
  bool isInternalTransfer = false,
  List<LedgerSplitItem> splits = const [],
}) {
  return LedgerTransaction(
    id: id,
    accountId: accountId,
    accountTitle: accountId,
    merchant: 'فروشگاه $id',
    categoryId: categoryId,
    categoryLabelFa: categoryId,
    direction: direction,
    amountMinor: amountMinor,
    occurredAt: occurredAt,
    jalaliDayLabel: 'روز',
    jalaliDateText: 'روز',
    timeText: '۱۲:۰۰',
    source: TransactionSource.manual,
    level: ClassificationLevel.manual,
    modelId: 'local-manual',
    promptVersion: 'v1',
    confidencePercent: 100,
    isInternalTransfer: isInternalTransfer,
    splits: splits,
  );
}

void main() {
  group('008/T008 LedgerFilters matrix & query-param round-trip', () {
    // 1405-01-05 12:00 Tehran (+03:30) == 2026-03-25 08:30 UTC
    final nowUtc = jalaliToUtc(1405, 1, 5, hour: 12, minute: 0);

    test('Jalali preset date bounds handle Tehran midnight and Nowruz boundary', () {
      final todayRange = LedgerFilters.presetRange(
        LedgerDatePreset.today,
        nowUtc,
      )!;
      expect(toJalali(todayRange.start).year, 1405);
      expect(toJalali(todayRange.start).month, 1);
      expect(toJalali(todayRange.start).day, 5);

      // Transaction at 1405-01-05 00:05 Tehran (2026-03-24 20:35 UTC)
      final txTodayEarly = _tx(
        id: 't1',
        accountId: 'a1',
        categoryId: 'food',
        direction: TransactionDirection.debit,
        amountMinor: 100000,
        occurredAt: jalaliToUtc(1405, 1, 5, hour: 0, minute: 5),
      );
      // Transaction at 1405-01-04 23:55 Tehran (2026-03-24 20:25 UTC)
      final txYesterdayLate = _tx(
        id: 't2',
        accountId: 'a1',
        categoryId: 'food',
        direction: TransactionDirection.debit,
        amountMinor: 100000,
        occurredAt: jalaliToUtc(1405, 1, 4, hour: 23, minute: 55),
      );

      final todayFilter = LedgerFilters(
        preset: LedgerDatePreset.today,
        dates: todayRange,
      );
      expect(todayFilter.matches(txTodayEarly), isTrue);
      expect(todayFilter.matches(txYesterdayLate), isFalse);

      // Last month from 1405-01-05 -> Esfand 1404 (non-leap year: 29 days)
      final lastMonthRange = LedgerFilters.presetRange(
        LedgerDatePreset.lastMonth,
        nowUtc,
      )!;
      final lastMonthFilter = LedgerFilters(
        preset: LedgerDatePreset.lastMonth,
        dates: lastMonthRange,
      );
      final txEsfand1 = _tx(
        id: 'e1',
        accountId: 'a1',
        categoryId: 'food',
        direction: TransactionDirection.debit,
        amountMinor: 100000,
        occurredAt: jalaliToUtc(1404, 12, 1, hour: 0, minute: 1),
      );
      final txEsfand29 = _tx(
        id: 'e29',
        accountId: 'a1',
        categoryId: 'food',
        direction: TransactionDirection.debit,
        amountMinor: 100000,
        occurredAt: jalaliToUtc(1404, 12, 29, hour: 23, minute: 50),
      );
      final txBahman30 = _tx(
        id: 'b30',
        accountId: 'a1',
        categoryId: 'food',
        direction: TransactionDirection.debit,
        amountMinor: 100000,
        occurredAt: jalaliToUtc(1404, 11, 30, hour: 23, minute: 59),
      );
      expect(lastMonthFilter.matches(txEsfand1), isTrue);
      expect(lastMonthFilter.matches(txEsfand29), isTrue);
      expect(lastMonthFilter.matches(txBahman30), isFalse);
      expect(lastMonthFilter.matches(txTodayEarly), isFalse);

      // Last 7 days: 1404-12-28 .. 1405-01-05 (7 days inclusive)
      final sevenDaysFilter = LedgerFilters(
        preset: LedgerDatePreset.lastSevenDays,
        dates: LedgerFilters.presetRange(
          LedgerDatePreset.lastSevenDays,
          nowUtc,
        ),
      );
      expect(
        sevenDaysFilter.matches(
          _tx(
            id: 'd7',
            accountId: 'a1',
            categoryId: 'food',
            direction: TransactionDirection.debit,
            amountMinor: 100000,
            occurredAt: jalaliToUtc(1404, 12, 28, hour: 10, minute: 0),
          ),
        ),
        isTrue,
      );
      expect(
        sevenDaysFilter.matches(
          _tx(
            id: 'd8',
            accountId: 'a1',
            categoryId: 'food',
            direction: TransactionDirection.debit,
            amountMinor: 100000,
            occurredAt: jalaliToUtc(1404, 12, 27, hour: 23, minute: 59),
          ),
        ),
        isFalse,
      );

      // Last 3 months from Farvardin 1405 -> Bahman 1404 .. Farvardin 1405
      final threeMonthsFilter = LedgerFilters(
        preset: LedgerDatePreset.lastThreeMonths,
        dates: LedgerFilters.presetRange(
          LedgerDatePreset.lastThreeMonths,
          nowUtc,
        ),
      );
      expect(threeMonthsFilter.matches(txBahman30), isTrue);
      expect(
        threeMonthsFilter.matches(
          _tx(
            id: 'dey',
            accountId: 'a1',
            categoryId: 'food',
            direction: TransactionDirection.debit,
            amountMinor: 100000,
            occurredAt: jalaliToUtc(1404, 10, 30, hour: 12, minute: 0),
          ),
        ),
        isFalse,
      );
    });

    test('direction, multi-account, multi-category with splits, and amount bounds', () {
      final debitTx = _tx(
        id: 'd1',
        accountId: 'acc-1',
        categoryId: 'food.cafe',
        direction: TransactionDirection.debit,
        amountMinor: 2500000,
        occurredAt: nowUtc,
      );
      final splitTx = _tx(
        id: 's1',
        accountId: 'acc-2',
        categoryId: 'other',
        direction: TransactionDirection.debit,
        amountMinor: 6000000,
        occurredAt: nowUtc,
        splits: const [
          LedgerSplitItem(
            id: 'sp-1',
            categoryId: 'food.cafe',
            categoryLabelFa: 'کافه',
            amountMinor: 2000000,
          ),
          LedgerSplitItem(
            id: 'sp-2',
            categoryId: 'bills.internet',
            categoryLabelFa: 'اینترنت',
            amountMinor: 4000000,
          ),
        ],
      );
      final transferTx = _tx(
        id: 'x1',
        accountId: 'acc-1',
        categoryId: 'transfer',
        direction: TransactionDirection.debit,
        amountMinor: 5000000,
        occurredAt: nowUtc,
        isInternalTransfer: true,
      );

      // Direction excludes internal transfers from debit
      const debitOnly = LedgerFilters(direction: TransactionDirection.debit);
      expect(debitOnly.matches(debitTx), isTrue);
      expect(debitOnly.matches(transferTx), isFalse);

      const transferOnly = LedgerFilters(direction: TransactionDirection.transfer);
      expect(transferOnly.matches(transferTx), isTrue);
      expect(transferOnly.matches(debitTx), isFalse);

      // Multi-account + root category ('food' matches 'food.cafe' and split 'food.cafe')
      const matrix = LedgerFilters(
        accounts: {'acc-1', 'acc-2'},
        categories: {'food'},
        minimum: 2000000,
        maximum: 6000000,
      );
      expect(matrix.matches(debitTx), isTrue);
      expect(matrix.matches(splitTx), isTrue);
      expect(matrix.matches(transferTx), isFalse);
    });

    test('URL query-parameter round-trip preserves account, dir, cat, from, to, min, max, quick', () {
      final original = LedgerFilters(
        preset: LedgerDatePreset.custom,
        dates: DateTimeRange(
          start: DateTime.utc(2026, 3, 21),
          end: DateTime.utc(2026, 3, 25),
        ),
        direction: TransactionDirection.debit,
        accounts: const {'acc-2', 'acc-1'},
        categories: const {'food.cafe', 'bills'},
        minimum: 1500000,
        maximum: 9000000,
        quickFilter: LedgerQuickFilter.expenses,
      );

      final params = original.toQueryParameters();
      expect(params['account'], 'acc-1,acc-2');
      expect(params['dir'], 'debit');
      expect(params['cat'], 'bills,food.cafe');
      expect(params['min'], '1500000');
      expect(params['max'], '9000000');
      expect(params['quick'], 'expenses');
      expect(params['from'], isNotNull);
      expect(params['to'], isNotNull);

      final restored = LedgerFilters.fromQueryParameters(params, now: () => nowUtc);
      expect(restored.accounts, {'acc-1', 'acc-2'});
      expect(restored.direction, TransactionDirection.debit);
      expect(restored.categories, {'bills', 'food.cafe'});
      expect(restored.minimum, 1500000);
      expect(restored.maximum, 9000000);
      expect(restored.quickFilter, LedgerQuickFilter.expenses);
      expect(restored.dates?.start, DateTime.utc(2026, 3, 21));
      expect(restored.dates?.end, DateTime.utc(2026, 3, 25));

      final fromDeepLink = LedgerFilters.fromQueryParameters(
        const {'account': '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4b02'},
        now: () => nowUtc,
      );
      expect(fromDeepLink.accounts, {'0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4b02'});
    });
  });

  group('008/T008 M06 LedgerFilterSheet UI & LedgerScreen initialAccountId', () {
    testWidgets('M06 shows presets, excludes archived accounts, converts Toman/Rial bounds, live count & reset', (
      tester,
    ) async {
      final now = DateTime.now();
      final state = LedgerState(
        accounts: const [
          LedgerAccount(
            id: 'acc-active-1',
            title: 'کارت ملت (۱۱۱۱)',
            bankName: 'بانک ملت',
            maskedPan: '•••• ۱۱۱۱',
            balanceMinor: 10000000,
          ),
          LedgerAccount(
            id: 'acc-archived',
            title: 'کارت قدیمی بایگانی',
            bankName: 'بانک صادرات',
            maskedPan: '•••• ۹۹۹۹',
            balanceMinor: 0,
            isArchived: true,
          ),
        ],
        categories: const [
          LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
          LedgerCategory(id: 'bills', labelFa: 'قبوض', kind: 'expense'),
        ],
        transactions: [
          _tx(
            id: 'tx-1',
            accountId: 'acc-active-1',
            categoryId: 'food',
            direction: TransactionDirection.debit,
            amountMinor: 2500000, // 250,000 Toman
            occurredAt: now,
          ),
          _tx(
            id: 'tx-2',
            accountId: 'acc-active-1',
            categoryId: 'bills',
            direction: TransactionDirection.credit,
            amountMinor: 5000000, // 500,000 Toman
            occurredAt: now,
          ),
        ],
      );

      LedgerFilters? result;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.toman),
            ),
          ],
          child: MaterialApp(
            theme: CalmTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () async {
                      result = await showLedgerFilters(
                        context,
                        state,
                        const LedgerFilters(),
                      );
                    },
                    child: const Text('باز کردن فیلتر'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('باز کردن فیلتر'));
      await tester.pumpAndSettle();

      // Presets present
      expect(find.text('همه'), findsWidgets);
      expect(find.text('این ماه'), findsOneWidget);
      expect(find.text('ماه قبل'), findsOneWidget);
      expect(find.text('۳ ماه اخیر'), findsOneWidget);
      expect(find.text('۷ روز گذشته'), findsOneWidget);
      expect(find.text('امروز'), findsOneWidget);
      expect(find.text('انتخاب بازه'), findsOneWidget);

      // Archived account excluded
      expect(find.text('همه کارت‌ها و حساب‌ها'), findsOneWidget);
      expect(find.text('کارت ملت (۱۱۱۱)'), findsOneWidget);
      expect(find.text('کارت قدیمی بایگانی'), findsNothing);

      // Live count starts at 2
      expect(find.text('اعمال فیلترها (۲ تراکنش)'), findsOneWidget);

      // Scroll down to amount range section
      final sheetScrollable = find
          .descendant(
            of: find.byType(LedgerFilterSheetBody),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('حداقل (تومان)'),
        200,
        scrollable: sheetScrollable,
      );
      await tester.pumpAndSettle();

      // Enter 300,000 Toman minimum -> filters out 250,000 Toman tx, leaves 1 tx
      final minField = find.widgetWithText(TextField, 'حداقل (تومان)');
      expect(minField, findsOneWidget);
      await tester.enterText(minField, '300000');
      await tester.pumpAndSettle();

      expect(find.text('اعمال فیلترها (۱ تراکنش)'), findsOneWidget);

      // Reset clears fields & restores count to 2
      await tester.tap(find.text('بازنشانی'));
      await tester.pumpAndSettle();
      expect(find.text('اعمال فیلترها (۲ تراکنش)'), findsOneWidget);

      // Re-enter 200,000 Toman and select هزینه‌ها (debit)
      await tester.enterText(minField, '200000');
      await tester.scrollUntilVisible(
        find.text('هزینه‌ها'),
        -200,
        scrollable: sheetScrollable,
      );
      await tester.tap(find.text('هزینه‌ها'));
      await tester.pumpAndSettle();
      expect(find.text('اعمال فیلترها (۱ تراکنش)'), findsOneWidget);

      await tester.tap(find.text('اعمال فیلترها (۱ تراکنش)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.minimum, 2000000); // 200,000 Toman * 10 = 2,000,000 Rials
      expect(result!.direction, TransactionDirection.debit);
    });

    testWidgets('LedgerScreen initialAccountId applies account filter and syncs ledgerFilterProvider', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final bluId = container.read(ledgerProvider).accounts[1].id;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: CalmTheme.light(),
            home: LedgerScreen(initialAccountId: bluId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // BluBank transaction ('کافه لمیز') visible, Bank Mellat ('اسنپ‌فود') filtered out
      expect(find.text('کافه لمیز'), findsOneWidget);
      expect(find.text('اسنپ‌فود'), findsNothing);
      expect(container.read(ledgerFilterProvider).accounts, {bluId});
    });
  });
}
