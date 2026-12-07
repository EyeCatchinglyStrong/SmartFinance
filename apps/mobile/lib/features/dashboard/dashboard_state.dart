/// Availability of one independently rendered dashboard section.
enum DashboardSectionStatus { loading, ready, unavailable }

/// Whether the displayed data includes every expected source.
enum NetWorthCompleteness { complete, partial }

/// Freshness of a locally available value.
enum DataFreshness { fresh, stale }

/// A display-safe account balance. It deliberately carries no account
/// identifiers or transport details.
class DisplayAccountBalance {
  const DisplayAccountBalance({
    required this.balanceRials,
    this.isArchived = false,
  });

  final int balanceRials;
  final bool isArchived;
}

/// Local account data exposed to the dashboard read model.
class AccountsSnapshot {
  const AccountsSnapshot._({
    required this.status,
    this.accounts = const [],
    this.latestBankMessageAt,
    this.freshness = DataFreshness.fresh,
    this.hasArchivedAccounts = false,
  });

  const AccountsSnapshot.unavailable({DateTime? latestBankMessageAt})
    : this._(
        status: DashboardSectionStatus.unavailable,
        latestBankMessageAt: latestBankMessageAt,
      );

  const AccountsSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  AccountsSnapshot.available({
    required List<DisplayAccountBalance> accounts,
    DateTime? latestBankMessageAt,
    DataFreshness freshness = DataFreshness.fresh,
    bool hasArchivedAccounts = false,
  }) : this._(
         status: DashboardSectionStatus.ready,
         accounts: List.unmodifiable(accounts),
         latestBankMessageAt: latestBankMessageAt,
         freshness: freshness,
         hasArchivedAccounts: hasArchivedAccounts,
       );

  final DashboardSectionStatus status;
  final List<DisplayAccountBalance> accounts;
  final DateTime? latestBankMessageAt;
  final DataFreshness freshness;
  final bool hasArchivedAccounts;

  bool get isKnownEmpty =>
      status == DashboardSectionStatus.ready &&
      accounts.isEmpty &&
      !hasArchivedAccounts;
}

/// Portfolio valuation exposed to the dashboard without wallet data.
class CryptoSnapshot {
  const CryptoSnapshot._({
    required this.status,
    this.valuationRials,
    this.assetCount,
    this.freshness = DataFreshness.fresh,
  });

  const CryptoSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const CryptoSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  const CryptoSnapshot.empty({
    DataFreshness freshness = DataFreshness.fresh,
  }) : this._(
         status: DashboardSectionStatus.ready,
         valuationRials: 0,
         assetCount: 0,
         freshness: freshness,
       );

  const CryptoSnapshot.available({
    required int valuationRials,
    DataFreshness freshness = DataFreshness.fresh,
    int? assetCount,
  }) : this._(
         status: DashboardSectionStatus.ready,
         valuationRials: valuationRials,
         assetCount: assetCount,
         freshness: freshness,
       );

  final DashboardSectionStatus status;
  final int? valuationRials;
  final int? assetCount;
  final DataFreshness freshness;

  bool get isKnownEmpty =>
      status == DashboardSectionStatus.ready &&
      assetCount == 0 &&
      (valuationRials ?? 0) == 0;
}

class NetWorthState {
  const NetWorthState({
    required this.status,
    this.bankSubtotalRials,
    this.cryptoSubtotalRials,
    this.displayedTotalRials,
    this.completeness,
    this.freshness,
    this.latestBankMessageAt,
  });

  final DashboardSectionStatus status;
  final int? bankSubtotalRials;
  final int? cryptoSubtotalRials;
  final int? displayedTotalRials;
  final NetWorthCompleteness? completeness;
  final DataFreshness? freshness;
  final DateTime? latestBankMessageAt;
}

/// Status-only sections are intentionally independent. Later dashboard
/// slices can add their page-facing values without coupling their failures.
class DashboardSectionState {
  const DashboardSectionState(this.status);

  final DashboardSectionStatus status;
}

/// Review values passed to the dashboard without review-item details.
class DashboardReviewSnapshot {
  const DashboardReviewSnapshot._({
    required this.status,
    this.count,
    this.sumRials,
  });

  const DashboardReviewSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const DashboardReviewSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  const DashboardReviewSnapshot.available({
    required int count,
    required int sumRials,
  }) : this._(
         status: DashboardSectionStatus.ready,
         count: count,
         sumRials: sumRials,
       );

  final DashboardSectionStatus status;
  final int? count;
  final int? sumRials;
}

/// A Jalali calendar month used to key month-scoped dashboard reads.
class JalaliMonth {
  const JalaliMonth(this.year, this.month);

  final int year;
  final int month;

  JalaliMonth get next =>
      month == 12 ? JalaliMonth(year + 1, 1) : JalaliMonth(year, month + 1);

  @override
  bool operator ==(Object other) =>
      other is JalaliMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}

/// A resolved category total from the monthly ledger read.
class SpendBucket {
  const SpendBucket({required this.categoryId, required this.amountRial});

  final String categoryId;
  final int amountRial;

  @override
  bool operator ==(Object other) =>
      other is SpendBucket &&
      other.categoryId == categoryId &&
      other.amountRial == amountRial;

  @override
  int get hashCode => Object.hash(categoryId, amountRial);
}

/// Reserved UI category ID for the synthetic sum of categories outside top 3.
/// It cannot collide with the taxonomy's real `other` category ID.
const dashboardRemainderCategoryId = '__dashboard_remainder__';

/// Synthetic adapter input for monthly ledger rows. Amounts are positive debit
/// magnitudes; the 008 owner should provide contributions after split expansion
/// and root-category resolution. Credits do not contribute to spend.
class DashboardSpendContribution {
  const DashboardSpendContribution({
    required this.rootCategoryId,
    required this.amountRial,
    this.isDeleted = false,
    this.isExcluded = false,
    this.isTransfer = false,
    this.isCredit = false,
  });

  final String rootCategoryId;
  final int amountRial;
  final bool isDeleted;
  final bool isExcluded;
  final bool isTransfer;
  final bool isCredit;
}

class DashboardSpendSnapshot {
  const DashboardSpendSnapshot._({
    required this.status,
    this.totalSpendRial,
    this.categories = const [],
  });

  const DashboardSpendSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const DashboardSpendSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  DashboardSpendSnapshot.available({
    required int totalSpendRial,
    required List<SpendBucket> categories,
  }) : this._(
         status: DashboardSectionStatus.ready,
         totalSpendRial: totalSpendRial,
         categories: List.unmodifiable(categories),
       );

  final DashboardSectionStatus status;
  final int? totalSpendRial;
  final List<SpendBucket> categories;
}

enum RecentActivityDirection { debit, credit, neutral }

/// A page-safe recent ledger row with a signed Rial amount. The sign supplies
/// debit/credit direction unless [direction] explicitly marks a neutral row,
/// such as an internal transfer. The query owns stable ordering for ties.
class RecentActivityRow {
  const RecentActivityRow({
    required this.transactionId,
    required this.title,
    required this.categoryId,
    required this.amountRial,
    required this.occurredAtUtc,
    this.direction,
  });

  final String transactionId;
  final String title;
  final String categoryId;
  final int amountRial;
  final DateTime occurredAtUtc;
  final RecentActivityDirection? direction;

  RecentActivityDirection get displayDirection =>
      direction ??
      (amountRial < 0
          ? RecentActivityDirection.debit
          : amountRial > 0
          ? RecentActivityDirection.credit
          : RecentActivityDirection.neutral);
}

class DashboardRecentSnapshot {
  const DashboardRecentSnapshot._({
    required this.status,
    this.rows = const [],
    this.totalLedgerCount,
  });

  const DashboardRecentSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const DashboardRecentSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  DashboardRecentSnapshot.available({
    required List<RecentActivityRow> rows,
    required int totalLedgerCount,
  }) : this._(
         status: DashboardSectionStatus.ready,
         rows: List.unmodifiable(rows.take(5)),
         totalLedgerCount: totalLedgerCount,
       );

  final DashboardSectionStatus status;
  final List<RecentActivityRow> rows;
  final int? totalLedgerCount;
}

class DashboardState {
  const DashboardState({
    required this.netWorth,
    required this.spend,
    required this.review,
    required this.recent,
    this.isKnownEmpty = false,
  });

  final NetWorthState netWorth;
  final DashboardSpendSnapshot spend;
  final DashboardReviewSnapshot review;
  final DashboardRecentSnapshot recent;
  final bool isKnownEmpty;
}
