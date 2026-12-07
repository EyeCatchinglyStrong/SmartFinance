import 'package:drift/drift.dart';

import '../app_database.dart';
import '../fingerprint.dart';
import 'transfer_matcher.dart';

class TransactionRepository {
  TransactionRepository(this._db, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _now;

  Future<String> insertCaptured(
    TransactionsCompanion draft, {
    required String sender,
    required String last4,
  }) async {
    final accountId = draft.accountId.value;
    const windowMs = 180000;
    final occurredAt = draft.occurredAt.value;
    Future<String> fingerprintAt(int timestamp) => transactionFingerprint(
      accountId: accountId,
      sender: sender,
      last4: last4,
      direction: draft.direction.value,
      amountMinor: draft.amountMinor.value,
      occurredAt: timestamp,
      referenceCode: draft.referenceCode.value,
    );
    final fingerprints = await Future.wait([
      fingerprintAt(occurredAt),
      fingerprintAt(occurredAt - windowMs),
      fingerprintAt(occurredAt + windowMs),
    ]);
    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.transactions)
                ..where(
                  (row) =>
                      row.fingerprint.isIn(fingerprints) &
                      row.deletedAt.isNull() &
                      row.occurredAt.isBiggerOrEqualValue(
                        occurredAt - windowMs,
                      ) &
                      row.occurredAt.isSmallerOrEqualValue(
                        occurredAt + windowMs,
                      ),
                )
                ..orderBy([
                  (row) => OrderingTerm.asc(row.capturedAt),
                  (row) => OrderingTerm.asc(row.id),
                ])
                ..limit(1))
              .getSingleOrNull();
      if (existing == null) {
        await _db
            .into(_db.transactions)
            .insert(draft.copyWith(fingerprint: Value(fingerprints.first)));
        if (accountId != null && draft.transferGroupId.value == null) {
          await TransferMatcher(_db).match(
            id: draft.id.value,
            accountId: accountId,
            type: draft.type.value,
            amountMinor: draft.amountMinor.value,
            occurredAt: occurredAt,
          );
        }
      } else if (existing.balanceAfterMinor == null &&
          draft.balanceAfterMinor.value != null) {
        await (_db.update(
          _db.transactions,
        )..where((row) => row.id.equals(existing.id))).write(
          TransactionsCompanion(
            balanceAfterMinor: draft.balanceAfterMinor,
            updatedAt: Value(_now()),
            version: Value(existing.version + 1),
          ),
        );
      }
      if (accountId != null) {
        final account = await (_db.select(
          _db.accounts,
        )..where((row) => row.id.equals(accountId))).getSingle();
        final received = draft.capturedAt.value;
        final occurred = draft.occurredAt.value;
        final balance = draft.balanceAfterMinor.value;
        final advancesMessage = received > (account.lastMessageAt ?? -1);
        final advancesBalance =
            balance != null && occurred >= (account.reportedBalanceAt ?? -1);
        if (advancesMessage || advancesBalance) {
          await (_db.update(
            _db.accounts,
          )..where((row) => row.id.equals(accountId))).write(
            AccountsCompanion(
              lastMessageAt: advancesMessage
                  ? Value(received)
                  : const Value.absent(),
              reportedBalanceMinor: advancesBalance
                  ? Value(balance)
                  : const Value.absent(),
              reportedBalanceAt: advancesBalance
                  ? Value(occurred)
                  : const Value.absent(),
              updatedAt: Value(_now()),
              version: Value(account.version + 1),
            ),
          );
        }
      }
      return existing?.id ?? draft.id.value;
    });
  }

  Future<void> insertManual(TransactionsCompanion draft) async {
    final fingerprint = await transactionFingerprint(
      accountId: draft.accountId.value,
      sender: 'manual',
      last4: '',
      direction: draft.direction.value,
      amountMinor: draft.amountMinor.value,
      occurredAt: draft.occurredAt.value,
      referenceCode: draft.referenceCode.value,
    );
    await _db
        .into(_db.transactions)
        .insert(
          draft.copyWith(
            source: const Value('manual'),
            fingerprint: Value(fingerprint),
          ),
        );
  }

  Future<void> update(String id, TransactionsCompanion patch) async {
    if (patch.id.present ||
        patch.deletedAt.present ||
        patch.createdAt.present) {
      throw ArgumentError('Identity and deletion state cannot be patched.');
    }
    await _write(id, patch, deleted: false);
  }

  Future<void> softDelete(String id) => _write(
    id,
    TransactionsCompanion(deletedAt: Value(_now())),
    deleted: false,
  );

  Future<void> restore(String id) => _write(
    id,
    const TransactionsCompanion(deletedAt: Value(null)),
    deleted: true,
  );

  Future<void> _write(
    String id,
    TransactionsCompanion patch, {
    required bool deleted,
  }) {
    return _db.transaction(() async {
      final current =
          await (_db.select(_db.transactions)..where(
                (row) =>
                    row.id.equals(id) &
                    (deleted
                        ? row.deletedAt.isNotNull()
                        : row.deletedAt.isNull()),
              ))
              .getSingleOrNull();
      if (current == null) return;

      if (patch.amountMinor.present &&
          patch.amountMinor.value != current.amountMinor) {
        final splits = await (_db.select(
          _db.transactionSplits,
        )..where((row) => row.transactionId.equals(id))).get();
        if (splits.isNotEmpty &&
            splits.fold(0, (sum, row) => sum + row.amountMinor) !=
                patch.amountMinor.value) {
          throw ArgumentError('Transaction amount must match its splits.');
        }
      }
      await (_db.update(
        _db.transactions,
      )..where((row) => row.id.equals(id))).write(
        patch.copyWith(
          version: Value(current.version + 1),
          updatedAt: Value(_now()),
        ),
      );
    });
  }

  Future<int> purgeDeletedOlderThan([
    Duration retention = const Duration(days: 30),
  ]) =>
      (_db.delete(_db.transactions)..where(
            (row) => row.deletedAt.isSmallerThanValue(
              _now() - retention.inMilliseconds,
            ),
          ))
          .go();

  Stream<List<Transaction>> watchLedger({
    String? accountId,
    String? categoryId,
    String? status,
    int? from,
    int? until,
  }) {
    return (_db.select(_db.transactions)
          ..where(
            (row) =>
                row.deletedAt.isNull() &
                (accountId == null
                    ? const Constant(true)
                    : row.accountId.equals(accountId)) &
                (categoryId == null
                    ? const Constant(true)
                    : row.categoryId.equals(categoryId)) &
                (status == null
                    ? const Constant(true)
                    : row.status.equals(status)) &
                (from == null
                    ? const Constant(true)
                    : row.occurredAt.isBiggerOrEqualValue(from)) &
                (until == null
                    ? const Constant(true)
                    : row.occurredAt.isSmallerThanValue(until)),
          )
          ..orderBy([
            (row) => OrderingTerm.desc(row.occurredAt),
            (row) => OrderingTerm.desc(row.id),
          ]))
        .watch();
  }
}
