import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_database.dart';
import '../balances.dart';
import 'category_repository.dart';
import 'rule_repository.dart';
import 'transaction_repository.dart';

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.merchant,
    required this.amountMinor,
    required this.level,
    this.categoryId,
    this.confidence,
  });

  final String id;
  final String merchant;
  final int amountMinor;
  final String level;
  final String? categoryId;
  final double? confidence;
}

class ReviewCategory {
  const ReviewCategory(this.id, this.label);
  final String id;
  final String label;
}

final reviewRepositoryProvider = FutureProvider<ReviewRepository>((ref) async {
  return ReviewRepository(await ref.watch(localDatabaseProvider.future));
});

final reviewItemsProvider = StreamProvider<List<ReviewItem>>((ref) async* {
  final repository = await ref.watch(reviewRepositoryProvider.future);
  yield* repository.watchItems();
});

final reviewCategoriesProvider = FutureProvider<List<ReviewCategory>>((
  ref,
) async {
  final repository = await ref.watch(reviewRepositoryProvider.future);
  return repository.categories();
});

class ReviewRepository {
  ReviewRepository(this._db);

  final AppDatabase _db;

  Stream<List<ReviewItem>> watchItems() => TransactionRepository(_db)
      .watchLedger(status: 'needs_review')
      .map(
        (rows) => [
          for (final row in rows)
            ReviewItem(
              id: row.id,
              merchant: row.merchantText ?? '',
              amountMinor: row.amountMinor,
              level: row.classLevel,
              categoryId: row.categoryId,
              confidence: row.confidence,
            ),
        ],
      );

  Future<List<ReviewCategory>> categories() async => [
    for (final category in await CategoryRepository(_db).taxonomy())
      ReviewCategory(category.id, category.labelFa),
  ];

  Future<void> confirm(String id) => TransactionRepository(
    _db,
  ).update(id, const TransactionsCompanion(status: Value('confirmed')));

  Future<void> exclude(String id) => TransactionRepository(_db).update(
    id,
    const TransactionsCompanion(
      isExcluded: Value(1),
      status: Value('confirmed'),
    ),
  );

  Future<void> changeCategory(
    String id,
    String categoryId, {
    required String ruleId,
  }) {
    return _db.transaction(() async {
      final current =
          await (_db.select(_db.transactions)..where(
                (row) =>
                    row.id.equals(id) &
                    row.deletedAt.isNull() &
                    row.status.equals('needs_review'),
              ))
              .getSingleOrNull();
      if (current == null) return;
      final found =
          await (_db.select(_db.taxonomyCategories)..where(
                (row) => row.id.equals(categoryId) & row.isActive.equals(1),
              ))
              .getSingleOrNull();
      if (found == null) throw ArgumentError('Category must be active.');

      final repository = TransactionRepository(_db);
      await repository.update(
        id,
        TransactionsCompanion(
          categoryId: Value(categoryId),
          userCategoryId: const Value(null),
          classLevel: const Value('manual'),
          confidence: const Value(null),
          modelId: const Value(null),
          promptVersion: const Value(null),
          alternativesJson: const Value(null),
          status: const Value('confirmed'),
        ),
      );

      final key = current.merchantKey;
      if (key == null || key.isEmpty) return;
      await RuleRepository(
        _db,
      ).upsertFromCorrection(key, categoryId, id: ruleId);
      final related =
          await (_db.select(_db.transactions)..where(
                (row) =>
                    row.id.equals(id).not() &
                    row.deletedAt.isNull() &
                    row.merchantKey.equals(key) &
                    row.status.equals('confirmed').not(),
              ))
              .get();
      for (final row in related) {
        await repository.update(
          row.id,
          TransactionsCompanion(
            categoryId: Value(categoryId),
            userCategoryId: const Value(null),
            classLevel: const Value('user_rule'),
            confidence: const Value(1.0),
            modelId: const Value(null),
            promptVersion: const Value(null),
            alternativesJson: const Value(null),
            status: const Value('auto'),
          ),
        );
      }
    });
  }
}
