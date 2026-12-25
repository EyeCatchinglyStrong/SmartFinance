import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/ledger_queries.dart';
import 'package:smartfinance/data/local/repositories/account_repository.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Fixed UTC timestamps around Asia/Tehran (+03:30) day boundaries.
  final tDay1Early = DateTime.utc(2026, 3, 20, 10, 0, 0).millisecondsSinceEpoch;
  final tDay1BeforeMidnightTehran = DateTime.utc(
    2026,
    3,
    20,
    20,
    29,
    59,
    999,
  ).millisecondsSinceEpoch;
  final tDay2AtMidnightTehran = DateTime.utc(
    2026,
    3,
    20,
    20,
    30,
    0,
    0,
  ).millisecondsSinceEpoch;
  final tDay2Noon = DateTime.utc(2026, 3, 21, 8, 30, 0).millisecondsSinceEpoch;
  final tDay3Tie = DateTime.utc(2026, 3, 22, 12, 0, 0).millisecondsSinceEpoch;
  final tDay4Late = DateTime.utc(2026, 3, 25, 15, 0, 0).millisecondsSinceEpoch;

  Future<AppDatabase> seedMatrixDb() async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final accountRepo = AccountRepository(db, now: () => tDay1Early - 10000);
    await accountRepo.create(
      id: 'acc-card-1',
      kind: 'card',
      bankId: 'mellat',
      last4: '1111',
      alias: 'کارت ملت',
      initialBalanceMinor: 10000000,
    );
    await accountRepo.create(
      id: 'acc-card-2',
      kind: 'card',
      bankId: 'blu',
      last4: '2222',
      alias: 'بلوبانک',
      initialBalanceMinor: 5000000,
    );
    await accountRepo.create(
      id: 'acc-cash-1',
      kind: 'cash',
      alias: 'کیف پول',
      initialBalanceMinor: 1000000,
    );

    final txRepo = TransactionRepository(db, now: () => tDay4Late);
    final splitRepo = SplitRepository(db, now: () => tDay4Late);

    Future<void> addTx({
      required String id,
      required String accountId,
      required int occurredAt,
      required int amountMinor,
      required String direction,
      required String type,
      String? categoryId,
      String? merchantText,
      String? note,
      String? referenceCode,
      int isInternalTransfer = 0,
      String? transferGroupId,
      int isExcluded = 0,
      int? deletedAt,
    }) async {
      await txRepo.insertManual(
        TransactionsCompanion.insert(
          id: id,
          accountId: Value(accountId),
          occurredAt: occurredAt,
          capturedAt: occurredAt,
          amountMinor: amountMinor,
          direction: direction,
          type: type,
          categoryId: Value(categoryId),
          merchantText: Value(merchantText),
          note: Value(note),
          referenceCode: Value(referenceCode),
          isInternalTransfer: Value(isInternalTransfer),
          transferGroupId: Value(transferGroupId),
          isExcluded: Value(isExcluded),
          status: 'confirmed',
          source: 'manual',
          fingerprint: '',
          createdAt: occurredAt,
          updatedAt: occurredAt,
        ),
      );
      if (deletedAt != null) {
        await (db.update(db.transactions)..where((row) => row.id.equals(id)))
            .write(TransactionsCompanion(deletedAt: Value(deletedAt)));
      }
    }

    await addTx(
      id: 'tx-01',
      accountId: 'acc-card-1',
      occurredAt: tDay1Early,
      amountMinor: 250000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'food.groceries',
      merchantText: 'سوپرمارکت بهار',
      note: 'خرید شیر و نان',
      referenceCode: '1001',
    );
    await addTx(
      id: 'tx-02',
      accountId: 'acc-card-1',
      occurredAt: tDay1BeforeMidnightTehran,
      amountMinor: 150000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'food.cafe',
      merchantText: 'کافه یلدا',
      note: 'قهوه لاته',
      referenceCode: '1002',
    );
    await addTx(
      id: 'tx-03',
      accountId: 'acc-card-2',
      occurredAt: tDay2AtMidnightTehran,
      amountMinor: 400000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'transport.fuel',
      merchantText: 'جایگاه سوخت',
      note: 'بنزین',
      referenceCode: '1003',
    );
    await addTx(
      id: 'tx-04',
      accountId: 'acc-card-1',
      occurredAt: tDay2Noon,
      amountMinor: 12000000,
      direction: 'credit',
      type: 'salary',
      categoryId: 'income.salary',
      merchantText: 'شرکت آلفا',
      note: 'حقوق فروردین',
      referenceCode: '2001',
    );
    await addTx(
      id: 'tx-05',
      accountId: 'acc-cash-1',
      occurredAt: tDay2Noon,
      amountMinor: 500000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'food.groceries',
      merchantText: 'خرید روزانه',
    );
    await splitRepo.replaceSplits('tx-05', [
      TransactionSplitsCompanion.insert(
        id: 'sp-05a',
        transactionId: 'tx-05',
        categoryId: 'food.groceries',
        amountMinor: 300000,
        isBusiness: 0,
        note: const Value('نان'),
        sortOrder: 0,
        createdAt: tDay2Noon,
        updatedAt: tDay2Noon,
      ),
      TransactionSplitsCompanion.insert(
        id: 'sp-05b',
        transactionId: 'tx-05',
        categoryId: 'transport.ride_hailing',
        amountMinor: 200000,
        isBusiness: 0,
        note: const Value('اسنپ'),
        sortOrder: 1,
        createdAt: tDay2Noon,
        updatedAt: tDay2Noon,
      ),
    ]);

    // Parent category is 'other', splits are food.cafe + food.restaurant + bills.internet.
    await addTx(
      id: 'tx-06',
      accountId: 'acc-card-2',
      occurredAt: tDay3Tie,
      amountMinor: 600000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'other',
      merchantText: 'مجتمع تجاری',
    );
    await splitRepo.replaceSplits('tx-06', [
      TransactionSplitsCompanion.insert(
        id: 'sp-06a',
        transactionId: 'tx-06',
        categoryId: 'food.cafe',
        amountMinor: 220000,
        isBusiness: 0,
        note: const Value('کیک'),
        sortOrder: 0,
        createdAt: tDay3Tie,
        updatedAt: tDay3Tie,
      ),
      TransactionSplitsCompanion.insert(
        id: 'sp-06b',
        transactionId: 'tx-06',
        categoryId: 'food.restaurant',
        amountMinor: 180000,
        isBusiness: 0,
        note: const Value('ناهار'),
        sortOrder: 1,
        createdAt: tDay3Tie,
        updatedAt: tDay3Tie,
      ),
      TransactionSplitsCompanion.insert(
        id: 'sp-06c',
        transactionId: 'tx-06',
        categoryId: 'bills.internet',
        amountMinor: 200000,
        isBusiness: 0,
        note: const Value('بسته اینترنت'),
        sortOrder: 2,
        createdAt: tDay3Tie,
        updatedAt: tDay3Tie,
      ),
    ]);

    await addTx(
      id: 'tx-07',
      accountId: 'acc-card-1',
      occurredAt: tDay3Tie,
      amountMinor: 350000,
      direction: 'credit',
      type: 'refund',
      categoryId: 'income.refund',
      merchantText: 'دیجی\u200cکالا',
      note: 'مرجوعی',
    );
    await addTx(
      id: 'tx-08',
      accountId: 'acc-card-2',
      occurredAt: tDay3Tie,
      amountMinor: 900000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'shopping.online',
      // Arabic ي and ك to verify search normalization.
      merchantText: 'ديجي كالا',
      note: 'هدفون',
    );
    await addTx(
      id: 'tx-09-out',
      accountId: 'acc-card-1',
      occurredAt: tDay3Tie,
      amountMinor: 1000000,
      direction: 'debit',
      type: 'transfer_out',
      categoryId: 'transfer',
      isInternalTransfer: 1,
      transferGroupId: 'grp-9',
      merchantText: 'انتقال بین حساب',
    );
    await addTx(
      id: 'tx-09-in',
      accountId: 'acc-card-2',
      occurredAt: tDay3Tie,
      amountMinor: 1000000,
      direction: 'credit',
      type: 'transfer_in',
      categoryId: 'transfer',
      isInternalTransfer: 1,
      transferGroupId: 'grp-9',
      merchantText: 'انتقال بین حساب',
    );
    await addTx(
      id: 'tx-10',
      accountId: 'acc-card-1',
      occurredAt: tDay4Late,
      amountMinor: 750000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'food.restaurant',
      isExcluded: 1,
      merchantText: 'رستوران شرکت',
      note: 'مستثنی از آمار',
    );
    await addTx(
      id: 'tx-11',
      accountId: 'acc-card-2',
      occurredAt: tDay4Late,
      amountMinor: 800000,
      direction: 'credit',
      type: 'other',
      categoryId: 'income.gift',
      isExcluded: 1,
      merchantText: 'هدیه مستثنی',
    );
    await addTx(
      id: 'tx-12',
      accountId: 'acc-card-1',
      occurredAt: tDay4Late,
      amountMinor: 999000,
      direction: 'debit',
      type: 'purchase',
      categoryId: 'food.groceries',
      merchantText: 'تراکنش حذف شده',
      deletedAt: tDay4Late + 1000,
    );
    await addTx(
      id: 'tx-13',
      accountId: 'acc-cash-1',
      occurredAt: tDay4Late,
      amountMinor: 450000,
      direction: 'debit',
      type: 'transfer_out',
      categoryId: 'transfer',
      isInternalTransfer: 0,
      merchantText: 'انتقال خارجی',
    );

    return db;
  }

  group('LedgerQuery value semantics', () {
    test(
      'supports equality, hashCode, and copyWith clearing nullable fields',
      () {
        const base = LedgerQuery(
          startOccurredAt: 100,
          endOccurredAt: 200,
          direction: TransactionDirection.debit,
          accountIds: {'a1', 'a2'},
          categoryIds: {'food', 'bills'},
          amountMinMinor: 1000,
          amountMaxMinor: 5000,
          searchText: 'کافه',
          pageSize: 50,
          cursor: LedgerCursor(150, 'tx-1'),
        );
        const same = LedgerQuery(
          startOccurredAt: 100,
          endOccurredAt: 200,
          direction: TransactionDirection.debit,
          accountIds: {'a2', 'a1'},
          categoryIds: {'bills', 'food'},
          amountMinMinor: 1000,
          amountMaxMinor: 5000,
          searchText: 'کافه',
          pageSize: 50,
          cursor: LedgerCursor(150, 'tx-1'),
        );
        expect(base, same);
        expect(base.hashCode, same.hashCode);

        final cleared = base.copyWith(
          startOccurredAt: null,
          endOccurredAt: null,
          direction: null,
          amountMinMinor: null,
          amountMaxMinor: null,
          searchText: null,
          cursor: null,
        );
        expect(cleared.startOccurredAt, isNull);
        expect(cleared.endOccurredAt, isNull);
        expect(cleared.direction, isNull);
        expect(cleared.amountMinMinor, isNull);
        expect(cleared.amountMaxMinor, isNull);
        expect(cleared.searchText, isNull);
        expect(cleared.cursor, isNull);
        expect(cleared.accountIds, {'a1', 'a2'});
        expect(cleared.categoryIds, {'food', 'bills'});
        expect(cleared.pageSize, 50);
      },
    );
  });

  group('LedgerQueries 40-case filter and totals matrix', () {
    final matrix =
        <
          ({
            String name,
            LedgerQuery query,
            List<String> expectedIds,
            int expectedSpendMinor,
            int expectedIncomeMinor,
            int expectedMatchCount,
          })
        >[
          (
            name: '01: default empty query shows 12 visible rows, excludes transfer credit & deleted',
            query: const LedgerQuery(),
            expectedIds: [
              'tx-13',
              'tx-11',
              'tx-10',
              'tx-09-out',
              'tx-08',
              'tx-07',
              'tx-06',
              'tx-05',
              'tx-04',
              'tx-03',
              'tx-02',
              'tx-01',
            ],
            // Debits (non-excluded, non-internal): tx-01(250k)+tx-02(150k)+tx-03(400k)+tx-05(500k)+tx-06(600k)+tx-08(900k)+tx-13(450k) = 3,250,000
            expectedSpendMinor: 3250000,
            // Credits (non-excluded, non-internal): tx-04(12,000k)+tx-07(350k) = 12,350,000
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 12,
          ),
          (
            name: '02: startOccurredAt inclusive bound at Tehran midnight',
            query: LedgerQuery(startOccurredAt: tDay2AtMidnightTehran),
            expectedIds: [
              'tx-13',
              'tx-11',
              'tx-10',
              'tx-09-out',
              'tx-08',
              'tx-07',
              'tx-06',
              'tx-05',
              'tx-04',
              'tx-03',
            ],
            expectedSpendMinor: 2850000,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 10,
          ),
          (
            name: '03: endOccurredAt inclusive bound right before Tehran midnight',
            query: LedgerQuery(endOccurredAt: tDay1BeforeMidnightTehran),
            expectedIds: ['tx-02', 'tx-01'],
            expectedSpendMinor: 400000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '04: exact single timestamp range on tie bucket',
            query: LedgerQuery(
              startOccurredAt: tDay3Tie,
              endOccurredAt: tDay3Tie,
            ),
            expectedIds: ['tx-09-out', 'tx-08', 'tx-07', 'tx-06'],
            expectedSpendMinor: 1500000,
            expectedIncomeMinor: 350000,
            expectedMatchCount: 4,
          ),
          (
            name: '05: inverted date range returns empty',
            query: LedgerQuery(
              startOccurredAt: tDay4Late,
              endOccurredAt: tDay1Early,
            ),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name: '06: date range Day2 only',
            query: LedgerQuery(
              startOccurredAt: tDay2AtMidnightTehran,
              endOccurredAt: tDay2Noon,
            ),
            expectedIds: ['tx-05', 'tx-04', 'tx-03'],
            expectedSpendMinor: 900000,
            expectedIncomeMinor: 12000000,
            expectedMatchCount: 3,
          ),
          (
            name: '07: direction debit excludes internal transfer & credits',
            query: const LedgerQuery(direction: TransactionDirection.debit),
            expectedIds: [
              'tx-13',
              'tx-10',
              'tx-08',
              'tx-06',
              'tx-05',
              'tx-03',
              'tx-02',
              'tx-01',
            ],
            expectedSpendMinor: 3250000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 8,
          ),
          (
            name: '08: direction credit excludes internal transfer credit half',
            query: const LedgerQuery(direction: TransactionDirection.credit),
            expectedIds: ['tx-11', 'tx-07', 'tx-04'],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 3,
          ),
          (
            name: '09: direction transfer returns only visible internal transfer leg with 0 totals',
            query: const LedgerQuery(direction: TransactionDirection.transfer),
            expectedIds: ['tx-09-out'],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '10: single bank card account filter (acc-card-1)',
            query: const LedgerQuery(accountIds: {'acc-card-1'}),
            expectedIds: [
              'tx-10',
              'tx-09-out',
              'tx-07',
              'tx-04',
              'tx-02',
              'tx-01',
            ],
            expectedSpendMinor: 400000,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 6,
          ),
          (
            name: '11: single bank card account filter (acc-card-2)',
            query: const LedgerQuery(accountIds: {'acc-card-2'}),
            expectedIds: ['tx-11', 'tx-09-in', 'tx-08', 'tx-06', 'tx-03'],
            expectedSpendMinor: 1900000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 5,
          ),
          (
            name: '12: single cash account filter (acc-cash-1)',
            query: const LedgerQuery(accountIds: {'acc-cash-1'}),
            expectedIds: ['tx-13', 'tx-05'],
            expectedSpendMinor: 950000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '13: multi-account filter (acc-card-1 + acc-cash-1)',
            query: const LedgerQuery(accountIds: {'acc-card-1', 'acc-cash-1'}),
            expectedIds: [
              'tx-13',
              'tx-10',
              'tx-09-out',
              'tx-07',
              'tx-05',
              'tx-04',
              'tx-02',
              'tx-01',
            ],
            expectedSpendMinor: 1350000,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 8,
          ),
          (
            name: '14: nonexistent account returns empty',
            query: const LedgerQuery(accountIds: {'acc-missing'}),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name: '15: leaf category food.groceries sums only matching split allocation on tx-05',
            query: const LedgerQuery(categoryIds: {'food.groceries'}),
            expectedIds: ['tx-05', 'tx-01'],
            // tx-01 (250k) + sp-05a (300k)
            expectedSpendMinor: 550000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '16: leaf category food.cafe sums only matching split allocation on tx-06',
            query: const LedgerQuery(categoryIds: {'food.cafe'}),
            expectedIds: ['tx-06', 'tx-02'],
            // tx-02 (150k) + sp-06a (220k)
            expectedSpendMinor: 370000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '17: root category food matches all food.* leaves and aggregates multi-split tx-06 once',
            query: const LedgerQuery(categoryIds: {'food'}),
            expectedIds: ['tx-10', 'tx-06', 'tx-05', 'tx-02', 'tx-01'],
            // tx-01(250k) + tx-02(150k) + sp-05a(300k) + sp-06a(220k)+sp-06b(180k) + tx-10(excluded=0) = 1,100,000
            expectedSpendMinor: 1100000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 5,
          ),
          (
            name: '18: root category other does NOT match tx-06 because tx-06 has splits',
            query: const LedgerQuery(categoryIds: {'other'}),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name:
                '19: overlapping root + leaf categoryIds does NOT double count',
            query: const LedgerQuery(categoryIds: {'food', 'food.cafe'}),
            expectedIds: ['tx-10', 'tx-06', 'tx-05', 'tx-02', 'tx-01'],
            expectedSpendMinor: 1100000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 5,
          ),
          (
            name: '20: multi-category across food.cafe and bills',
            query: const LedgerQuery(categoryIds: {'food.cafe', 'bills'}),
            expectedIds: ['tx-06', 'tx-02'],
            // tx-02(150k) + sp-06a(220k) + sp-06c(200k)
            expectedSpendMinor: 570000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '21: root category income matches salary, refund, and excluded gift',
            query: const LedgerQuery(categoryIds: {'income'}),
            expectedIds: ['tx-11', 'tx-07', 'tx-04'],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 3,
          ),
          (
            name: '22: root category transport matches tx-03 and tx-05 split sp-05b only',
            query: const LedgerQuery(categoryIds: {'transport'}),
            expectedIds: ['tx-05', 'tx-03'],
            // tx-03(400k) + sp-05b(200k)
            expectedSpendMinor: 600000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '23: root category transfer matches internal and external transfers, spend excludes internal',
            query: const LedgerQuery(categoryIds: {'transfer'}),
            expectedIds: ['tx-13', 'tx-09-out'],
            expectedSpendMinor: 450000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 2,
          ),
          (
            name: '24: unused category health returns empty',
            query: const LedgerQuery(categoryIds: {'health'}),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name: '25: category food + acc-card-2 matches only tx-06 with split spend 400k',
            query: const LedgerQuery(
              accountIds: {'acc-card-2'},
              categoryIds: {'food'},
            ),
            expectedIds: ['tx-06'],
            expectedSpendMinor: 400000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '26: amountMinMinor inclusive bound at 750000 Rials',
            query: const LedgerQuery(amountMinMinor: 750000),
            expectedIds: ['tx-11', 'tx-10', 'tx-09-out', 'tx-08', 'tx-04'],
            expectedSpendMinor: 900000,
            expectedIncomeMinor: 12000000,
            expectedMatchCount: 5,
          ),
          (
            name: '27: amountMaxMinor inclusive bound at 350000 Rials',
            query: const LedgerQuery(amountMaxMinor: 350000),
            expectedIds: ['tx-07', 'tx-02', 'tx-01'],
            expectedSpendMinor: 400000,
            expectedIncomeMinor: 350000,
            expectedMatchCount: 3,
          ),
          (
            name: '28: exact amount range 250000..250000 Rials',
            query: const LedgerQuery(
              amountMinMinor: 250000,
              amountMaxMinor: 250000,
            ),
            expectedIds: ['tx-01'],
            expectedSpendMinor: 250000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '29: Toman-converted amount range (40,000..60,000 Toman -> 400,000..600,000 Rials)',
            query: const LedgerQuery(
              amountMinMinor: 40000 * 10,
              amountMaxMinor: 60000 * 10,
            ),
            expectedIds: ['tx-13', 'tx-06', 'tx-05', 'tx-03'],
            expectedSpendMinor: 1950000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 4,
          ),
          (
            name: '30: inverted amount range returns empty',
            query: const LedgerQuery(
              amountMinMinor: 500000,
              amountMaxMinor: 200000,
            ),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name: '31: searchText Persian merchant substring prefix',
            query: const LedgerQuery(searchText: 'بهار'),
            expectedIds: ['tx-01'],
            expectedSpendMinor: 250000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '32: searchText normalizes Arabic ي/ك and ZWNJ across tx-07 and tx-08',
            query: const LedgerQuery(searchText: 'دیجی کالا'),
            expectedIds: ['tx-08', 'tx-07'],
            expectedSpendMinor: 900000,
            expectedIncomeMinor: 350000,
            expectedMatchCount: 2,
          ),
          (
            name: '33: searchText matches split note via FTS triggers',
            query: const LedgerQuery(searchText: 'اسنپ'),
            expectedIds: ['tx-05'],
            expectedSpendMinor: 500000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '34: searchText matches Rial amount with Persian digits and separators',
            query: const LedgerQuery(searchText: '۲۵۰٬۰۰۰'),
            expectedIds: ['tx-01'],
            expectedSpendMinor: 250000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '35: searchText matches Toman amount (25,000 Toman -> 250,000 Rials)',
            query: const LedgerQuery(searchText: '25,000'),
            expectedIds: ['tx-01'],
            expectedSpendMinor: 250000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
          (
            name: '36: searchText whitespace-only behaves as unfiltered',
            query: const LedgerQuery(searchText: '   '),
            expectedIds: [
              'tx-13',
              'tx-11',
              'tx-10',
              'tx-09-out',
              'tx-08',
              'tx-07',
              'tx-06',
              'tx-05',
              'tx-04',
              'tx-03',
              'tx-02',
              'tx-01',
            ],
            expectedSpendMinor: 3250000,
            expectedIncomeMinor: 12350000,
            expectedMatchCount: 12,
          ),
          (
            name: '37: searchText punctuation-only returns empty safely',
            query: const LedgerQuery(searchText: '---'),
            expectedIds: [],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 0,
            expectedMatchCount: 0,
          ),
          (
            name: '38: searchText + direction + categoryIds combined',
            query: const LedgerQuery(
              searchText: 'دیجی کالا',
              direction: TransactionDirection.credit,
              categoryIds: {'income'},
            ),
            expectedIds: ['tx-07'],
            expectedSpendMinor: 0,
            expectedIncomeMinor: 350000,
            expectedMatchCount: 1,
          ),
          (
            name: '39: excluded transactions in Day4 are counted in matchCount but excluded from spend/income',
            query: LedgerQuery(startOccurredAt: tDay4Late),
            expectedIds: ['tx-13', 'tx-11', 'tx-10'],
            expectedSpendMinor: 450000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 3,
          ),
          (
            name:
                '40: searchText + split category filter uses split spend only',
            query: const LedgerQuery(
              searchText: 'اسنپ',
              categoryIds: {'transport'},
            ),
            expectedIds: ['tx-05'],
            expectedSpendMinor: 200000,
            expectedIncomeMinor: 0,
            expectedMatchCount: 1,
          ),
        ];

    for (final c in matrix) {
      test(c.name, () async {
        final db = await seedMatrixDb();
        final queries = LedgerQueries(db);

        final page = await queries.fetchPage(c.query);
        final totals = await queries.fetchTotals(c.query);

        expect(
          page.rows.map((r) => r.transaction.id).toList(),
          c.expectedIds,
          reason: 'page IDs mismatch for ${c.name}',
        );
        expect(totals.spendMinor, c.expectedSpendMinor, reason: c.name);
        expect(totals.incomeMinor, c.expectedIncomeMinor, reason: c.name);
        expect(totals.matchCount, c.expectedMatchCount, reason: c.name);
      });
    }
  });

  group('Tehran-day grouping & keyset paging', () {
    test('computes tehranDay in SQL across 20:29:59Z vs 20:30:00Z UTC+03:30 boundary', () async {
      final db = await seedMatrixDb();
      final queries = LedgerQueries(db);

      final page = await queries.fetchPage(
        LedgerQuery(startOccurredAt: tDay1Early, endOccurredAt: tDay2Noon),
      );

      final byId = {for (final r in page.rows) r.transaction.id: r.tehranDay};
      expect(byId['tx-01'], '2026-03-20');
      expect(byId['tx-02'], '2026-03-20');
      expect(byId['tx-03'], '2026-03-21');
      expect(byId['tx-04'], '2026-03-21');
      expect(byId['tx-05'], '2026-03-21');
    });

    test('keyset paging walks all 12 rows cleanly across occurred_at ties with pageSize 3', () async {
      final db = await seedMatrixDb();
      final queries = LedgerQueries(db);

      final collected = <String>[];
      LedgerCursor? cursor;
      var pages = 0;

      while (true) {
        final page = await queries.fetchPage(
          LedgerQuery(pageSize: 3, cursor: cursor),
        );
        pages++;
        collected.addAll(page.rows.map((r) => r.transaction.id));
        if (!page.hasMore) {
          expect(page.nextCursor, isNull);
          break;
        }
        expect(page.nextCursor, isNotNull);
        cursor = page.nextCursor;
      }

      expect(pages, 4);
      expect(collected, [
        'tx-13',
        'tx-11',
        'tx-10',
        'tx-09-out',
        'tx-08',
        'tx-07',
        'tx-06',
        'tx-05',
        'tx-04',
        'tx-03',
        'tx-02',
        'tx-01',
      ]);
    });

    test(
      'merchant filtering constrains pagination, count, and spend',
      () async {
        final queries = LedgerQueries(await seedMatrixDb());
        const filter = LedgerQuery(
          merchants: {'ديجي كالا', 'یلدا'},
          direction: TransactionDirection.debit,
          pageSize: 1,
        );
        final page = await queries.fetchPage(filter);
        final totals = await queries.fetchTotals(filter);

        expect(page.rows.single.transaction.id, 'tx-08');
        expect(page.hasMore, isTrue);
        expect(totals.matchCount, 2);
        expect(totals.spendMinor, 1050000);
      },
    );

    test(
      'SQL amount search understands Rial, Toman, and decimal scales',
      () async {
        final queries = LedgerQueries(await seedMatrixDb());
        for (final text in [
          '۲۵ هزار تومان',
          '۲۵۰ هزار ریال',
          '۰٫۰۲۵ میلیون تومان',
        ]) {
          final filter = LedgerQuery(searchText: text);
          final page = await queries.fetchPage(filter);
          final totals = await queries.fetchTotals(filter);
          expect(page.rows.single.transaction.id, 'tx-01', reason: text);
          expect(totals.spendMinor, 250000, reason: text);
        }
      },
    );

    test('destination account history retains the incoming transfer', () async {
      final queries = LedgerQueries(await seedMatrixDb());
      const filter = LedgerQuery(
        direction: TransactionDirection.transfer,
        accountIds: {'acc-card-2'},
      );
      final page = await queries.fetchPage(filter);
      final totals = await queries.fetchTotals(filter);
      expect(page.rows.single.transaction.id, 'tx-09-in');
      expect(totals.matchCount, 1);
      expect(totals.spendMinor, 0);
      expect(totals.incomeMinor, 0);
    });

    test('a transfer credit stays visible when its debit falls outside the date filter', () async {
      final db = await seedMatrixDb();
      await (db.update(db.transactions)
            ..where((row) => row.id.equals('tx-09-out')))
          .write(TransactionsCompanion(occurredAt: Value(tDay3Tie - 1)));
      final queries = LedgerQueries(db);
      final filter = LedgerQuery(
        direction: TransactionDirection.transfer,
        startOccurredAt: tDay3Tie,
      );
      final page = await queries.fetchPage(filter);
      final totals = await queries.fetchTotals(filter);
      expect(page.rows.single.transaction.id, 'tx-09-in');
      expect(totals.matchCount, 1);
    });

    test(
      'a canonical merchant key matches a different displayed label',
      () async {
        final db = await seedMatrixDb();
        await (db.update(
          db.transactions,
        )..where((row) => row.id.equals('tx-08'))).write(
          const TransactionsCompanion(merchantKey: Value('shop-demo')),
        );
        final queries = LedgerQueries(db);
        const filter = LedgerQuery(
          merchants: {'عنوان متفاوت فروشگاه'},
          merchantKeys: {'shop-demo'},
        );
        expect(
          (await queries.fetchPage(filter)).rows.single.transaction.id,
          'tx-08',
        );
        expect((await queries.fetchTotals(filter)).spendMinor, 900000);
      },
    );

    test(
      'watchPage and watchTotals emit updated results when transactions change',
      () async {
        final db = await seedMatrixDb();
        final queries = LedgerQueries(db);
        final txRepo = TransactionRepository(db, now: () => tDay4Late + 5000);

        final pageEvents = <List<String>>[];
        final totalEvents = <LedgerTotals>[];
        final pageSub = queries
            .watchPage(const LedgerQuery(accountIds: {'acc-cash-1'}))
            .listen(
              (page) => pageEvents.add(
                page.rows.map((r) => r.transaction.id).toList(),
              ),
            );
        final totalSub = queries
            .watchTotals(const LedgerQuery(accountIds: {'acc-cash-1'}))
            .listen(totalEvents.add);
        addTearDown(() async {
          await pageSub.cancel();
          await totalSub.cancel();
        });

        await pumpEventQueue();
        expect(pageEvents.last, ['tx-13', 'tx-05']);
        expect(
          totalEvents.last,
          const LedgerTotals(spendMinor: 950000, incomeMinor: 0, matchCount: 2),
        );

        await txRepo.insertManual(
          TransactionsCompanion.insert(
            id: 'tx-14',
            accountId: const Value('acc-cash-1'),
            occurredAt: tDay4Late + 2000,
            capturedAt: tDay4Late + 2000,
            amountMinor: 100000,
            direction: 'credit',
            type: 'other',
            categoryId: const Value('income.other'),
            status: 'confirmed',
            source: 'manual',
            fingerprint: '',
            createdAt: tDay4Late + 2000,
            updatedAt: tDay4Late + 2000,
          ),
        );
        await pumpEventQueue();
        expect(pageEvents.last, ['tx-14', 'tx-13', 'tx-05']);
        expect(
          totalEvents.last,
          const LedgerTotals(
            spendMinor: 950000,
            incomeMinor: 100000,
            matchCount: 3,
          ),
        );

        await txRepo.softDelete('tx-13');
        await pumpEventQueue();
        expect(pageEvents.last, ['tx-14', 'tx-05']);
        expect(
          totalEvents.last,
          const LedgerTotals(
            spendMinor: 500000,
            incomeMinor: 100000,
            matchCount: 2,
          ),
        );
      },
    );
  });
}
