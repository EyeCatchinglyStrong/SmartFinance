import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/format/jalali.dart';
import '../../data/local/repositories/crypto_sync.dart';
import '../../data/local/repositories/review_repository.dart';
import '../accounts/accounts_provider.dart';
import '../ledger/data/ledger_repository.dart';
import '../ledger/domain/ledger_models.dart';
import 'dashboard_state.dart';
import 'month_spend_provider.dart';

/// Time source used for month selection and rollover scheduling.
abstract interface class DashboardClock {
  DateTime nowUtc();

  /// Schedules [callback] and returns a cancellation function.
  void Function() schedule(Duration delay, void Function() callback);
}

class _SystemDashboardClock implements DashboardClock {
  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  void Function() schedule(Duration delay, void Function() callback) {
    final timer = Timer(delay, callback);
    return timer.cancel;
  }
}

final dashboardClockProvider = Provider<DashboardClock>(
  (ref) => _SystemDashboardClock(),
);

/// Converts UTC instants with the existing fixed Tehran offset/Jalali helper.
JalaliMonth jalaliMonthFor(DateTime utc) {
  final date = toJalali(utc);
  return JalaliMonth(date.year, date.month);
}

DateTime _monthStartUtc(JalaliMonth month) {
  final tehranCalendarDate = Jalali(month.year, month.month, 1).toDateTime();
  return DateTime.utc(
    tehranCalendarDate.year,
    tehranCalendarDate.month,
    tehranCalendarDate.day,
  ).subtract(const Duration(hours: 3, minutes: 30));
}

final dashboardCurrentMonthProvider = Provider<JalaliMonth>((ref) {
  final clock = ref.watch(dashboardClockProvider);
  final now = clock.nowUtc();
  final month = jalaliMonthFor(now);
  final delay = _monthStartUtc(month.next).difference(now);
  final cancel = clock.schedule(delay, ref.invalidateSelf);
  ref.onDispose(cancel);
  return month;
});

/// Sum two Rial amounts without allowing the result to leave signed int64.
int addKnownRials(int left, int right) {
  return _checkedRials(BigInt.from(left) + BigInt.from(right));
}

int _checkedRials(BigInt value) {
  final minValue = BigInt.from(-9223372036854775808);
  final maxValue = BigInt.from(9223372036854775807);
  if (value < minValue || value > maxValue) {
    throw RangeError('Rial total is outside the signed int64 range.');
  }
  return value.toInt();
}

/// Adapts the same local account feed as S07. Dashboard includes active cards,
/// deposits and cash wallets in its bank breakdown.
final dashboardAccountsProvider = Provider<AccountsSnapshot>((ref) {
  final snapshot = ref.watch(s07AccountSnapshotProvider);
  if (snapshot.isLoading) return const AccountsSnapshot.loading();
  if (snapshot.hasError || !snapshot.hasValue) {
    return const AccountsSnapshot.unavailable();
  }

  final accounts = <DisplayAccountBalance>[];
  DateTime? latestBankMessageAt;
  var balancesKnown = true;
  var hasArchivedAccounts = false;
  for (final record in snapshot.requireValue.accounts) {
    final messageAt = record.lastMessageAt;
    if (record.kind != S07AccountKind.cash &&
        messageAt != null &&
        (latestBankMessageAt == null ||
            messageAt.isAfter(latestBankMessageAt))) {
      latestBankMessageAt = messageAt;
    }

    if (record.isArchived) {
      hasArchivedAccounts = true;
      continue;
    }
    final balance = selectDisplayBalance(
      reported: record.reportedBalanceRials,
      computed: record.computedBalanceRials,
    );
    if (balance == null) {
      balancesKnown = false;
    } else {
      accounts.add(DisplayAccountBalance(balanceRials: balance));
    }
  }
  if (!balancesKnown) {
    return AccountsSnapshot.unavailable(
      latestBankMessageAt: latestBankMessageAt,
    );
  }

  return AccountsSnapshot.available(
    accounts: accounts,
    latestBankMessageAt: latestBankMessageAt,
    hasArchivedAccounts: hasArchivedAccounts,
  );
});

bool get _supportsLocalDatabase => !kIsWeb && Platform.isAndroid;

final dashboardCryptoProvider = Provider<CryptoSnapshot>((ref) {
  if (!_supportsLocalDatabase) return const CryptoSnapshot.unavailable();
  return ref
      .watch(cryptoPortfolioProvider)
      .when(
        loading: () => const CryptoSnapshot.loading(),
        error: (_, _) => const CryptoSnapshot.unavailable(),
        data: (portfolio) {
          final assets = portfolio.values.expand((holdings) => holdings);
          if (portfolio.keys.any((wallet) => wallet.lastSyncedAt == null) ||
              assets.any(
                (asset) =>
                    asset.valueIrrMinor == null || asset.valueOverflow == 1,
              )) {
            return const CryptoSnapshot.unavailable();
          }
          final total = assets.fold(
            BigInt.zero,
            (sum, asset) => sum + BigInt.from(asset.valueIrrMinor!),
          );
          try {
            return CryptoSnapshot.available(
              valuationRials: _checkedRials(total),
              freshness: assets.any((asset) => asset.isStale == 1)
                  ? DataFreshness.stale
                  : DataFreshness.fresh,
            );
          } on RangeError {
            return const CryptoSnapshot.unavailable();
          }
        },
      );
});

/// Controls whether the local SQLite database backs [dashboardReviewProvider].
/// Kept overridable so non-Android tests default to unavailable unless enabled.
final dashboardReviewSupportsDatabaseProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

final dashboardReviewProvider = Provider<DashboardReviewSnapshot>((ref) {
  if (!ref.watch(dashboardReviewSupportsDatabaseProvider)) {
    return const DashboardReviewSnapshot.unavailable();
  }
  return ref
      .watch(reviewItemsProvider)
      .when(
        loading: () => const DashboardReviewSnapshot.loading(),
        error: (_, _) => const DashboardReviewSnapshot.unavailable(),
        data: (rows) {
          try {
            return DashboardReviewSnapshot.available(
              count: rows.length,
              sumRials: _checkedRials(
                rows.fold(
                  BigInt.zero,
                  (sum, item) => sum + BigInt.from(item.amountMinor),
                ),
              ),
            );
          } on RangeError {
            return const DashboardReviewSnapshot.unavailable();
          }
        },
      );
});

final dashboardSpendProvider =
    Provider.family<DashboardSpendSnapshot, JalaliMonth>((ref, month) {
      if (!ref.watch(monthSpendSupportsDatabaseProvider)) {
        return const DashboardSpendSnapshot.unavailable();
      }
      return ref
          .watch(monthSpendStreamProvider(month))
          .when(
            loading: () => const DashboardSpendSnapshot.loading(),
            error: (_, _) => const DashboardSpendSnapshot.unavailable(),
            data: spendSnapshotFromBuckets,
          );
    });

/// Local eligible daily spending series; null means there is no verified chart.
final dashboardSpendTrendProvider = Provider.family<List<int>?, JalaliMonth>((
  ref,
  month,
) {
  if (!ref.watch(monthSpendSupportsDatabaseProvider)) return null;
  return ref.watch(monthSpendDailyStreamProvider(month)).valueOrNull;
});

/// Platform seam for exercising the Android durable recent feed in Dart tests.
final dashboardRecentSupportsDatabaseProvider = Provider<bool>(
  (ref) => _supportsLocalDatabase,
);

/// Typed recent-ledger seam. Its query owns ordering for tied timestamps.
final dashboardRecentProvider = Provider<DashboardRecentSnapshot>((ref) {
  if (!ref.watch(dashboardRecentSupportsDatabaseProvider)) {
    return const DashboardRecentSnapshot.unavailable();
  }
  return ref
      .watch(storedTransactionsProvider)
      .when(
        loading: () => const DashboardRecentSnapshot.loading(),
        error: (_, _) => const DashboardRecentSnapshot.unavailable(),
        data: (storedTransactions) {
          final transactions = storedTransactions.toList()
            ..sort((left, right) {
              final time = right.occurredAt.compareTo(left.occurredAt);
              return time == 0 ? right.id.compareTo(left.id) : time;
            });
          return DashboardRecentSnapshot.available(
            totalLedgerCount: transactions.length,
            rows: [
              for (final tx in transactions.take(5))
                RecentActivityRow(
                  transactionId: tx.id,
                  title: tx.merchant,
                  categoryId: tx.categoryId,
                  amountRial: tx.direction == TransactionDirection.debit
                      ? -tx.amountMinor
                      : tx.amountMinor,
                  occurredAtUtc: tx.occurredAt.toUtc(),
                  direction: tx.isInternalTransfer
                      ? RecentActivityDirection.neutral
                      : null,
                ),
            ],
          );
        },
      );
});

final dashboardProvider = Provider<DashboardState>((ref) {
  final accounts = ref.watch(dashboardAccountsProvider);
  final crypto = ref.watch(dashboardCryptoProvider);
  final review = ref.watch(dashboardReviewProvider);
  final month = ref.watch(dashboardCurrentMonthProvider);
  final spend = ref.watch(dashboardSpendProvider(month));
  final recent = ref.watch(dashboardRecentProvider);

  final netWorth = _buildNetWorth(accounts, crypto);
  return DashboardState(
    netWorth: netWorth,
    spend: spend,
    review: review,
    recent: recent,
    isKnownEmpty: _isDashboardKnownEmpty(
      accounts: accounts,
      crypto: crypto,
      review: review,
      spend: spend,
      recent: recent,
    ),
  );
});

bool _isDashboardKnownEmpty({
  required AccountsSnapshot accounts,
  required CryptoSnapshot crypto,
  required DashboardReviewSnapshot review,
  required DashboardSpendSnapshot spend,
  required DashboardRecentSnapshot recent,
}) =>
    accounts.isKnownEmpty &&
    crypto.isKnownEmpty &&
    review.status == DashboardSectionStatus.ready &&
    review.count == 0 &&
    (review.sumRials ?? 0) == 0 &&
    spend.status == DashboardSectionStatus.ready &&
    spend.totalSpendRial == 0 &&
    spend.categories.isEmpty &&
    recent.status == DashboardSectionStatus.ready &&
    recent.rows.isEmpty &&
    recent.totalLedgerCount == 0;

/// Aggregates already split, root-category contributions from the ledger.
/// Deleted, manually excluded, and transfer rows never contribute to spend.
DashboardSpendSnapshot aggregateMonthlySpend(
  Iterable<DashboardSpendContribution> contributions,
) {
  final totals = <String, BigInt>{};
  for (final contribution in contributions) {
    if (contribution.isDeleted ||
        contribution.isExcluded ||
        contribution.isTransfer ||
        contribution.isCredit ||
        contribution.amountRial <= 0) {
      continue;
    }
    totals.update(
      contribution.rootCategoryId,
      (current) => current + BigInt.from(contribution.amountRial),
      ifAbsent: () => BigInt.from(contribution.amountRial),
    );
  }
  return _snapshotFromBigIntTotals(totals);
}

/// Converts SQL-grouped [SpendBucket] rows into a [DashboardSpendSnapshot]
/// using checked signed int64 arithmetic for the cross-category total.
DashboardSpendSnapshot spendSnapshotFromBuckets(Iterable<SpendBucket> buckets) {
  final totals = <String, BigInt>{};
  for (final bucket in buckets) {
    if (bucket.amountRial <= 0) continue;
    totals.update(
      bucket.categoryId,
      (current) => current + BigInt.from(bucket.amountRial),
      ifAbsent: () => BigInt.from(bucket.amountRial),
    );
  }
  return _snapshotFromBigIntTotals(totals);
}

DashboardSpendSnapshot _snapshotFromBigIntTotals(Map<String, BigInt> totals) {
  try {
    final categories = totals.entries.toList()
      ..sort((left, right) => left.key.compareTo(right.key));
    var total = BigInt.zero;
    final buckets = <SpendBucket>[];
    for (final entry in categories) {
      total += entry.value;
      buckets.add(
        SpendBucket(
          categoryId: entry.key,
          amountRial: _checkedRials(entry.value),
        ),
      );
    }
    return DashboardSpendSnapshot.available(
      totalSpendRial: _checkedRials(total),
      categories: buckets,
    );
  } on RangeError {
    return const DashboardSpendSnapshot.unavailable();
  }
}

/// Returns up to three ranked categories and a remainder bucket when needed.
List<SpendBucket> topSpendBuckets(List<SpendBucket> totals) {
  final ranked = List<SpendBucket>.of(totals)
    ..sort((left, right) {
      final byAmount = right.amountRial.compareTo(left.amountRial);
      return byAmount != 0
          ? byAmount
          : left.categoryId.compareTo(right.categoryId);
    });
  if (ranked.length <= 3) return List.unmodifiable(ranked);

  var remainder = BigInt.zero;
  for (final bucket in ranked.skip(3)) {
    remainder += BigInt.from(bucket.amountRial);
  }
  final result = ranked.take(3).toList();
  if (remainder > BigInt.zero) {
    result.add(
      SpendBucket(
        categoryId: dashboardRemainderCategoryId,
        amountRial: _checkedRials(remainder),
      ),
    );
  }
  return List.unmodifiable(result);
}

/// Uses largest-remainder apportionment so displayed percentages total 100.
List<int> allocateSpendPercentages(List<SpendBucket> buckets) {
  if (buckets.isEmpty) return const [];
  final total = buckets.fold<BigInt>(
    BigInt.zero,
    (sum, bucket) => sum + BigInt.from(bucket.amountRial),
  );
  if (total == BigInt.zero) return List<int>.filled(buckets.length, 0);

  final bases = <int>[];
  final remainders = <BigInt>[];
  var apportioned = 0;
  for (final bucket in buckets) {
    final scaled = BigInt.from(bucket.amountRial) * BigInt.from(100);
    final base = scaled ~/ total;
    bases.add(base.toInt());
    remainders.add(scaled % total);
    apportioned += base.toInt();
  }

  final byRemainder = List<int>.generate(buckets.length, (index) => index)
    ..sort((left, right) {
      final byRemainder = remainders[right].compareTo(remainders[left]);
      if (byRemainder != 0) return byRemainder;
      return buckets[left].categoryId.compareTo(buckets[right].categoryId);
    });
  for (var index = 0; index < 100 - apportioned; index++) {
    bases[byRemainder[index]]++;
  }
  return List.unmodifiable(bases);
}

NetWorthState _buildNetWorth(AccountsSnapshot accounts, CryptoSnapshot crypto) {
  final accountsAvailable = accounts.status == DashboardSectionStatus.ready;
  final cryptoAvailable = crypto.status == DashboardSectionStatus.ready;

  if (!accountsAvailable && !cryptoAvailable) {
    final isLoading =
        accounts.status == DashboardSectionStatus.loading ||
        crypto.status == DashboardSectionStatus.loading;
    return NetWorthState(
      status: isLoading
          ? DashboardSectionStatus.loading
          : DashboardSectionStatus.unavailable,
      latestBankMessageAt: accounts.latestBankMessageAt,
    );
  }

  try {
    int? bankSubtotal;
    if (accountsAvailable) {
      var bankSubtotalExact = BigInt.zero;
      for (final account in accounts.accounts) {
        if (!account.isArchived) {
          bankSubtotalExact += BigInt.from(account.balanceRials);
        }
      }
      bankSubtotal = _checkedRials(bankSubtotalExact);
    }

    final cryptoSubtotal = cryptoAvailable ? crypto.valuationRials : null;
    var displayedTotal = bankSubtotal ?? cryptoSubtotal!;
    if (bankSubtotal != null && cryptoSubtotal != null) {
      displayedTotal = addKnownRials(bankSubtotal, cryptoSubtotal);
    }

    final isComplete = accountsAvailable && cryptoAvailable;
    return NetWorthState(
      status: DashboardSectionStatus.ready,
      bankSubtotalRials: bankSubtotal,
      cryptoSubtotalRials: cryptoSubtotal,
      displayedTotalRials: displayedTotal,
      completeness: isComplete
          ? NetWorthCompleteness.complete
          : NetWorthCompleteness.partial,
      freshness:
          accountsAvailable && accounts.freshness == DataFreshness.stale ||
              cryptoAvailable && crypto.freshness == DataFreshness.stale
          ? DataFreshness.stale
          : DataFreshness.fresh,
      latestBankMessageAt: accounts.latestBankMessageAt,
    );
  } on RangeError {
    return NetWorthState(
      status: DashboardSectionStatus.unavailable,
      latestBankMessageAt: accounts.latestBankMessageAt,
    );
  }
}
