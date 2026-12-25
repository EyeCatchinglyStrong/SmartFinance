import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/format/jalali.dart';
import '../../features/ledger/domain/ledger_models.dart';
import '../../features/ledger/domain/money_format.dart';
import 'app_database.dart';

const Object _unset = Object();

/// Keyset pagination cursor ordered by `(occurred_at DESC, id DESC)`.
@immutable
class LedgerCursor {
  const LedgerCursor(this.occurredAt, this.id);

  final int occurredAt;
  final String id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerCursor && occurredAt == other.occurredAt && id == other.id;

  @override
  int get hashCode => Object.hash(occurredAt, id);

  @override
  String toString() => 'LedgerCursor($occurredAt, $id)';
}

/// Immutable filter and pagination specification for local ledger queries.
@immutable
class LedgerQuery {
  const LedgerQuery({
    this.startOccurredAt,
    this.endOccurredAt,
    this.direction,
    this.accountIds = const {},
    this.categoryIds = const {},
    this.merchants = const {},
    this.merchantKeys = const {},
    this.amountMinMinor,
    this.amountMaxMinor,
    this.searchText,
    this.pageSize = 100,
    this.cursor,
  }) : assert(pageSize > 0, 'pageSize must be positive');

  final int? startOccurredAt;
  final int? endOccurredAt;
  final TransactionDirection? direction;
  final Set<String> accountIds;
  final Set<String> categoryIds;
  final Set<String> merchants;
  final Set<String> merchantKeys;
  final int? amountMinMinor;
  final int? amountMaxMinor;
  final String? searchText;
  final int pageSize;
  final LedgerCursor? cursor;

  LedgerQuery copyWith({
    Object? startOccurredAt = _unset,
    Object? endOccurredAt = _unset,
    Object? direction = _unset,
    Set<String>? accountIds,
    Set<String>? categoryIds,
    Set<String>? merchants,
    Set<String>? merchantKeys,
    Object? amountMinMinor = _unset,
    Object? amountMaxMinor = _unset,
    Object? searchText = _unset,
    int? pageSize,
    Object? cursor = _unset,
  }) {
    return LedgerQuery(
      startOccurredAt: identical(startOccurredAt, _unset)
          ? this.startOccurredAt
          : startOccurredAt as int?,
      endOccurredAt: identical(endOccurredAt, _unset)
          ? this.endOccurredAt
          : endOccurredAt as int?,
      direction: identical(direction, _unset)
          ? this.direction
          : direction as TransactionDirection?,
      accountIds: accountIds ?? this.accountIds,
      categoryIds: categoryIds ?? this.categoryIds,
      merchants: merchants ?? this.merchants,
      merchantKeys: merchantKeys ?? this.merchantKeys,
      amountMinMinor: identical(amountMinMinor, _unset)
          ? this.amountMinMinor
          : amountMinMinor as int?,
      amountMaxMinor: identical(amountMaxMinor, _unset)
          ? this.amountMaxMinor
          : amountMaxMinor as int?,
      searchText: identical(searchText, _unset)
          ? this.searchText
          : searchText as String?,
      pageSize: pageSize ?? this.pageSize,
      cursor: identical(cursor, _unset) ? this.cursor : cursor as LedgerCursor?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerQuery &&
          startOccurredAt == other.startOccurredAt &&
          endOccurredAt == other.endOccurredAt &&
          direction == other.direction &&
          setEquals(accountIds, other.accountIds) &&
          setEquals(categoryIds, other.categoryIds) &&
          setEquals(merchants, other.merchants) &&
          setEquals(merchantKeys, other.merchantKeys) &&
          amountMinMinor == other.amountMinMinor &&
          amountMaxMinor == other.amountMaxMinor &&
          searchText == other.searchText &&
          pageSize == other.pageSize &&
          cursor == other.cursor;

  @override
  int get hashCode => Object.hash(
    startOccurredAt,
    endOccurredAt,
    direction,
    Object.hashAllUnordered(accountIds),
    Object.hashAllUnordered(categoryIds),
    Object.hashAllUnordered(merchants),
    Object.hashAllUnordered(merchantKeys),
    amountMinMinor,
    amountMaxMinor,
    searchText,
    pageSize,
    cursor,
  );
}

/// Single row returned by a [LedgerPage], paired with its SQL-computed Tehran day.
@immutable
class LedgerPageRow {
  const LedgerPageRow({required this.transaction, required this.tehranDay});

  final LedgerTransaction transaction;
  final String tehranDay;
}

/// Keyset-paginated slice of ledger transactions.
@immutable
class LedgerPage {
  const LedgerPage({
    required this.rows,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<LedgerPageRow> rows;
  final LedgerCursor? nextCursor;
  final bool hasMore;
}

/// Exact integer totals and distinct match count for a [LedgerQuery].
@immutable
class LedgerTotals {
  const LedgerTotals({
    required this.spendMinor,
    required this.incomeMinor,
    required this.matchCount,
  });

  final int spendMinor;
  final int incomeMinor;
  final int matchCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LedgerTotals &&
          spendMinor == other.spendMinor &&
          incomeMinor == other.incomeMinor &&
          matchCount == other.matchCount;

  @override
  int get hashCode => Object.hash(spendMinor, incomeMinor, matchCount);

  @override
  String toString() =>
      'LedgerTotals(spendMinor: $spendMinor, incomeMinor: $incomeMinor, matchCount: $matchCount)';
}

/// SQL-backed keyset paging and aggregate totals for the local ledger.
class LedgerQueries {
  LedgerQueries(this._db, {DateTime Function()? now})
    : _now = now ?? (() => DateTime.now().toUtc());

  final AppDatabase _db;
  final DateTime Function() _now;

  Set<TableInfo<Table, Object?>> get _watchedTables => {
    _db.transactions,
    _db.transactionSplits,
    _db.accounts,
    _db.taxonomyCategories,
  };

  /// Fetches a single keyset-paginated page matching [query].
  Future<LedgerPage> fetchPage(LedgerQuery query) async {
    _validatePageSize(query.pageSize);
    final built = _buildPageSelect(query);
    final rawRows = await _db
        .customSelect(built.sql, variables: built.variables)
        .get();
    return _hydratePage(rawRows, query.pageSize);
  }

  /// Reactively watches a keyset-paginated page matching [query].
  Stream<LedgerPage> watchPage(LedgerQuery query) {
    _validatePageSize(query.pageSize);
    final built = _buildPageSelect(query);
    return _db
        .customSelect(
          built.sql,
          variables: built.variables,
          readsFrom: _watchedTables,
        )
        .watch()
        .asyncMap((rawRows) => _hydratePage(rawRows, query.pageSize));
  }

  /// Computes exact integer totals and match count in SQL for [query].
  Future<LedgerTotals> fetchTotals(LedgerQuery query) async {
    final built = _buildTotalsSelect(query);
    final row = await _db
        .customSelect(built.sql, variables: built.variables)
        .getSingle();
    return _readTotals(row);
  }

  /// Reactively watches exact integer totals and match count for [query].
  Stream<LedgerTotals> watchTotals(LedgerQuery query) {
    final built = _buildTotalsSelect(query);
    return _db
        .customSelect(
          built.sql,
          variables: built.variables,
          readsFrom: _watchedTables,
        )
        .watchSingle()
        .map(_readTotals);
  }

  void _validatePageSize(int pageSize) {
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive');
    }
  }

  LedgerTotals _readTotals(QueryRow row) => LedgerTotals(
    spendMinor: row.read<int>('spend_minor'),
    incomeMinor: row.read<int>('income_minor'),
    matchCount: row.read<int>('match_count'),
  );

  Future<LedgerPage> _hydratePage(List<QueryRow> rawRows, int pageSize) async {
    final hasMore = rawRows.length > pageSize;
    final visible = hasMore ? rawRows.sublist(0, pageSize) : rawRows;
    if (visible.isEmpty) {
      return const LedgerPage(rows: [], nextCursor: null, hasMore: false);
    }

    final txIds = [for (final row in visible) row.read<String>('id')];
    final placeholders = List.filled(txIds.length, '?').join(', ');
    final splitRows = await _db
        .customSelect(
          '''
          SELECT s.id, s.transaction_id, s.category_id, c.label_fa AS category_label_fa,
                 s.amount_minor, s.note, s.is_business
          FROM transaction_splits s
          LEFT JOIN taxonomy_categories c ON c.id = s.category_id
          WHERE s.transaction_id IN ($placeholders)
          ORDER BY s.sort_order ASC
          ''',
          variables: [for (final id in txIds) Variable<String>(id)],
        )
        .get();

    final splitsByTx = <String, List<LedgerSplitItem>>{};
    for (final split in splitRows) {
      final txId = split.read<String>('transaction_id');
      splitsByTx
          .putIfAbsent(txId, () => [])
          .add(
            LedgerSplitItem(
              id: split.read<String>('id'),
              categoryId: split.read<String>('category_id'),
              categoryLabelFa:
                  split.readNullable<String>('category_label_fa') ?? '',
              amountMinor: split.read<int>('amount_minor'),
              note: split.readNullable<String>('note') ?? '',
              isBusiness: split.read<int>('is_business') == 1,
            ),
          );
    }

    final nowUtc = _now();
    final pageRows = <LedgerPageRow>[];
    for (final row in visible) {
      final id = row.read<String>('id');
      final occurredMs = row.read<int>('occurred_at');
      final occurred = DateTime.fromMillisecondsSinceEpoch(
        occurredMs,
        isUtc: true,
      );
      final isInternal = row.read<int>('is_internal_transfer') == 1;
      final rawDirection = row.read<String>('direction');
      final sourceStr = row.read<String>('source');
      final classLevel = row.read<String>('class_level');

      pageRows.add(
        LedgerPageRow(
          tehranDay: row.read<String>('tehran_day'),
          transaction: LedgerTransaction(
            id: id,
            accountId: row.readNullable<String>('account_id') ?? '',
            accountTitle: row.readNullable<String>('account_title') ?? '',
            merchant: row.readNullable<String>('merchant_text') ?? '',
            categoryId: row.readNullable<String>('category_id') ?? '',
            categoryLabelFa:
                row.readNullable<String>('category_label_fa') ?? '',
            direction: isInternal
                ? TransactionDirection.transfer
                : rawDirection == 'credit'
                ? TransactionDirection.credit
                : TransactionDirection.debit,
            amountMinor: row.read<int>('amount_minor'),
            occurredAt: occurred,
            jalaliDayLabel: formatDayHeader(occurred, nowUtc),
            jalaliDateText: formatDayHeader(occurred, nowUtc),
            timeText: formatTime(occurred),
            trackingCode: sourceStr == 'manual'
                ? ''
                : row.readNullable<String>('reference_code') ?? '',
            source: sourceStr == 'manual'
                ? TransactionSource.manual
                : sourceStr == 'notification'
                ? TransactionSource.notification
                : TransactionSource.sms,
            level: switch (classLevel) {
              'user_rule' => ClassificationLevel.userRule,
              'deterministic' => ClassificationLevel.deterministic,
              'dictionary' => ClassificationLevel.dictionary,
              'retrieval' => ClassificationLevel.embedding,
              'llm' => ClassificationLevel.llm,
              'none' || 'cache' => ClassificationLevel.unclassified,
              _ => ClassificationLevel.manual,
            },
            modelId: row.readNullable<String>('model_id') ?? '',
            promptVersion: row.readNullable<String>('prompt_version') ?? '',
            confidencePercent:
                ((row.readNullable<double>('confidence') ?? 0) * 100).round(),
            note: row.readNullable<String>('note') ?? '',
            splits: List.unmodifiable(splitsByTx[id] ?? const []),
            isBusiness: row.read<int>('is_business') == 1,
            isInternalTransfer: isInternal,
            isExcluded: row.read<int>('is_excluded') == 1,
          ),
        ),
      );
    }

    final lastRow = visible.last;
    final nextCursor = hasMore
        ? LedgerCursor(
            lastRow.read<int>('occurred_at'),
            lastRow.read<String>('id'),
          )
        : null;
    return LedgerPage(
      rows: List.unmodifiable(pageRows),
      nextCursor: nextCursor,
      hasMore: hasMore,
    );
  }

  ({String sql, List<Variable<Object>> variables}) _buildPageSelect(
    LedgerQuery query,
  ) {
    final where = _buildWhereClause(query, includeCursor: true);
    final variables = <Variable<Object>>[
      ...where.variables,
      Variable<int>(query.pageSize + 1),
    ];
    final sql =
        '''
      SELECT
        t.id,
        t.account_id,
        a.alias AS account_title,
        t.merchant_text,
        t.category_id,
        c.label_fa AS category_label_fa,
        t.direction,
        t.amount_minor,
        t.occurred_at,
        date((t.occurred_at / 1000) + 12600, 'unixepoch') AS tehran_day,
        t.reference_code,
        t.source,
        t.class_level,
        t.model_id,
        t.prompt_version,
        t.confidence,
        t.note,
        t.is_business,
        t.is_internal_transfer,
        t.is_excluded
      FROM transactions t
      LEFT JOIN accounts a ON a.id = t.account_id
      LEFT JOIN taxonomy_categories c ON c.id = t.category_id
      WHERE ${where.sql}
      ORDER BY t.occurred_at DESC, t.id DESC
      LIMIT ?
    ''';
    return (sql: sql, variables: variables);
  }

  ({String sql, List<Variable<Object>> variables}) _buildTotalsSelect(
    LedgerQuery query,
  ) {
    final variables = <Variable<Object>>[];
    final sortedCategories = query.categoryIds.toList()..sort();

    String amountExpr() {
      if (sortedCategories.isEmpty) {
        return 't.amount_minor';
      }
      final splitMatch = _categoryPredicate(
        's.category_id',
        sortedCategories,
        variables,
      );
      return '''
        CASE
          WHEN EXISTS (SELECT 1 FROM transaction_splits s WHERE s.transaction_id = t.id)
          THEN COALESCE((
            SELECT SUM(s.amount_minor)
            FROM transaction_splits s
            WHERE s.transaction_id = t.id AND ($splitMatch)
          ), 0)
          ELSE t.amount_minor
        END
      ''';
    }

    final spendAmount = amountExpr();
    final incomeAmount = amountExpr();
    final where = _buildWhereClause(query, includeCursor: false);
    variables.addAll(where.variables);

    final sql =
        '''
      SELECT
        COALESCE(SUM(CASE
          WHEN t.is_internal_transfer = 0 AND t.is_excluded = 0 AND t.direction = 'debit'
          THEN $spendAmount
          ELSE 0
        END), 0) AS spend_minor,
        COALESCE(SUM(CASE
          WHEN t.is_internal_transfer = 0 AND t.is_excluded = 0 AND t.direction = 'credit'
          THEN $incomeAmount
          ELSE 0
        END), 0) AS income_minor,
        COUNT(*) AS match_count
      FROM transactions t
      WHERE ${where.sql}
    ''';
    return (sql: sql, variables: variables);
  }

  ({String sql, List<Variable<Object>> variables}) _buildWhereClause(
    LedgerQuery query, {
    required bool includeCursor,
  }) {
    final clauses = <String>['t.deleted_at IS NULL'];
    final variables = <Variable<Object>>[];

    if (query.startOccurredAt != null) {
      clauses.add('t.occurred_at >= ?');
      variables.add(Variable<int>(query.startOccurredAt!));
    }
    if (query.endOccurredAt != null) {
      clauses.add('t.occurred_at <= ?');
      variables.add(Variable<int>(query.endOccurredAt!));
    }
    if (query.direction != null) {
      switch (query.direction!) {
        case TransactionDirection.transfer:
          clauses.add('t.is_internal_transfer = 1');
        case TransactionDirection.debit:
          clauses.add("t.is_internal_transfer = 0 AND t.direction = 'debit'");
        case TransactionDirection.credit:
          clauses.add("t.is_internal_transfer = 0 AND t.direction = 'credit'");
      }
    }
    if (query.accountIds.isNotEmpty) {
      final sortedAccounts = query.accountIds.toList()..sort();
      final placeholders = List.filled(sortedAccounts.length, '?').join(', ');
      clauses.add('t.account_id IN ($placeholders)');
      for (final id in sortedAccounts) {
        variables.add(Variable<String>(id));
      }
    }
    if (query.categoryIds.isNotEmpty) {
      final sortedCategories = query.categoryIds.toList()..sort();
      final splitPred = _categoryPredicate(
        's.category_id',
        sortedCategories,
        variables,
      );
      final txPred = _categoryPredicate(
        't.category_id',
        sortedCategories,
        variables,
      );
      clauses.add('''
        (
          (EXISTS (SELECT 1 FROM transaction_splits s WHERE s.transaction_id = t.id)
            AND EXISTS (SELECT 1 FROM transaction_splits s WHERE s.transaction_id = t.id AND ($splitPred)))
          OR
          (NOT EXISTS (SELECT 1 FROM transaction_splits s WHERE s.transaction_id = t.id)
            AND ($txPred))
        )
      ''');
    }
    if (query.amountMinMinor != null) {
      clauses.add('t.amount_minor >= ?');
      variables.add(Variable<int>(query.amountMinMinor!));
    }
    if (query.amountMaxMinor != null) {
      clauses.add('t.amount_minor <= ?');
      variables.add(Variable<int>(query.amountMaxMinor!));
    }
    final merchants = query.merchants
        .map(MoneyFormat.normalizeSearchText)
        .where((merchant) => merchant.isNotEmpty)
        .toSet();
    final merchantPredicates = <String>[];
    if (query.merchantKeys.isNotEmpty) {
      final placeholders = List.filled(
        query.merchantKeys.length,
        '?',
      ).join(', ');
      merchantPredicates.add('t.merchant_key IN ($placeholders)');
      variables.addAll(query.merchantKeys.map(Variable<String>.new));
    }
    if (merchants.isNotEmpty) {
      final matches = List.filled(
        merchants.length,
        'instr(merchant_name, ?) > 0',
      ).join(' OR ');
      merchantPredicates.add('''
        EXISTS (SELECT 1 FROM ledger_fts WHERE rowid = t.rowid AND ($matches))
      ''');
      variables.addAll(merchants.map(Variable<String>.new));
    }
    if (merchantPredicates.isNotEmpty) {
      clauses.add("(${merchantPredicates.join(' OR ')})");
    }
    if (query.searchText != null) {
      final normalized = MoneyFormat.normalizeSearchText(query.searchText!);
      if (normalized.isNotEmpty) {
        final amounts = MoneyFormat.searchAmountCandidates(normalized);
        if (amounts != null) {
          final placeholders = List.filled(amounts.length, '?').join(', ');
          clauses.add('t.amount_minor IN ($placeholders)');
          variables.addAll(amounts.map(Variable<int>.new));
        } else {
          final tokens = RegExp(r'[\p{L}\p{M}\p{Nd}]+', unicode: true)
              .allMatches(normalized)
              .take(20)
              .map((match) => '"${match[0]}"*')
              .join(' AND ');
          if (tokens.isEmpty) {
            clauses.add('1 = 0');
          } else {
            clauses.add(
              't.rowid IN (SELECT rowid FROM ledger_fts WHERE ledger_fts MATCH ?)',
            );
            variables.add(Variable<String>(tokens));
          }
        }
      }
    }
    if (query.accountIds.length != 1) {
      // Collapse a pair only when both legs match the filters, before paging.
      final pairedFilters = clauses.join(' AND ').replaceAll('t.', 'paired.');
      clauses.add('''
        (t.is_internal_transfer = 0 OR t.direction != 'credit' OR NOT EXISTS (
          SELECT 1 FROM transactions paired
          WHERE paired.transfer_group_id = t.transfer_group_id
            AND paired.is_internal_transfer = 1 AND paired.direction = 'debit'
            AND $pairedFilters
        ))
      ''');
      variables.addAll([...variables]);
    }
    if (includeCursor && query.cursor != null) {
      clauses.add('(t.occurred_at < ? OR (t.occurred_at = ? AND t.id < ?))');
      variables.add(Variable<int>(query.cursor!.occurredAt));
      variables.add(Variable<int>(query.cursor!.occurredAt));
      variables.add(Variable<String>(query.cursor!.id));
    }

    return (sql: clauses.join(' AND '), variables: variables);
  }

  String _categoryPredicate(
    String column,
    List<String> sortedCategories,
    List<Variable<Object>> variables,
  ) {
    final parts = <String>[];
    for (final categoryId in sortedCategories) {
      parts.add("($column = ? OR $column LIKE ? ESCAPE '\\')");
      variables.add(Variable<String>(categoryId));
      variables.add(Variable<String>('${_escapeLike(categoryId)}.%'));
    }
    return parts.join(' OR ');
  }

  String _escapeLike(String input) => input
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
}
