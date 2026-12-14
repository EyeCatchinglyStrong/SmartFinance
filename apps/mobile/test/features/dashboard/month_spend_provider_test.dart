import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/balances.dart';
import 'package:smartfinance/data/local/repositories/split_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/dashboard/month_spend_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const azar1405 = JalaliMonth(1405, 9);

  group('jalaliMonthBoundsUtc', () {
    test('returns half-open Tehran UTC bounds for a Jalali month', () {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      expect(bounds.startUtc, DateTime.utc(2026, 11, 21, 20, 30));
      expect(bounds.endUtcExclusive, DateTime.utc(2026, 12, 21, 20, 30));
    });

    test('rolls over from Esfand to Farvardin of the next year', () {
      final bounds = jalaliMonthBoundsUtc(const JalaliMonth(1405, 12));
      expect(bounds.startUtc, DateTime.utc(2027, 2, 19, 20, 30));
      expect(bounds.endUtcExclusive, DateTime.utc(2027, 3, 20, 20, 30));
    });
  });

  group('watchMonthSpend & dashboardSpendProvider', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await _seedAccount(db, id: 'acc-1');
    });

    tearDown(() async {
      await db.close();
    });

    test('applies boundary, split, exclusion rules and produces 60/40 share totaling 100', () async {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      final startMs = bounds.startUtc.millisecondsSinceEpoch;
      final endMs = bounds.endUtcExclusive.millisecondsSinceEpoch;

      // Before start (exclusive): ignored.
      await _insertTx(
        db,
        id: 'before-start',
        occurredAtMs: startMs - 1,
        amountMinor: 999,
        categoryId: 'food.restaurant',
      );

      // Exact first-day boundary (inclusive): included -> food (35).
      await _insertTx(
        db,
        id: 'at-start',
        occurredAtMs: startMs,
        amountMinor: 35,
        categoryId: 'food.restaurant',
      );

      // Last millisecond in month (inclusive): included -> transport (15).
      await _insertTx(
        db,
        id: 'before-end',
        occurredAtMs: endMs - 1,
        amountMinor: 15,
        categoryId: 'transport.ride_hailing',
      );

      // Exact end boundary (exclusive): ignored.
      await _insertTx(
        db,
        id: 'at-end',
        occurredAtMs: endMs,
        amountMinor: 500,
        categoryId: 'food.cafe',
      );

      // Two-category split debit (parent 'shopping' must not double-count).
      // Contributes food (25) and transport (25).
      await _insertTx(
        db,
        id: 'split-parent',
        occurredAtMs: startMs + 60000,
        amountMinor: 50,
        categoryId: 'shopping',
      );
      await SplitRepository(db, now: () => startMs + 60000).replaceSplits(
        'split-parent',
        const [
          TransactionSplitsCompanion(
            id: Value('split-1'),
            categoryId: Value('food.groceries'),
            amountMinor: Value(25),
            isBusiness: Value(0),
          ),
          TransactionSplitsCompanion(
            id: Value('split-2'),
            categoryId: Value('transport'),
            amountMinor: Value(25),
            isBusiness: Value(0),
          ),
        ],
      );

      // Credit inside month: ignored.
      await _insertTx(
        db,
        id: 'credit-tx',
        occurredAtMs: startMs + 120000,
        amountMinor: 800,
        direction: 'credit',
        type: 'salary',
        categoryId: 'income.salary',
      );

      // Internal transfer debit inside month: ignored.
      await _insertTx(
        db,
        id: 'transfer-tx',
        occurredAtMs: startMs + 180000,
        amountMinor: 700,
        type: 'transfer_out',
        isInternalTransfer: 1,
        categoryId: 'other',
      );

      // Excluded debit inside month: ignored.
      await _insertTx(
        db,
        id: 'excluded-tx',
        occurredAtMs: startMs + 2 * 86400000,
        amountMinor: 600,
        isExcluded: 1,
        categoryId: 'bills',
      );

      // Soft-deleted debit inside month: ignored.
      await _insertTx(
        db,
        id: 'deleted-tx',
        occurredAtMs: startMs + 300000,
        amountMinor: 500,
        deletedAtMs: startMs + 300001,
        categoryId: 'health',
      );

      final buckets = await watchMonthSpend(
        db,
        startUtc: bounds.startUtc,
        endUtcExclusive: bounds.endUtcExclusive,
      ).first;

      expect(buckets, const [
        SpendBucket(categoryId: 'food', amountRial: 60),
        SpendBucket(categoryId: 'transport', amountRial: 40),
      ]);

      final dailyTotals = await watchMonthSpendDailyTotals(
        db,
        startUtc: bounds.startUtc,
        endUtcExclusive: bounds.endUtcExclusive,
      ).first;
      expect(dailyTotals.first, 85);
      expect(dailyTotals[1], 0, reason: 'Missing eligible days are zero.');
      expect(
        dailyTotals[2],
        0,
        reason: 'Excluded transactions do not create spend points.',
      );
      expect(dailyTotals.last, 15);

      final snapshot = await _readReadySpend(db, azar1405);
      expect(snapshot.status, DashboardSectionStatus.ready);
      expect(snapshot.totalSpendRial, 100);
      expect(snapshot.categories, const [
        SpendBucket(categoryId: 'food', amountRial: 60),
        SpendBucket(categoryId: 'transport', amountRial: 40),
      ]);

      final top = topSpendBuckets(snapshot.categories);
      expect(top, const [
        SpendBucket(categoryId: 'food', amountRial: 60),
        SpendBucket(categoryId: 'transport', amountRial: 40),
      ]);
      expect(allocateSpendPercentages(top), [60, 40]);
    });

    test(
      'maps null category to empty string root and keeps single category',
      () async {
        final bounds = jalaliMonthBoundsUtc(azar1405);
        final startMs = bounds.startUtc.millisecondsSinceEpoch;

        await _insertTx(
          db,
          id: 'uncategorized',
          occurredAtMs: startMs + 1000,
          amountMinor: 250,
          categoryId: null,
        );

        final snapshot = await _readReadySpend(db, azar1405);
        expect(snapshot.status, DashboardSectionStatus.ready);
        expect(snapshot.totalSpendRial, 250);
        expect(snapshot.categories, const [
          SpendBucket(categoryId: '', amountRial: 250),
        ]);
        expect(allocateSpendPercentages(topSpendBuckets(snapshot.categories)), [
          100,
        ]);
      },
    );

    test('handles single-category spend', () async {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      await _insertTx(
        db,
        id: 'single-1',
        occurredAtMs: bounds.startUtc.millisecondsSinceEpoch + 1000,
        amountMinor: 4200,
        categoryId: 'food.cafe',
      );

      final snapshot = await _readReadySpend(db, azar1405);
      expect(snapshot.status, DashboardSectionStatus.ready);
      expect(snapshot.totalSpendRial, 4200);
      expect(snapshot.categories, const [
        SpendBucket(categoryId: 'food', amountRial: 4200),
      ]);
      expect(allocateSpendPercentages(topSpendBuckets(snapshot.categories)), [
        100,
      ]);
    });

    test('preserves deterministic ordering on tied category amounts', () async {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      final startMs = bounds.startUtc.millisecondsSinceEpoch;

      await _insertTx(
        db,
        id: 'tie-1',
        occurredAtMs: startMs + 1000,
        amountMinor: 25,
        categoryId: 'transport',
      );
      await _insertTx(
        db,
        id: 'tie-2',
        occurredAtMs: startMs + 2000,
        amountMinor: 25,
        categoryId: 'shopping',
      );
      await _insertTx(
        db,
        id: 'tie-3',
        occurredAtMs: startMs + 3000,
        amountMinor: 25,
        categoryId: 'food',
      );
      await _insertTx(
        db,
        id: 'tie-4',
        occurredAtMs: startMs + 4000,
        amountMinor: 25,
        categoryId: 'bills',
      );

      final snapshot = await _readReadySpend(db, azar1405);
      expect(snapshot.totalSpendRial, 100);
      expect(snapshot.categories, const [
        SpendBucket(categoryId: 'bills', amountRial: 25),
        SpendBucket(categoryId: 'food', amountRial: 25),
        SpendBucket(categoryId: 'shopping', amountRial: 25),
        SpendBucket(categoryId: 'transport', amountRial: 25),
      ]);

      final top = topSpendBuckets(snapshot.categories);
      expect(top, const [
        SpendBucket(categoryId: 'bills', amountRial: 25),
        SpendBucket(categoryId: 'food', amountRial: 25),
        SpendBucket(categoryId: 'shopping', amountRial: 25),
        SpendBucket(categoryId: dashboardRemainderCategoryId, amountRial: 25),
      ]);
      expect(allocateSpendPercentages(top), [25, 25, 25, 25]);
    });

    test(
      'converts cross-category signed int64 overflow into unavailable',
      () async {
        final bounds = jalaliMonthBoundsUtc(azar1405);
        final startMs = bounds.startUtc.millisecondsSinceEpoch;

        await _insertTx(
          db,
          id: 'max-food',
          occurredAtMs: startMs + 1000,
          amountMinor: 9223372036854775807,
          categoryId: 'food',
        );
        await _insertTx(
          db,
          id: 'plus-one-other',
          occurredAtMs: startMs + 2000,
          amountMinor: 1,
          categoryId: 'other',
        );

        final buckets = await watchMonthSpend(
          db,
          startUtc: bounds.startUtc,
          endUtcExclusive: bounds.endUtcExclusive,
        ).first;
        expect(buckets, const [
          SpendBucket(categoryId: 'food', amountRial: 9223372036854775807),
          SpendBucket(categoryId: 'other', amountRial: 1),
        ]);

        final snapshot = await _readSpendAfterStream(db, azar1405);
        expect(snapshot.status, DashboardSectionStatus.unavailable);
      },
    );

    test('converts SQLite SUM integer overflow inside one category into unavailable', () async {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      final startMs = bounds.startUtc.millisecondsSinceEpoch;

      await _insertTx(
        db,
        id: 'sum-overflow-1',
        occurredAtMs: startMs + 1000,
        amountMinor: 9223372036854775807,
        categoryId: 'food',
      );
      await _insertTx(
        db,
        id: 'sum-overflow-2',
        occurredAtMs: startMs + 2000,
        amountMinor: 1,
        categoryId: 'food.restaurant',
      );

      final snapshot = await _readSpendAfterStream(db, azar1405);
      expect(snapshot.status, DashboardSectionStatus.unavailable);
    });

    test('emits live updates after transaction and split writes', () async {
      final bounds = jalaliMonthBoundsUtc(azar1405);
      final startMs = bounds.startUtc.millisecondsSinceEpoch;
      final emitted = <List<SpendBucket>>[];
      final sub = watchMonthSpend(
        db,
        startUtc: bounds.startUtc,
        endUtcExclusive: bounds.endUtcExclusive,
      ).listen(emitted.add);
      addTearDown(sub.cancel);

      await _pumpEventQueueUntil(() => emitted.isNotEmpty);
      expect(emitted.last, isEmpty);

      await _insertTx(
        db,
        id: 'live-1',
        occurredAtMs: startMs + 1000,
        amountMinor: 100,
        categoryId: 'food',
      );
      await _pumpEventQueueUntil(() => emitted.length >= 2);
      expect(emitted.last, const [
        SpendBucket(categoryId: 'food', amountRial: 100),
      ]);

      await SplitRepository(db, now: () => startMs + 2000).replaceSplits(
        'live-1',
        const [
          TransactionSplitsCompanion(
            id: Value('live-s1'),
            categoryId: Value('food.cafe'),
            amountMinor: Value(70),
            isBusiness: Value(0),
          ),
          TransactionSplitsCompanion(
            id: Value('live-s2'),
            categoryId: Value('transport'),
            amountMinor: Value(30),
            isBusiness: Value(0),
          ),
        ],
      );
      await _pumpEventQueueUntil(() => emitted.length >= 3);
      expect(emitted.last, const [
        SpendBucket(categoryId: 'food', amountRial: 70),
        SpendBucket(categoryId: 'transport', amountRial: 30),
      ]);

      await TransactionRepository(
        db,
        now: () => startMs + 3000,
      ).softDelete('live-1');
      await _pumpEventQueueUntil(() => emitted.length >= 4);
      expect(emitted.last, isEmpty);
    });

    test('keeps empty ready state distinct from loading and error', () async {
      // 1. Empty ready state
      final emptySnapshot = await _readReadySpend(db, azar1405);
      expect(emptySnapshot.status, DashboardSectionStatus.ready);
      expect(emptySnapshot.totalSpendRial, 0);
      expect(emptySnapshot.categories, isEmpty);

      // 2. Loading state while database future is pending
      final pendingDb = Completer<AppDatabase>();
      final loadingContainer = ProviderContainer(
        overrides: [
          monthSpendSupportsDatabaseProvider.overrideWithValue(true),
          localDatabaseProvider.overrideWith((_) => pendingDb.future),
        ],
      );
      addTearDown(loadingContainer.dispose);
      expect(
        loadingContainer.read(dashboardSpendProvider(azar1405)).status,
        DashboardSectionStatus.loading,
      );

      // 3. Error state when stream fails
      final errorContainer = ProviderContainer(
        overrides: [
          monthSpendSupportsDatabaseProvider.overrideWithValue(true),
          monthSpendStreamProvider(azar1405).overrideWith(
            (_) => Stream<List<SpendBucket>>.error(StateError('db error')),
          ),
        ],
      );
      addTearDown(errorContainer.dispose);
      final errorSub = errorContainer.listen(
        dashboardSpendProvider(azar1405),
        (_, _) {},
      );
      addTearDown(errorSub.close);
      await _pumpEventQueueUntil(
        () =>
            errorContainer.read(dashboardSpendProvider(azar1405)).status ==
            DashboardSectionStatus.unavailable,
      );
      expect(
        errorContainer.read(dashboardSpendProvider(azar1405)).status,
        DashboardSectionStatus.unavailable,
      );
    });
  });
}

Future<DashboardSpendSnapshot> _readReadySpend(
  AppDatabase db,
  JalaliMonth month,
) async {
  final snapshot = await _readSpendAfterStream(db, month);
  expect(snapshot.status, DashboardSectionStatus.ready);
  return snapshot;
}

Future<DashboardSpendSnapshot> _readSpendAfterStream(
  AppDatabase db,
  JalaliMonth month,
) async {
  final container = ProviderContainer(
    overrides: [
      monthSpendSupportsDatabaseProvider.overrideWithValue(true),
      localDatabaseProvider.overrideWith((_) async => db),
    ],
  );
  addTearDown(container.dispose);

  final completer = Completer<DashboardSpendSnapshot>();
  final sub = container.listen<DashboardSpendSnapshot>(
    dashboardSpendProvider(month),
    (_, next) {
      if (next.status != DashboardSectionStatus.loading &&
          !completer.isCompleted) {
        completer.complete(next);
      }
    },
    fireImmediately: true,
  );
  addTearDown(sub.close);

  final current = container.read(dashboardSpendProvider(month));
  if (current.status != DashboardSectionStatus.loading) {
    return current;
  }
  return completer.future.timeout(const Duration(seconds: 5));
}

Future<void> _pumpEventQueueUntil(bool Function() condition) async {
  for (var i = 0; i < 50; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for stream condition.');
}

Future<void> _seedAccount(AppDatabase db, {required String id}) async {
  await db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: id,
          kind: 'card',
          alias: const Value('کارت آزمایشی'),
          createdAt: 0,
          updatedAt: 0,
        ),
      );
}

Future<void> _insertTx(
  AppDatabase db, {
  required String id,
  required int occurredAtMs,
  required int amountMinor,
  String direction = 'debit',
  String type = 'purchase',
  String? categoryId,
  int isInternalTransfer = 0,
  int isExcluded = 0,
  int? deletedAtMs,
}) async {
  await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          accountId: const Value('acc-1'),
          occurredAt: occurredAtMs,
          capturedAt: occurredAtMs,
          amountMinor: amountMinor,
          direction: direction,
          type: type,
          categoryId: Value(categoryId),
          status: 'confirmed',
          source: 'manual',
          fingerprint: 'fp-$id',
          isInternalTransfer: Value(isInternalTransfer),
          isExcluded: Value(isExcluded),
          deletedAt: Value(deletedAtMs),
          createdAt: occurredAtMs,
          updatedAt: occurredAtMs,
        ),
      );
}
