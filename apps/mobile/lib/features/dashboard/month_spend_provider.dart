import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/jalali.dart';
import '../../data/local/app_database.dart';
import '../../data/local/balances.dart';
import 'dashboard_state.dart';

/// SQL predicate defining which `transactions` rows (aliased as `t`) count
/// toward spending in a half-open `[startMs, endMs)` UTC millisecond range.
const String eligibleSpendTransactionsWhere =
    't.deleted_at IS NULL '
    'AND t.is_excluded = 0 '
    'AND t.is_internal_transfer = 0 '
    "AND t.direction = 'debit' "
    'AND t.amount_minor > 0 '
    'AND t.occurred_at >= ? '
    'AND t.occurred_at < ?';

String _rootCategoryIdSql(String categoryExpr) =>
    'COALESCE(tc.parent_id, '
    "CASE WHEN instr(COALESCE($categoryExpr, ''), '.') > 0 "
    "THEN substr($categoryExpr, 1, instr($categoryExpr, '.') - 1) "
    "ELSE COALESCE($categoryExpr, '') END)";

String get _spendContributionsCte {
  final unsplitRoot = _rootCategoryIdSql('e.category_id');
  final splitRoot = _rootCategoryIdSql('s.category_id');
  return '''
    WITH eligible_debits AS (
      SELECT t.id, t.occurred_at, t.category_id, t.amount_minor
      FROM transactions t
      WHERE $eligibleSpendTransactionsWhere
    ),
    spend_contributions AS (
      SELECT $unsplitRoot AS root_category_id,
        e.occurred_at, e.amount_minor
      FROM eligible_debits e
      LEFT JOIN taxonomy_categories tc ON tc.id = e.category_id
      WHERE NOT EXISTS (
        SELECT 1 FROM transaction_splits s WHERE s.transaction_id = e.id
      )
      UNION ALL
      SELECT $splitRoot AS root_category_id,
        e.occurred_at, s.amount_minor
      FROM eligible_debits e
      JOIN transaction_splits s ON s.transaction_id = e.id
      LEFT JOIN taxonomy_categories tc ON tc.id = s.category_id
    )
  ''';
}

/// Returns the half-open `[startUtc, endUtcExclusive)` UTC bounds for [month]
/// in fixed Asia/Tehran (+03:30) wall time.
({DateTime startUtc, DateTime endUtcExclusive}) jalaliMonthBoundsUtc(
  JalaliMonth month,
) => (
  startUtc: jalaliToUtc(month.year, month.month, 1),
  endUtcExclusive: jalaliToUtc(month.next.year, month.next.month, 1),
);

/// Watches monthly spend totals grouped by root category from the local Drift
/// database for `[startUtc, endUtcExclusive)`.
Stream<List<SpendBucket>> watchMonthSpend(
  AppDatabase database, {
  required DateTime startUtc,
  required DateTime endUtcExclusive,
}) {
  final startMs = startUtc.toUtc().millisecondsSinceEpoch;
  final endMs = endUtcExclusive.toUtc().millisecondsSinceEpoch;
  return database
      .customSelect(
        '''
        $_spendContributionsCte
        SELECT
          root_category_id,
          SUM(amount_minor) AS amount_rial
        FROM spend_contributions
        GROUP BY root_category_id
        HAVING SUM(amount_minor) > 0
        ORDER BY root_category_id ASC
        ''',
        variables: [Variable<int>(startMs), Variable<int>(endMs)],
        readsFrom: {
          database.transactions,
          database.transactionSplits,
          database.taxonomyCategories,
        },
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            SpendBucket(
              categoryId: row.read<String>('root_category_id'),
              amountRial: row.read<int>('amount_rial'),
            ),
        ],
      );
}

/// Watches eligible debit totals by day for a real local spending sparkline.
/// The returned points cover observed days from the start of the Jalali month;
/// missing days are zero, and no transaction text or merchant data is read.
Stream<List<int>> watchMonthSpendDailyTotals(
  AppDatabase database, {
  required DateTime startUtc,
  required DateTime endUtcExclusive,
}) {
  final startMs = startUtc.toUtc().millisecondsSinceEpoch;
  final endMs = endUtcExclusive.toUtc().millisecondsSinceEpoch;
  return database
      .customSelect(
        '''
        $_spendContributionsCte
        SELECT CAST((occurred_at - ?) / 86400000 AS INTEGER) AS day_index,
          SUM(amount_minor) AS amount_rial
        FROM spend_contributions
        GROUP BY day_index
        ORDER BY day_index ASC
        ''',
        variables: [
          Variable<int>(startMs),
          Variable<int>(endMs),
          Variable<int>(startMs),
        ],
        readsFrom: {
          database.transactions,
          database.transactionSplits,
          database.taxonomyCategories,
        },
      )
      .watch()
      .map((rows) {
        if (rows.isEmpty) return const <int>[];
        final lastDay = rows.last.read<int>('day_index');
        final totals = List<int>.filled(lastDay + 1, 0);
        for (final row in rows) {
          totals[row.read<int>('day_index')] = row.read<int>('amount_rial');
        }
        return totals;
      });
}

/// Controls whether the local SQLite database backs [monthSpendStreamProvider].
/// Kept overridable so non-Android tests default to unavailable unless enabled.
final monthSpendSupportsDatabaseProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

/// Watches SQL-aggregated [SpendBucket] totals for a Jalali month.
final monthSpendStreamProvider =
    StreamProvider.family<List<SpendBucket>, JalaliMonth>((ref, month) async* {
      final database = await ref.watch(localDatabaseProvider.future);
      final bounds = jalaliMonthBoundsUtc(month);
      yield* watchMonthSpend(
        database,
        startUtc: bounds.startUtc,
        endUtcExclusive: bounds.endUtcExclusive,
      );
    });

/// Watches daily eligible spend values for the same local Jalali month.
final monthSpendDailyStreamProvider =
    StreamProvider.family<List<int>, JalaliMonth>((ref, month) async* {
      final database = await ref.watch(localDatabaseProvider.future);
      final bounds = jalaliMonthBoundsUtc(month);
      yield* watchMonthSpendDailyTotals(
        database,
        startUtc: bounds.startUtc,
        endUtcExclusive: bounds.endUtcExclusive,
      );
    });
