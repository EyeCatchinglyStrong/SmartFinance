import 'package:drift/drift.dart';

import '../app_database.dart';

class TransferMatcher {
  TransferMatcher(this._db);

  final AppDatabase _db;

  /// Matches a newly captured transfer inside its caller's write transaction.
  Future<void> match({
    required String id,
    required String accountId,
    required String type,
    required int amountMinor,
    required int occurredAt,
  }) async {
    if (amountMinor <= 0 || (type != 'transfer_in' && type != 'transfer_out'))
      return;
    const window = Duration(minutes: 10);
    final table = _db.transactions;
    final opposite = type == 'transfer_in' ? 'transfer_out' : 'transfer_in';
    final query = _db.select(table)
      ..where(
        (row) =>
            row.id.equals(id).not() &
            row.deletedAt.isNull() &
            row.accountId.isNotNull() &
            row.accountId.equals(accountId).not() &
            row.transferGroupId.isNull() &
            row.type.equals(opposite) &
            row.amountMinor.equals(amountMinor) &
            row.occurredAt.isBetweenValues(
              occurredAt - window.inMilliseconds,
              occurredAt + window.inMilliseconds,
            ),
      )
      ..orderBy([
        (row) => OrderingTerm.asc(
          FunctionCallExpression<int>('abs', [
            row.occurredAt - Variable<int>(occurredAt),
          ]),
        ),
        (row) => OrderingTerm.asc(row.id),
      ])
      ..limit(1);
    final other = await query.getSingleOrNull();
    if (other == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customUpdate(
      'UPDATE transactions SET transfer_group_id = ?, is_internal_transfer = 1, '
      'updated_at = ?, version = version + 1 WHERE id IN (?, ?)',
      variables: [
        Variable<String>('captured-transfer-$id'),
        Variable<int>(now),
        Variable<String>(id),
        Variable<String>(other.id),
      ],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  }

  /// Unlinks an active internal transfer pair inside a single DB transaction.
  Future<void> unlinkTransfer(String transactionId) => _db.transaction(() async {
    final table = _db.transactions;
    final current =
        await (_db.select(table)..where(
              (row) => row.id.equals(transactionId) & row.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (current == null || current.transferGroupId == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customUpdate(
      'UPDATE transactions '
      'SET transfer_group_id = NULL, is_internal_transfer = 0, '
      'updated_at = ?, version = version + 1 '
      'WHERE transfer_group_id = ? AND deleted_at IS NULL',
      variables: [Variable<int>(now), Variable<String>(current.transferGroupId!)],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  });
}
