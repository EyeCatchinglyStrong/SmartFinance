import 'dart:convert';

import 'package:drift/drift.dart';

import '../../remote/core_api_client.dart';
import '../app_database.dart';

class PredictionApplier {
  PredictionApplier(this._db, {this.autoThreshold = 0.80});

  final AppDatabase _db;
  final double autoThreshold;

  Future<void> apply(PredictionDto prediction, Iterable<String> ids) {
    return _db.transaction(() async {
      final level = prediction.level.toLowerCase();
      final valid =
          {'dictionary', 'cache', 'retrieval', 'llm'}.contains(level) &&
          prediction.confidence.isFinite &&
          prediction.confidence >= 0 &&
          prediction.confidence <= 1 &&
          prediction.modelId.isNotEmpty &&
          (level != 'llm' || prediction.promptVersion.isNotEmpty);
      final categories = {
        for (final row in await (_db.select(
          _db.taxonomyCategories,
        )..where((row) => row.isActive.equals(1))).get())
          row.id,
      };
      final categoryId = valid && categories.contains(prediction.categoryId)
          ? prediction.categoryId
          : null;
      final alternatives = prediction.alternatives
          .where(
            (option) =>
                categories.contains(option.categoryId) &&
                option.confidence.isFinite &&
                option.confidence >= 0 &&
                option.confidence <= 1,
          )
          .take(3)
          .map(
            (option) => {
              'category_id': option.categoryId,
              'confidence': option.confidence,
            },
          )
          .toList();

      for (final id in ids) {
        final queued = await (_db.select(
          _db.pendingClassifications,
        )..where((row) => row.transactionId.equals(id))).getSingleOrNull();
        if (queued == null) continue;
        final row =
            await (_db.select(_db.transactions)..where(
                  (row) =>
                      row.id.equals(id) &
                      row.deletedAt.isNull() &
                      row.status.equals('needs_review'),
                ))
                .getSingleOrNull();
        if (row != null && categoryId != null) {
          await (_db.update(
            _db.transactions,
          )..where((row) => row.id.equals(id))).write(
            TransactionsCompanion(
              categoryId: Value(categoryId),
              classLevel: Value(level),
              confidence: Value(prediction.confidence),
              modelId: Value(prediction.modelId),
              promptVersion: Value(prediction.promptVersion),
              alternativesJson: Value(jsonEncode(alternatives)),
              status: Value(
                prediction.confidence >= autoThreshold && row.amountMinor > 0
                    ? 'auto'
                    : 'needs_review',
              ),
              updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
              version: Value(row.version + 1),
            ),
          );
        }
        await (_db.delete(
          _db.pendingClassifications,
        )..where((row) => row.transactionId.equals(id))).go();
      }
    });
  }
}
