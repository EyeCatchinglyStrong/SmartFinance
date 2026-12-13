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
  final unsplitRoot = _rootCategoryIdSql('e.category_id');
  final splitRoot = _rootCategoryIdSql('s.category_id');

  return database
      .customSelect(
        '''
        WITH eligible_debits AS (
          SELECT
            t.id,
            t.category_id,
            t.amount_minor
          FROM transactions t
          WHERE $eligibleSpendTransactionsWhere
        ),
        spend_contributions AS (
          SELECT
            $unsplitRoot AS root_category_id,
            e.amount_minor AS amount_minor
          FROM eligible_debits e
          LEFT JOIN taxonomy_categories tc ON tc.id = e.category_id
          WHERE NOT EXISTS (
            SELECT 1
            FROM transaction_splits s
            WHERE s.transaction_id = e.id
          )
          UNION ALL
          SELECT
            $splitRoot AS root_category_id,
            s.amount_minor AS amount_minor
          FROM eligible_debits e
          JOIN transaction_splits s ON s.transaction_id = e.id
          LEFT JOIN taxonomy_categories tc ON tc.id = s.category_id
        )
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
