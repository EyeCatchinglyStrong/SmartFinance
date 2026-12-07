import 'package:drift/drift.dart';

import '../app_database.dart';

class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  Future<List<TaxonomyCategory>> taxonomy() =>
      (_db.select(_db.taxonomyCategories)
            ..where((row) => row.isActive.equals(1))
            ..orderBy([
              (row) => OrderingTerm.asc(row.sortOrder),
              (row) => OrderingTerm.asc(row.id),
            ]))
          .get();

  Future<List<UserCategory>> userCategories() =>
      (_db.select(_db.userCategories)
            ..where((row) => row.deletedAt.isNull())
            ..orderBy([(row) => OrderingTerm.asc(row.name)]))
          .get();

  Future<void> createUserCategory(
    String parentId,
    String name, {
    required String id,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.runes.length > 64) {
      throw ArgumentError('Category name must contain 1 to 64 characters.');
    }
    return _db.transaction(() async {
      final parent =
          await (_db.select(_db.taxonomyCategories)..where(
                (row) => row.id.equals(parentId) & row.isActive.equals(1),
              ))
              .getSingleOrNull();
      if (parent == null)
        throw ArgumentError('Category parent must be active.');
      final now = DateTime.now().millisecondsSinceEpoch;
      await _db
          .into(_db.userCategories)
          .insert(
            UserCategoriesCompanion.insert(
              id: id,
              parentCategoryId: parentId,
              name: trimmed,
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
  }
}
