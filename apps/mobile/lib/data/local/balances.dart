import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'vault.dart';

class AccountBalance {
  const AccountBalance({
    required this.computedMinor,
    required this.reportedMinor,
    required this.reportedAt,
  });

  final int computedMinor;
  final int? reportedMinor;
  final int? reportedAt;
}

@visibleForTesting
final localVaultOpenerProvider = Provider<Future<AppDatabase> Function()>(
  (ref) => openLocalVault,
);

final localDatabaseProvider = FutureProvider<AppDatabase>((ref) {
  final opening = ref.watch(localVaultOpenerProvider)();
  ref.onDispose(() {
    unawaited(
      opening.then<void>(
        (database) => database.close(),
        onError: (Object _) {},
      ),
    );
  });
  return opening;
});

final computedBalanceProvider = StreamProvider.family<AccountBalance?, String>((
  ref,
  accountId,
) async* {
  final database = await ref.watch(localDatabaseProvider.future);
  yield* watchComputedBalance(database, accountId);
});

Stream<AccountBalance?> watchComputedBalance(
  AppDatabase database,
  String accountId,
) {
  return database
      .customSelect(
        '''
    SELECT a.initial_balance_minor + COALESCE(SUM(
      CASE t.direction
        WHEN 'credit' THEN t.amount_minor
        WHEN 'debit' THEN -t.amount_minor
        ELSE 0
      END
    ), 0) AS computed_minor, a.reported_balance_minor, a.reported_balance_at
    FROM accounts a
    LEFT JOIN transactions t
      ON t.account_id = a.id
      AND t.deleted_at IS NULL
      AND t.occurred_at >= a.created_at
    WHERE a.id = ? AND a.deleted_at IS NULL
    GROUP BY a.id
    ''',
        variables: [Variable<String>(accountId)],
        readsFrom: {database.accounts, database.transactions},
      )
      .watchSingleOrNull()
      .map((row) {
        if (row == null) return null;
        return AccountBalance(
          computedMinor: row.read<int>('computed_minor'),
          reportedMinor: row.readNullable<int>('reported_balance_minor'),
          reportedAt: row.readNullable<int>('reported_balance_at'),
        );
      });
}
