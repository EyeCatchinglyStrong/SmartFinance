import 'package:drift/drift.dart';

import '../app_database.dart';

class SplitRepository {
  SplitRepository(this._db, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _now;

  Future<void> replaceSplits(
    String txId,
    List<TransactionSplitsCompanion> splits,
  ) async {
    if (splits.length < 2 ||
        splits.any(
          (split) => !split.amountMinor.present || split.amountMinor.value <= 0,
        )) {
      throw ArgumentError('At least two positive splits are required.');
    }
    await _replace(txId, splits);
  }

  Future<void> clearSplits(String txId) => _replace(txId, const []);

  Future<void> _replace(String txId, List<TransactionSplitsCompanion> splits) {
    return _db.transaction(() async {
      final parent =
          await (_db.select(_db.transactions)
                ..where((row) => row.id.equals(txId) & row.deletedAt.isNull()))
              .getSingle();
      final total = splits.fold(
        BigInt.zero,
        (sum, split) => sum + BigInt.from(split.amountMinor.value),
      );
      if (splits.isNotEmpty && total != BigInt.from(parent.amountMinor)) {
        throw ArgumentError('Split amounts must equal the transaction amount.');
      }
      await (_db.delete(
        _db.transactionSplits,
      )..where((row) => row.transactionId.equals(txId))).go();
      final now = _now();
      for (final (index, split) in splits.indexed) {
        await _db
            .into(_db.transactionSplits)
            .insert(
              split.copyWith(
                transactionId: Value(txId),
                sortOrder: Value(index),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
              ),
            );
      }
      await (_db.update(
        _db.transactions,
      )..where((row) => row.id.equals(txId))).write(
        TransactionsCompanion(
          updatedAt: Value(now),
          version: Value(parent.version + 1),
        ),
      );
    });
  }
}
