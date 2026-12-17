import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<void> insertParentTransaction(
    TransactionRepository repo, {
    String id = 'tx-parent',
    int amountMinor = 480000,
    String categoryId = 'food.groceries',
    int now = 1000,
  }) {
    return repo.insertManual(
      TransactionsCompanion.insert(
        id: id,
        occurredAt: now,
        capturedAt: now,
        amountMinor: amountMinor,
        direction: 'debit',
        type: 'purchase',
        categoryId: Value(categoryId),
        status: 'confirmed',
        source: 'manual',
        fingerprint: '',
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  TransactionSplitsCompanion splitDraft({
    required String id,
    String transactionId = 'tx-parent',
    required String categoryId,
    required int amountMinor,
    required int isBusiness,
    String? note,
    int sortOrder = 0,
    int now = 0,
  }) {
    return TransactionSplitsCompanion.insert(
      id: id,
      transactionId: transactionId,
      categoryId: categoryId,
      amountMinor: amountMinor,
      isBusiness: isBusiness,
      note: Value(note),
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
  }

  List<TransactionSplitsCompanion> validSeedSplits({int now = 0}) {
    return [
      splitDraft(
        id: 'split-1',
        categoryId: 'food.groceries',
        amountMinor: 320000,
        isBusiness: 1,
        note: 'خوراک کاری',
        sortOrder: 99,
        now: now,
      ),
      splitDraft(
        id: 'split-2',
        categoryId: 'food.cafe',
        amountMinor: 160000,
        isBusiness: 0,
        note: 'کافه شخصی',
        sortOrder: 42,
        now: now,
      ),
    ];
  }

  Future<List<TransactionSplit>> fetchSplits(AppDatabase db, String txId) {
    return (db.select(db.transactionSplits)
          ..where((row) => row.transactionId.equals(txId))
          ..orderBy([(row) => OrderingTerm.asc(row.sortOrder)]))
        .get();
  }

  Future<Transaction> fetchParent(AppDatabase db, String txId) {
    return (db.select(
      db.transactions,
    )..where((row) => row.id.equals(txId))).getSingle();
  }

  void expectSeededSplitsIntact(List<TransactionSplit> rows) {
    expect(rows, hasLength(2));

    expect(rows[0].id, 'split-1');
    expect(rows[0].transactionId, 'tx-parent');
    expect(rows[0].categoryId, 'food.groceries');
    expect(rows[0].amountMinor, 320000);
    expect(rows[0].isBusiness, 1);
    expect(rows[0].note, 'خوراک کاری');
    expect(rows[0].sortOrder, 0);
    expect(rows[0].createdAt, 2000);
    expect(rows[0].updatedAt, 2000);
    expect(rows[0].version, 1);

    expect(rows[1].id, 'split-2');
    expect(rows[1].transactionId, 'tx-parent');
    expect(rows[1].categoryId, 'food.cafe');
    expect(rows[1].amountMinor, 160000);
    expect(rows[1].isBusiness, 0);
    expect(rows[1].note, 'کافه شخصی');
    expect(rows[1].sortOrder, 1);
    expect(rows[1].createdAt, 2000);
    expect(rows[1].updatedAt, 2000);
    expect(rows[1].version, 1);
  }

  group('SplitRepository valid splits', () {
    test(
      'saves 320,000 + 160,000 Rial split rows with note, isBusiness, timestamps, and parent version bump',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final txRepo = TransactionRepository(db, now: () => clock);
        final splitRepo = SplitRepository(db, now: () => clock);

        await insertParentTransaction(txRepo, now: clock);

        clock = 2000;
        await splitRepo.replaceSplits('tx-parent', validSeedSplits(now: 0));

        final rows = await fetchSplits(db, 'tx-parent');
        expectSeededSplitsIntact(rows);

        final parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 2);
        expect(parent.updatedAt, 2000);
        expect(parent.createdAt, 1000);
        expect(parent.categoryId, 'food.groceries');
      },
    );
  });

  group('SplitRepository validation rejections', () {
    test(
      'rejects single split, empty list, nonpositive/missing amounts, and mismatched totals',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final txRepo = TransactionRepository(db, now: () => clock);
        final splitRepo = SplitRepository(db, now: () => clock);

        await insertParentTransaction(txRepo, now: clock);

        clock = 2000;
        // Single split (even when amount matches parent 480,000).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-only',
              categoryId: 'food.groceries',
              amountMinor: 480000,
              isBusiness: 0,
              note: 'تکی',
            ),
          ]),
          throwsArgumentError,
        );

        // Empty list via replaceSplits.
        await expectLater(
          splitRepo.replaceSplits('tx-parent', const []),
          throwsArgumentError,
        );

        // Zero amount row.
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-pos',
              categoryId: 'food.groceries',
              amountMinor: 480000,
              isBusiness: 0,
            ),
            splitDraft(
              id: 'split-zero',
              categoryId: 'food.cafe',
              amountMinor: 0,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );

        // Negative amount row.
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-pos',
              categoryId: 'food.groceries',
              amountMinor: 490000,
              isBusiness: 0,
            ),
            splitDraft(
              id: 'split-neg',
              categoryId: 'food.cafe',
              amountMinor: -10000,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );

        // Missing amountMinor.
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-pos',
              categoryId: 'food.groceries',
              amountMinor: 480000,
              isBusiness: 0,
            ),
            const TransactionSplitsCompanion(
              id: Value('split-missing-amount'),
              transactionId: Value('tx-parent'),
              categoryId: Value('food.cafe'),
              isBusiness: Value(0),
              sortOrder: Value(1),
              createdAt: Value(0),
              updatedAt: Value(0),
            ),
          ]),
          throwsArgumentError,
        );

        // Total under parent (300,000 + 160,000 != 480,000).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-under-1',
              categoryId: 'food.groceries',
              amountMinor: 300000,
              isBusiness: 1,
            ),
            splitDraft(
              id: 'split-under-2',
              categoryId: 'food.cafe',
              amountMinor: 160000,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );

        // Total over parent (320,000 + 200,000 != 480,000).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'split-over-1',
              categoryId: 'food.groceries',
              amountMinor: 320000,
              isBusiness: 1,
            ),
            splitDraft(
              id: 'split-over-2',
              categoryId: 'food.cafe',
              amountMinor: 200000,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );

        expect(await fetchSplits(db, 'tx-parent'), isEmpty);
        final parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 1);
        expect(parent.updatedAt, 1000);
      },
    );
  });

  group('SplitRepository rollback and preservation on failure', () {
    test(
      'preserves existing splits and parent state when replacement fails validation or SQLite constraints',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final txRepo = TransactionRepository(db, now: () => clock);
        final splitRepo = SplitRepository(db, now: () => clock);

        await insertParentTransaction(txRepo, now: clock);

        clock = 2000;
        await splitRepo.replaceSplits('tx-parent', validSeedSplits());

        clock = 3000;
        // 1. Mismatched total inside transaction (240,000 + 200,000 != 480,000).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'new-1',
              categoryId: 'food.groceries',
              amountMinor: 240000,
              isBusiness: 1,
            ),
            splitDraft(
              id: 'new-2',
              categoryId: 'food.cafe',
              amountMinor: 200000,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );
        expectSeededSplitsIntact(await fetchSplits(db, 'tx-parent'));
        var parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 2);
        expect(parent.updatedAt, 2000);

        // 2. Nonpositive split row.
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'new-1',
              categoryId: 'food.groceries',
              amountMinor: 480000,
              isBusiness: 1,
            ),
            splitDraft(
              id: 'new-2',
              categoryId: 'food.cafe',
              amountMinor: 0,
              isBusiness: 0,
            ),
          ]),
          throwsArgumentError,
        );
        expectSeededSplitsIntact(await fetchSplits(db, 'tx-parent'));
        parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 2);
        expect(parent.updatedAt, 2000);

        // 3. CHECK constraint failure inside _replace after DELETE (note > 128 chars on second row).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'new-1',
              categoryId: 'food.groceries',
              amountMinor: 320000,
              isBusiness: 1,
              note: 'valid note',
            ),
            splitDraft(
              id: 'new-2',
              categoryId: 'food.cafe',
              amountMinor: 160000,
              isBusiness: 0,
              note: 'x' * 129,
            ),
          ]),
          throwsA(isA<SqliteException>()),
        );
        expectSeededSplitsIntact(await fetchSplits(db, 'tx-parent'));
        parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 2);
        expect(parent.updatedAt, 2000);

        // 4. FK constraint failure inside _replace after DELETE (nonexistent categoryId on second row).
        await expectLater(
          splitRepo.replaceSplits('tx-parent', [
            splitDraft(
              id: 'new-1',
              categoryId: 'food.groceries',
              amountMinor: 320000,
              isBusiness: 1,
            ),
            splitDraft(
              id: 'new-2',
              categoryId: 'nonexistent.category',
              amountMinor: 160000,
              isBusiness: 0,
            ),
          ]),
          throwsA(isA<SqliteException>()),
        );
        expectSeededSplitsIntact(await fetchSplits(db, 'tx-parent'));
        parent = await fetchParent(db, 'tx-parent');
        expect(parent.version, 2);
        expect(parent.updatedAt, 2000);
      },
    );
  });

  group('SplitRepository clearSplits', () {
    test(
      'clears all split rows and restores single-category mode with parent version bump',
      () async {
        final db = openInMemoryDb();
        var clock = 1000;
        final txRepo = TransactionRepository(db, now: () => clock);
        final splitRepo = SplitRepository(db, now: () => clock);

        await insertParentTransaction(txRepo, now: clock);

        clock = 2000;
        await splitRepo.replaceSplits('tx-parent', validSeedSplits());
        expect(await fetchSplits(db, 'tx-parent'), hasLength(2));

        clock = 4000;
        await splitRepo.clearSplits('tx-parent');

        expect(await fetchSplits(db, 'tx-parent'), isEmpty);

        final parent = await fetchParent(db, 'tx-parent');
        expect(parent.deletedAt, isNull);
        expect(parent.categoryId, 'food.groceries');
        expect(parent.amountMinor, 480000);
        expect(parent.version, 3);
        expect(parent.updatedAt, 4000);
      },
    );
  });
}
