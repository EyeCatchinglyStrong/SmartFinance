import 'package:drift/drift.dart';

import '../../../core/format/jalali.dart';
import '../../../features/ledger/domain/ledger_models.dart';
import '../../../features/ledger/domain/money_format.dart';
import '../../../ingestion/privacy/merchant_key.dart';
import '../app_database.dart';
import 'account_repository.dart';
import 'split_repository.dart';
import 'transaction_repository.dart';

class TrashedTransaction {
  const TrashedTransaction(
    this.id,
    this.title,
    this.amountMinor,
    this.deletedAt,
  );

  final String id;
  final String title;
  final int amountMinor;
  final DateTime deletedAt;
}

class LedgerStorage {
  LedgerStorage(this._db);

  final AppDatabase _db;

  Stream<List<TrashedTransaction>> watchTrash() =>
      (_db.select(_db.transactions)
            ..where((row) => row.deletedAt.isNotNull())
            ..orderBy([(row) => OrderingTerm.desc(row.deletedAt)]))
          .watch()
          .map(
            (rows) => [
              for (final row in rows)
                TrashedTransaction(
                  row.id,
                  row.merchantText ?? '',
                  row.amountMinor,
                  DateTime.fromMillisecondsSinceEpoch(
                    row.deletedAt!,
                    isUtc: true,
                  ),
                ),
            ],
          );

  Future<void> restoreTrash(String id) => _db.transaction(() async {
    final row =
        await (_db.select(_db.transactions)
              ..where((row) => row.id.equals(id) & row.deletedAt.isNotNull()))
            .getSingleOrNull();
    if (row == null) return;
    final repository = TransactionRepository(_db);
    await repository.restore(id);
    if (row.transferGroupId != null) {
      await repository.update(
        id,
        const TransactionsCompanion(
          transferGroupId: Value(null),
          isInternalTransfer: Value(0),
        ),
      );
    }
  });

  Stream<Set<String>> watchSearchMatches(String query) {
    final text = MoneyFormat.normalizeSearchText(query);
    final numeric = RegExp(r'^[0-9,٬،\s]+$').hasMatch(text)
        ? int.tryParse(text.replaceAll(RegExp(r'[,٬،\s]'), ''))
        : null;
    if (numeric != null) {
      final asToman = numeric <= 922337203685477580 ? numeric * 10 : numeric;
      return _db
          .customSelect(
            'SELECT id FROM transactions WHERE deleted_at IS NULL AND amount_minor IN (?, ?)',
            variables: [Variable<int>(numeric), Variable<int>(asToman)],
            readsFrom: {_db.transactions},
          )
          .watch()
          .map((rows) => {for (final row in rows) row.read<String>('id')});
    }
    final tokens = RegExp(
      r'[\p{L}\p{M}\p{Nd}]+',
      unicode: true,
    ).allMatches(text).take(20).map((match) => '"${match[0]}"*').join(' AND ');
    if (tokens.isEmpty) return Stream.value(const {});
    return _db
        .customSelect(
          'SELECT t.id FROM ledger_fts JOIN transactions t ON t.rowid = ledger_fts.rowid '
          'WHERE ledger_fts MATCH ? AND t.deleted_at IS NULL',
          variables: [Variable<String>(tokens)],
          readsFrom: {_db.transactions, _db.transactionSplits},
        )
        .watch()
        .map((rows) => {for (final row in rows) row.read<String>('id')});
  }

  Future<void> saveManual(
    LedgerTransaction transaction,
    LedgerAccount account,
  ) {
    return _db.transaction(() async {
      await _ensureAccount(account, transaction.occurredAt);
      await _insert(
        transaction,
        account.id,
        direction: transaction.direction.name,
        type: transaction.direction == TransactionDirection.credit
            ? (transaction.categoryId == 'income.salary' ? 'salary' : 'other')
            : 'purchase',
      );
    });
  }

  Future<void> saveTransfer(
    LedgerTransaction transaction,
    LedgerAccount from,
    LedgerAccount to,
  ) {
    if (from.id == to.id || transaction.amountMinor <= 0) {
      throw ArgumentError(
        'The transfer requires distinct accounts and a positive amount.',
      );
    }
    return _db.transaction(() async {
      await _ensureAccount(from, transaction.occurredAt);
      await _ensureAccount(to, transaction.occurredAt);
      await _insert(
        transaction,
        from.id,
        direction: 'debit',
        type: 'transfer_out',
        transferGroup: transaction.id,
      );
      await _insert(
        transaction,
        to.id,
        id: '${transaction.id}-credit',
        direction: 'credit',
        type: 'transfer_in',
        transferGroup: transaction.id,
      );
    });
  }

  Future<void> _ensureAccount(
    LedgerAccount account,
    DateTime firstTransaction,
  ) async {
    final existing = await (_db.select(
      _db.accounts,
    )..where((row) => row.id.equals(account.id))).getSingleOrNull();
    if (existing != null) {
      if (existing.deletedAt != null)
        throw StateError('The account was deleted.');
      return;
    }
    final suffix = RegExp(r'[0-9]{4}$').firstMatch(account.maskedPan)?.group(0);
    await AccountRepository(
      _db,
      now: () => firstTransaction.millisecondsSinceEpoch,
    ).create(
      id: account.id,
      kind: account.isCash ? 'cash' : 'card',
      alias: account.title,
      last4: account.isCash ? null : suffix,
      initialBalanceMinor: account.balanceMinor,
    );
  }

  Future<void> _insert(
    LedgerTransaction transaction,
    String accountId, {
    required String direction,
    required String type,
    String? transferGroup,
    String? id,
  }) async {
    final timestamp = transaction.occurredAt.millisecondsSinceEpoch;
    final now = DateTime.now().millisecondsSinceEpoch;
    final category =
        await (_db.select(_db.taxonomyCategories)..where(
              (row) =>
                  row.id.equals(transaction.categoryId) &
                  row.isActive.equals(1),
            ))
            .getSingleOrNull();
    await TransactionRepository(_db).insertManual(
      TransactionsCompanion.insert(
        id: id ?? transaction.id,
        accountId: Value(accountId),
        occurredAt: timestamp,
        capturedAt: now,
        amountMinor: transaction.amountMinor,
        direction: direction,
        type: type,
        merchantText: Value(transaction.merchant),
        merchantKey: Value(merchantKey(transaction.merchant)),
        categoryId: Value(category?.id),
        status: 'confirmed',
        source: 'manual',
        classLevel: const Value('manual'),
        fingerprint: '',
        referenceCode: Value(transaction.id),
        note: Value(transaction.note),
        isBusiness: Value(transaction.isBusiness ? 1 : 0),
        isInternalTransfer: Value(transferGroup == null ? 0 : 1),
        transferGroupId: Value(transferGroup),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> update(LedgerTransaction transaction) =>
      _db.transaction(() async {
        final category =
            await (_db.select(_db.taxonomyCategories)..where(
                  (row) =>
                      row.id.equals(transaction.categoryId) &
                      row.isActive.equals(1),
                ))
                .getSingleOrNull();
        await TransactionRepository(_db).update(
          transaction.id,
          TransactionsCompanion(
            note: Value(transaction.note),
            categoryId: Value(category?.id),
            isBusiness: Value(transaction.isBusiness ? 1 : 0),
          ),
        );
        final splits = SplitRepository(_db);
        if (transaction.splits.isEmpty) {
          await splits.clearSplits(transaction.id);
          return;
        }
        await splits.replaceSplits(transaction.id, [
          for (final (index, split) in transaction.splits.indexed)
            TransactionSplitsCompanion(
              id: Value('${transaction.id}-split-$index'),
              categoryId: Value(split.categoryId),
              amountMinor: Value(split.amountMinor),
              note: Value(split.note),
              isBusiness: Value(split.isBusiness ? 1 : 0),
            ),
        ]);
      });

  Future<Future<void> Function()> delete(String id) =>
      _db.transaction(() async {
        final current =
            await (_db.select(_db.transactions)
                  ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
                .getSingleOrNull();
        if (current == null) return () async {};
        final group = current.transferGroupId;
        final repository = TransactionRepository(_db);
        final counterpart = group == null
            ? null
            : await (_db.select(_db.transactions)..where(
                    (row) =>
                        row.id.equals(id).not() &
                        row.transferGroupId.equals(group) &
                        row.deletedAt.isNull(),
                  ))
                  .getSingleOrNull();
        if (counterpart != null) {
          await repository.update(
            counterpart.id,
            const TransactionsCompanion(
              transferGroupId: Value(null),
              isInternalTransfer: Value(0),
            ),
          );
        }
        await repository.softDelete(id);
        final elapsed = Stopwatch()..start();
        return () => _db.transaction(() async {
          if (elapsed.elapsed >= const Duration(seconds: 5)) return;
          final deleted =
              await (_db.select(_db.transactions)..where(
                    (row) =>
                        row.id.equals(id) &
                        row.deletedAt.isNotNull() &
                        row.version.equals(current.version + 1),
                  ))
                  .getSingleOrNull();
          if (deleted == null) return;
          final canRelink =
              counterpart != null &&
              await (_db.select(_db.transactions)..where(
                        (row) =>
                            row.id.equals(counterpart.id) &
                            row.deletedAt.isNull() &
                            row.version.equals(counterpart.version + 1) &
                            row.transferGroupId.isNull(),
                      ))
                      .getSingleOrNull() !=
                  null;
          await repository.restore(id);
          if (canRelink) {
            await repository.update(
              counterpart!.id,
              TransactionsCompanion(
                transferGroupId: Value(group),
                isInternalTransfer: const Value(1),
              ),
            );
          } else if (group != null) {
            await repository.update(
              id,
              const TransactionsCompanion(
                transferGroupId: Value(null),
                isInternalTransfer: Value(0),
              ),
            );
          }
        });
      });

  Stream<List<LedgerTransaction>> watchTransactions() {
    final transactions = _db.transactions;
    final accounts = _db.accounts;
    final categories = _db.taxonomyCategories;
    return (_db.select(transactions).join([
            leftOuterJoin(
              accounts,
              accounts.id.equalsExp(transactions.accountId),
            ),
            leftOuterJoin(
              categories,
              categories.id.equalsExp(transactions.categoryId),
            ),
          ])
          ..where(transactions.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(transactions.occurredAt),
            OrderingTerm.desc(transactions.id),
          ]))
        .watch()
        .asyncMap((rows) async {
          final splits = await (_db.select(
            _db.transactionSplits,
          )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
          final categoryNames = {
            for (final row in await _db.select(categories).get())
              row.id: row.labelFa,
          };
          final splitItems = <String, List<LedgerSplitItem>>{};
          for (final split in splits) {
            splitItems
                .putIfAbsent(split.transactionId, () => [])
                .add(
                  LedgerSplitItem(
                    id: split.id,
                    categoryId: split.categoryId,
                    categoryLabelFa: categoryNames[split.categoryId] ?? '',
                    amountMinor: split.amountMinor,
                    note: split.note ?? '',
                    isBusiness: split.isBusiness == 1,
                  ),
                );
          }
          final items = <LedgerTransaction>[];
          for (final result in rows) {
            final row = result.readTable(transactions);
            final linkedAccount = result.readTableOrNull(accounts);
            final category = result.readTableOrNull(categories);
            if (row.isInternalTransfer == 1 && row.direction == 'credit')
              continue;
            final occurred = DateTime.fromMillisecondsSinceEpoch(
              row.occurredAt,
              isUtc: true,
            );
            items.add(
              LedgerTransaction(
                id: row.id,
                accountId: row.accountId ?? '',
                accountTitle: linkedAccount?.alias ?? '',
                merchant: row.merchantText ?? '',
                categoryId: row.categoryId ?? '',
                categoryLabelFa: category?.labelFa ?? '',
                direction: row.isInternalTransfer == 1
                    ? TransactionDirection.transfer
                    : row.direction == 'credit'
                    ? TransactionDirection.credit
                    : TransactionDirection.debit,
                amountMinor: row.amountMinor,
                occurredAt: occurred,
                jalaliDayLabel: formatDayHeader(occurred, DateTime.now()),
                jalaliDateText: formatDayHeader(occurred, DateTime.now()),
                timeText: formatTime(occurred),
                trackingCode: row.source == 'manual'
                    ? ''
                    : row.referenceCode ?? '',
                source: row.source == 'manual'
                    ? TransactionSource.manual
                    : row.source == 'notification'
                    ? TransactionSource.notification
                    : TransactionSource.sms,
                level: switch (row.classLevel) {
                  'user_rule' => ClassificationLevel.userRule,
                  'deterministic' => ClassificationLevel.deterministic,
                  'dictionary' => ClassificationLevel.dictionary,
                  'retrieval' => ClassificationLevel.embedding,
                  'llm' => ClassificationLevel.llm,
                  'none' || 'cache' => ClassificationLevel.unclassified,
                  _ => ClassificationLevel.manual,
                },
                modelId: row.modelId ?? '',
                promptVersion: row.promptVersion ?? '',
                confidencePercent: ((row.confidence ?? 0) * 100).round(),
                note: row.note ?? '',
                splits: splitItems[row.id] ?? const [],
                isBusiness: row.isBusiness == 1,
                isInternalTransfer: row.isInternalTransfer == 1,
                isExcluded: row.isExcluded == 1,
              ),
            );
          }
          return items;
        });
  }
}
