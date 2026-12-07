import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ingestion/privacy/merchant_key.dart';
import '../../../ingestion/privacy/scrubber.dart';
import '../../remote/core_api_client.dart';
import '../app_database.dart';
import '../balances.dart';
import 'category_repository.dart';
import 'rule_repository.dart';
import 'settings_repository.dart';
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
  final api = ref.watch(coreApiClientProvider);
  return ReviewRepository(
    await ref.watch(localDatabaseProvider.future),
    api: api,
  );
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
  ReviewRepository(this._db, {CoreApiClient? api}) : _api = api;

  final AppDatabase _db;
  final CoreApiClient? _api;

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
  }) async {
    final feedback = await _db.transaction<FeedbackRequest?>(() async {
      final current =
          await (_db.select(_db.transactions)..where(
                (row) =>
                    row.id.equals(id) &
                    row.deletedAt.isNull() &
                    row.status.equals('needs_review'),
              ))
              .getSingleOrNull();
      if (current == null) return null;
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
      await _removePending(id);

      final key = current.merchantKey;
      if (key == null || key.isEmpty) return null;
      await RuleRepository(
        _db,
      ).upsertFromCorrection(key, categoryId, id: ruleId);
      final related =
          await (_db.select(_db.transactions)..where(
                (row) =>
                    row.id.equals(id).not() &
                    row.deletedAt.isNull() &
                    row.amountMinor.isBiggerThanValue(0) &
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
        await _removePending(row.id);
      }
      if (_api == null || !await SettingsRepository(_db).cloudFeedbackConsent())
        return null;
      final merchant =
          SmsScrubber(nameMarkers: ['به نام', 'نام گیرنده', 'نام فرستنده'])
              .scrub(
                current.merchantText ?? '',
                counterparty: current.counterpartyName,
              )
              .trim();
      final scrubbedKey = merchantKey(merchant);
      if (scrubbedKey.isEmpty) return null;
      return FeedbackRequest(
        merchantText: merchant,
        merchantKey: scrubbedKey,
        fromCategoryId: current.categoryId,
        toCategoryId: categoryId,
        fromLevel: current.classLevel,
        taxonomyVersion: found.taxonomyVersion,
      );
    });
    if (feedback != null) unawaited(_sendFeedback(feedback, ruleId));
  }

  Future<void> _removePending(String id) async {
    await (_db.delete(
      _db.pendingClassifications,
    )..where((row) => row.transactionId.equals(id))).go();
  }

  Future<void> _sendFeedback(
    FeedbackRequest feedback,
    String correctionId,
  ) async {
    try {
      if (!await SettingsRepository(_db).cloudFeedbackConsent()) return;
      final hash = await Sha256().hash(utf8.encode(correctionId));
      await _api!.submitFeedback(
        feedback,
        idempotencyKey: base64UrlEncode(hash.bytes),
      );
    } on DioException {
      // The completed local correction survives an unavailable core-api.
    } on StateError {
      // The app may have closed the database after saving the correction.
    }
  }
}
