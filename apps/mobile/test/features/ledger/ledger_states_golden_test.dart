import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/ledger_queries.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/ledger_storage.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/data/smart_search_service.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_filter_sheet.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';
import 'package:smartfinance/features/ledger/presentation/trash_page.dart';
import 'package:smartfinance/ui/receipt/state/empty_slip.dart';
import 'package:smartfinance/ui/receipt/state/skeleton_row.dart';

import '../../helpers/golden.dart';

class _GoldenSearchAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode({
        'filter': {
          'category_ids': ['food.cafe'],
          'merchants': ['کافه لمیز'],
          'direction': 'debit',
          'amount_min_minor': 2000000,
          'amount_max_minor': 0,
          'text_terms': [],
        },
        'explanation_fa': 'کافه، بالای ۲۰۰ هزار تومان',
        'confidence': 0.9,
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _EmptyLedgerNotifier extends LedgerNotifier {
  @override
  LedgerState build() => const LedgerState(
        accounts: [],
        categories: [
          LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
        ],
        transactions: [],
      );
}

class _DeterministicLedgerNotifier extends LedgerNotifier {
  _DeterministicLedgerNotifier(this._seed);
  final LedgerState _seed;

  @override
  LedgerState build() => _seed;
}

LedgerState _fixedGoldenState() {
  final fixed = DateTime.utc(2026, 11, 6, 10, 0);
  return LedgerState(
    accounts: const [
      LedgerAccount(
        id: 'acc-1',
        title: 'کارت ملت (۴۵۶۷)',
        bankName: 'بانک ملت',
        maskedPan: '•••• ۴۵۶۷',
        balanceMinor: 428500000,
      ),
      LedgerAccount(
        id: 'acc-2',
        title: 'بلوبانک (۸۸۱۲)',
        bankName: 'بلوبانک',
        maskedPan: '•••• ۸۸۱۲',
        balanceMinor: 124000000,
      ),
    ],
    categories: const [
      LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
      LedgerCategory(id: 'food.cafe', labelFa: 'کافه', kind: 'expense'),
      LedgerCategory(id: 'income.salary', labelFa: 'حقوق', kind: 'income'),
    ],
    transactions: [
      LedgerTransaction(
        id: 'tx-g1',
        accountId: 'acc-1',
        accountTitle: 'بانک ملت',
        merchant: 'اسنپ‌فود',
        categoryId: 'food',
        categoryLabelFa: 'خوراک',
        direction: TransactionDirection.debit,
        amountMinor: 4850000,
        occurredAt: fixed,
        jalaliDayLabel: 'امروز',
        jalaliDateText: 'امروز',
        timeText: '۱۴:۱۵',
        source: TransactionSource.sms,
        level: ClassificationLevel.embedding,
        modelId: 'e5-small',
        promptVersion: 'v1',
        confidencePercent: 95,
      ),
      LedgerTransaction(
        id: 'tx-g2',
        accountId: 'acc-2',
        accountTitle: 'بلوبانک',
        merchant: 'کافه لمیز',
        categoryId: 'food.cafe',
        categoryLabelFa: 'کافه',
        direction: TransactionDirection.debit,
        amountMinor: 2100000,
        occurredAt: fixed.subtract(const Duration(hours: 2)),
        jalaliDayLabel: 'امروز',
        jalaliDateText: 'امروز',
        timeText: '۱۱:۳۰',
        source: TransactionSource.sms,
        level: ClassificationLevel.dictionary,
        modelId: 'dict',
        promptVersion: 'v1',
        confidencePercent: 99,
      ),
      LedgerTransaction(
        id: 'tx-g3',
        accountId: 'acc-1',
        accountTitle: 'بانک ملت',
        merchant: 'حقوق آذر',
        categoryId: 'income.salary',
        categoryLabelFa: 'حقوق',
        direction: TransactionDirection.credit,
        amountMinor: 385000000,
        occurredAt: fixed.subtract(const Duration(days: 1)),
        jalaliDayLabel: 'دیروز',
        jalaliDateText: 'دیروز',
        timeText: '۰۹:۰۰',
        source: TransactionSource.sms,
        level: ClassificationLevel.deterministic,
        modelId: 're2',
        promptVersion: 'v1',
        confidencePercent: 100,
      ),
    ],
  );
}

Widget _calmGoldenHost(
  Widget child, {
  Key? scopeKey,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    key: scopeKey,
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(CurrencyMode.toman),
      ),
      ...overrides,
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      theme: CalmTheme.light(),
      builder: (context, inner) => Directionality(
        textDirection: TextDirection.rtl,
        child: inner!,
      ),
      home: child,
    ),
  );
}

void main() {
  group('008/T007/T017/T021 Ledger states & pagination behavior', () {
    AppDatabase? testDb;

    tearDown(() async {
      await testDb?.close();
      testDb = null;
    });

    testWidgets('shows loading skeleton while ledgerQueriesProvider is loading', (
      tester,
    ) async {
      await tester.pumpWidget(
        _calmGoldenHost(
          const LedgerScreen(),
          overrides: [
            ledgerQueriesProvider.overrideWithValue(const AsyncValue.loading()),
          ],
        ),
      );
      await tester.pump();

      expect(find.byType(SkeletonBox), findsWidgets);
    });

    testWidgets('distinguishes truly-empty ledger from filter no-results', (
      tester,
    ) async {
      // Truly empty
      await tester.pumpWidget(
        _calmGoldenHost(
          const LedgerScreen(),
          scopeKey: const ValueKey('scope-truly-empty'),
          overrides: [
            ledgerProvider.overrideWith(_EmptyLedgerNotifier.new),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('هنوز تراکنشی ثبت نشده است'), findsOneWidget);
      expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);

      // Filtered empty
      await tester.pumpWidget(
        _calmGoldenHost(
          const LedgerScreen(
            key: ValueKey('filtered-empty-ledger'),
            initialQueryParameters: {'min': '999999999'},
          ),
          scopeKey: const ValueKey('scope-filtered-empty'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptySlip), findsOneWidget);
      expect(find.text('هیچ تراکنشی مطابق فیلتر یافت نشد'), findsOneWidget);
      expect(find.text('حذف فیلترها و مشاهده همه'), findsOneWidget);
    });

    testWidgets('spend totals strip counts only matching split allocation under category filter and excludes internal/excluded', (
      tester,
    ) async {
      final now = DateTime.now();
      final splitState = LedgerState(
        accounts: const [
          LedgerAccount(
            id: 'acc-1',
            title: 'کارت ملت',
            bankName: 'بانک ملت',
            maskedPan: '•••• ۱۱۱۱',
            balanceMinor: 10000000,
          ),
        ],
        categories: const [
          LedgerCategory(id: 'food', labelFa: 'خوراک', kind: 'expense'),
          LedgerCategory(id: 'bills', labelFa: 'قبوض', kind: 'expense'),
        ],
        transactions: [
          LedgerTransaction(
            id: 'tx-split',
            accountId: 'acc-1',
            accountTitle: 'کارت ملت',
            merchant: 'خرید چندگانه',
            categoryId: 'other',
            categoryLabelFa: 'سایر',
            direction: TransactionDirection.debit,
            amountMinor: 6000000, // 600,000 Toman total
            occurredAt: now,
            jalaliDayLabel: 'امروز',
            jalaliDateText: 'امروز',
            timeText: '۱۲:۰۰',
            source: TransactionSource.manual,
            level: ClassificationLevel.manual,
            modelId: 'local',
            promptVersion: 'v1',
            confidencePercent: 100,
            splits: const [
              LedgerSplitItem(
                id: 'sp-1',
                categoryId: 'food',
                categoryLabelFa: 'خوراک',
                amountMinor: 2000000, // 200,000 Toman
              ),
              LedgerSplitItem(
                id: 'sp-2',
                categoryId: 'bills',
                categoryLabelFa: 'قبوض',
                amountMinor: 4000000,
              ),
            ],
          ),
          LedgerTransaction(
            id: 'tx-excluded',
            accountId: 'acc-1',
            accountTitle: 'کارت ملت',
            merchant: 'تراکنش مستثنا',
            categoryId: 'food',
            categoryLabelFa: 'خوراک',
            direction: TransactionDirection.debit,
            amountMinor: 9000000,
            occurredAt: now,
            jalaliDayLabel: 'امروز',
            jalaliDateText: 'امروز',
            timeText: '۱۱:۰۰',
            source: TransactionSource.manual,
            level: ClassificationLevel.manual,
            modelId: 'local',
            promptVersion: 'v1',
            confidencePercent: 100,
            isExcluded: true,
          ),
        ],
      );

      await tester.pumpWidget(
        _calmGoldenHost(
          const LedgerScreen(),
          overrides: [
            ledgerProvider.overrideWith(
              () => _DeterministicLedgerNotifier(splitState),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Select 'خوراک' chip -> split tx matches via food split (200,000 Toman), excluded ignored
      await tester.tap(find.text('خوراک').first);
      await tester.pumpAndSettle();

      expect(find.text('۲۰۰,۰۰۰'), findsOneWidget);
      expect(find.text('۶۰۰,۰۰۰'), findsNothing);
    });

    testWidgets('DB keyset pagination loads page 1 (100 rows) and fetches next page on scroll', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      testDb = db;

      final t0 = DateTime.utc(2026, 6, 1, 12, 0).millisecondsSinceEpoch;
      await tester.runAsync(() async {
        await AccountRepository(db, now: () => t0).create(
          id: 'acc-db',
          kind: 'card',
          bankId: 'mellat',
          last4: '1234',
          alias: 'کارت ملت',
          initialBalanceMinor: 100000000,
        );
        final txRepo = TransactionRepository(db, now: () => t0);
        for (var i = 0; i < 120; i++) {
          final ts = t0 + i * 60000;
          await txRepo.insertManual(
            TransactionsCompanion.insert(
              id: 'tx-page-${i.toString().padLeft(3, '0')}',
              accountId: const Value('acc-db'),
              occurredAt: ts,
              capturedAt: ts,
              amountMinor: 100000,
              direction: 'debit',
              type: 'purchase',
              merchantText: Value('پذیرنده شماره $i'),
              referenceCode: Value('ref-$i'),
              status: 'confirmed',
              source: 'manual',
              fingerprint: '',
              createdAt: ts,
              updatedAt: ts,
            ),
          );
        }
      });

      final queries = LedgerQueries(db, now: () => DateTime.utc(2026, 6, 2));
      await tester.pumpWidget(
        _calmGoldenHost(
          const LedgerScreen(),
          overrides: [
            ledgerQueriesProvider.overrideWithValue(AsyncValue.data(queries)),
          ],
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 20));
        if (find.text('پذیرنده شماره 119').evaluate().isNotEmpty) break;
      }

      // Page 1 newest row (119) is visible, row 0 is not yet loaded
      expect(find.text('پذیرنده شماره 119'), findsOneWidget);
      expect(find.text('پذیرنده شماره 0'), findsNothing);

      final listScrollable = find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first;
      final scrollableState = tester.state<ScrollableState>(listScrollable);
      scrollableState.position.jumpTo(scrollableState.position.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 20));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 20));
        scrollableState.position.jumpTo(
          scrollableState.position.maxScrollExtent,
        );
        if (find.text('پذیرنده شماره 0').evaluate().isNotEmpty) break;
      }

      expect(find.text('پذیرنده شماره 0'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('TrashPage renders deterministic days-left badge and strikethrough rows', (
      tester,
    ) async {
      final nowUtc = DateTime.utc(2026, 11, 20, 12, 0);
      final deletedYesterday = nowUtc.subtract(const Duration(days: 1));
      final deleted18DaysAgo = nowUtc.subtract(const Duration(days: 18));

      await tester.pumpWidget(
        _calmGoldenHost(
          const TrashPage(),
          overrides: [
            trashSupportedProvider.overrideWithValue(true),
            trashNowProvider.overrideWithValue(() => nowUtc),
            trashItemsProvider.overrideWith(
              (ref) => Stream.value([
                TrashedTransaction(
                  'tr-1',
                  'اسنپ‌فود (سفارش ناهار)',
                  284000,
                  deletedYesterday,
                ),
                TrashedTransaction(
                  'tr-2',
                  'واریز متفرقه کارت به کارت',
                  5000000,
                  deleted18DaysAgo,
                ),
              ]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('۲۹ روز باقی‌مانده'), findsOneWidget);
      expect(find.text('۱۲ روز باقی‌مانده'), findsOneWidget);
      expect(find.text('بازیابی'), findsNWidgets(2));
      expect(
        find.textContaining('۳۰ روز'),
        findsWidgets,
      );
    });
  });

  group('008/T007/T008/T017/T021 Alchemist Goldens (420px)', () {
    receiptGoldenTest(
      description: 'S04 loading skeleton Calm v2',
      fileName: 's04_loading_skeleton_v2',
      settle: false,
      builder: () => _calmGoldenHost(
        const LedgerScreen(),
        overrides: [
          ledgerQueriesProvider.overrideWithValue(const AsyncValue.loading()),
        ],
      ),
    );

    receiptGoldenTest(
      description: 'S04 truly empty ledger Calm v2',
      fileName: 's04_truly_empty_v2',
      builder: () => _calmGoldenHost(
        const LedgerScreen(),
        overrides: [
          ledgerProvider.overrideWith(_EmptyLedgerNotifier.new),
        ],
      ),
    );

    receiptGoldenTest(
      description: 'S04 filter empty state Calm v2',
      fileName: 's04_filter_empty_v2',
      builder: () => _calmGoldenHost(
        const LedgerScreen(
          initialQueryParameters: {'min': '999999999'},
        ),
        overrides: [
          ledgerProvider.overrideWith(
            () => _DeterministicLedgerNotifier(_fixedGoldenState()),
          ),
        ],
      ),
    );

    receiptGoldenTest(
      description: 'S04 populated ledger Calm v2',
      fileName: 's04_populated_v2',
      builder: () => _calmGoldenHost(
        const LedgerScreen(),
        overrides: [
          ledgerProvider.overrideWith(
            () => _DeterministicLedgerNotifier(_fixedGoldenState()),
          ),
        ],
      ),
    );

    receiptGoldenTest(
      description: 'S04 smart search chips and privacy notice Calm v2',
      fileName: 's04_smart_search_v2',
      builder: () {
        final dio = Dio()..httpClientAdapter = _GoldenSearchAdapter();
        return _calmGoldenHost(
          const LedgerScreen(),
          overrides: [
            ledgerProvider.overrideWith(
              () => _DeterministicLedgerNotifier(_fixedGoldenState()),
            ),
            smartSearchServiceProvider.overrideWithValue(
              SmartSearchService(dio),
            ),
          ],
        );
      },
      whilePerforming: (tester) async {
        await tester.enterText(
          find.byType(TextField),
          'کافه بالای ۲۰۰ هزار تومان',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('جستجوی هوشمند'));
        await tester.pumpAndSettle();
        return null;
      },
    );

    receiptGoldenTest(
      description: 'M06 advanced filter sheet Calm v2',
      fileName: 'm06_filter_sheet_v2',
      builder: () => _calmGoldenHost(
        Scaffold(
          backgroundColor: CalmTokens.bg,
          body: LedgerFilterSheetBody(
            ledger: _fixedGoldenState(),
            initial: const LedgerFilters(
              preset: LedgerDatePreset.thisMonth,
              direction: TransactionDirection.debit,
            ),
          ),
        ),
      ),
    );

    receiptGoldenTest(
      description: 'c08 trash page Calm v2',
      fileName: 'c08_trash_page_v2',
      builder: () {
        final nowUtc = DateTime.utc(2026, 11, 20, 12, 0);
        return _calmGoldenHost(
          const TrashPage(),
          overrides: [
            trashSupportedProvider.overrideWithValue(true),
            trashNowProvider.overrideWithValue(() => nowUtc),
            trashItemsProvider.overrideWith(
              (ref) => Stream.value([
                TrashedTransaction(
                  'tr-1',
                  'اسنپ‌فود (سفارش ناهار)',
                  284000,
                  nowUtc.subtract(const Duration(days: 1)),
                ),
                TrashedTransaction(
                  'tr-2',
                  'واریز متفرقه کارت به کارت',
                  5000000,
                  nowUtc.subtract(const Duration(days: 18)),
                ),
              ]),
            ),
          ],
        );
      },
    );
  });
}
