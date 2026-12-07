import 'package:drift/drift.dart';

import '../app_database.dart';

class RuleRepository {
  RuleRepository(this._db);

  final AppDatabase _db;

  Future<Rule?> findActive(String merchantKey) =>
      (_db.select(_db.rules)..where(
            (row) =>
                row.merchantKey.equals(merchantKey) &
                row.deletedAt.isNull() &
                row.isActive.equals(1),
          ))
          .getSingleOrNull();

  Future<String> upsertFromCorrection(
    String merchantKey,
    String categoryId, {
    required String id,
    String? userCategoryId,
  }) {
    if (merchantKey.trim().isEmpty)
      throw ArgumentError('Merchant key is required.');
    return _db.transaction(() async {
      final existing = await findActive(merchantKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      if (existing == null) {
        await _db
            .into(_db.rules)
            .insert(
              RulesCompanion.insert(
                id: id,
                merchantKey: merchantKey,
                categoryId: categoryId,
                userCategoryId: Value(userCategoryId),
                origin: 'learned',
                createdAt: now,
                updatedAt: now,
              ),
            );
        return id;
      }
      await (_db.update(
        _db.rules,
      )..where((row) => row.id.equals(existing.id))).write(
        RulesCompanion(
          categoryId: Value(categoryId),
          userCategoryId: Value(userCategoryId),
          updatedAt: Value(now),
          version: Value(existing.version + 1),
        ),
      );
      return existing.id;
    });
  }
}
