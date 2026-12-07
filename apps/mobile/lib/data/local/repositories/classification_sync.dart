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
import 'prediction_applier.dart';

final classificationSyncProvider = FutureProvider<ClassificationSync>((
  ref,
) async {
  final api = ref.watch(coreApiClientProvider);
  return ClassificationSync(await ref.watch(localDatabaseProvider.future), api);
});

class ClassificationSync {
  ClassificationSync(this._db, this._api);

  final AppDatabase _db;
  final CoreApiClient _api;
  Future<void>? _running;

  Future<void> runDueBatch() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<void> _run() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final pending = _db.pendingClassifications;
    final transactions = _db.transactions;
    final rows =
        await (_db.select(pending).join([
                innerJoin(
                  transactions,
                  transactions.id.equalsExp(pending.transactionId),
                ),
              ])
              ..where(
                pending.nextAttemptAt.isSmallerOrEqualValue(now) &
                    transactions.deletedAt.isNull() &
                    transactions.status.equals('needs_review'),
              )
              ..orderBy([OrderingTerm.asc(pending.createdAt)])
              ..limit(50))
            .get();
    if (rows.isEmpty) return;

    final scrubber = SmsScrubber(
      nameMarkers: ['به نام', 'نام گیرنده', 'نام فرستنده'],
    );
    final groups = <(String, String, int, String), List<String>>{};
    final attempts = <String, int>{};
    for (final row in rows) {
      final item = row.readTable(pending);
      final transaction = row.readTable(transactions);
      final merchant = scrubber
          .scrub(
            item.scrubbedMerchantText,
            counterparty: transaction.counterpartyName,
          )
          .trim();
      if (merchant.isEmpty) continue;
      groups
          .putIfAbsent((
            merchant,
            transaction.direction,
            item.amountBucket,
            transaction.type,
          ), () => [])
          .add(item.transactionId);
      attempts[item.transactionId] = item.attempts;
    }
    if (groups.isEmpty) return;
    final version =
        await (_db.select(_db.taxonomyVersions)
              ..orderBy([(row) => OrderingTerm.desc(row.version)])
              ..limit(1))
            .getSingle();
    final request = ClassifyRequest(
      taxonomyVersion: version.version,
      items: [
        for (final entry in groups.entries)
          ClassifyItemDto(
            itemId: entry.value.first,
            merchantText: entry.key.$1,
            merchantKey: merchantKey(entry.key.$1),
            direction: entry.key.$2,
            amountBucket: entry.key.$3,
            txnType: entry.key.$4,
          ),
      ],
    );
    final digest = await Sha256().hash(
      utf8.encode(jsonEncode(request.toJson())),
    );
    final idsByItem = {for (final ids in groups.values) ids.first: ids};
    try {
      final response = await _api.classify(
        request,
        idempotencyKey: base64UrlEncode(digest.bytes),
      );
      for (final prediction in response.predictions) {
        final ids = idsByItem[prediction.itemId];
        if (ids == null) continue;
        await PredictionApplier(_db).apply(prediction, ids);
        idsByItem.remove(prediction.itemId);
      }
    } on DioException {
      // Keep due items for the next attempt.
    }
    await _db.transaction(() async {
      for (final id in idsByItem.values.expand((ids) => ids)) {
        final count = attempts[id]! + 1;
        final delay = Duration(seconds: 30 << count.clamp(1, 8).toInt());
        await (_db.update(
          pending,
        )..where((row) => row.transactionId.equals(id))).write(
          PendingClassificationsCompanion(
            attempts: Value(count),
            nextAttemptAt: Value(now + delay.inMilliseconds),
          ),
        );
      }
    });
  }
}
