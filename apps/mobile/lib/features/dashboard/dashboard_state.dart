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
  });

  const AccountsSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const AccountsSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  AccountsSnapshot.available({
    required List<DisplayAccountBalance> accounts,
    DateTime? latestBankMessageAt,
    DataFreshness freshness = DataFreshness.fresh,
  }) : this._(
         status: DashboardSectionStatus.ready,
         accounts: List.unmodifiable(accounts),
         latestBankMessageAt: latestBankMessageAt,
         freshness: freshness,
       );

  final DashboardSectionStatus status;
  final List<DisplayAccountBalance> accounts;
  final DateTime? latestBankMessageAt;
  final DataFreshness freshness;
}

/// Portfolio valuation exposed to the dashboard without wallet data.
class CryptoSnapshot {
  const CryptoSnapshot._({
    required this.status,
    this.valuationRials,
    this.freshness = DataFreshness.fresh,
  });

  const CryptoSnapshot.unavailable()
    : this._(status: DashboardSectionStatus.unavailable);

  const CryptoSnapshot.loading()
    : this._(status: DashboardSectionStatus.loading);

  const CryptoSnapshot.available({
    required int valuationRials,
    DataFreshness freshness = DataFreshness.fresh,
  }) : this._(
         status: DashboardSectionStatus.ready,
         valuationRials: valuationRials,
         freshness: freshness,
       );

  final DashboardSectionStatus status;
  final int? valuationRials;
  final DataFreshness freshness;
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

class DashboardState {
  const DashboardState({
    required this.netWorth,
    required this.spend,
    required this.review,
    required this.recent,
  });

  final NetWorthState netWorth;
  final DashboardSectionState spend;
  final DashboardReviewSnapshot review;
  final DashboardSectionState recent;
}
