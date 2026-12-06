import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dashboard_state.dart';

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

/// Typed seams for the account and portfolio feature owners to connect.
/// Until wired, each source reports unavailable rather than inventing values.
final dashboardAccountsProvider = Provider<AccountsSnapshot>(
  (ref) => const AccountsSnapshot.unavailable(),
);

final dashboardCryptoProvider = Provider<CryptoSnapshot>(
  (ref) => const CryptoSnapshot.unavailable(),
);

/// Typed seam for the review feature owner to connect.
final dashboardReviewProvider = Provider<DashboardReviewSnapshot>(
  (ref) => const DashboardReviewSnapshot.unavailable(),
);

final dashboardProvider = Provider<DashboardState>((ref) {
  final accounts = ref.watch(dashboardAccountsProvider);
  final crypto = ref.watch(dashboardCryptoProvider);
  final review = ref.watch(dashboardReviewProvider);

  final netWorth = _buildNetWorth(accounts, crypto);
  return DashboardState(
    netWorth: netWorth,
    spend: const DashboardSectionState(DashboardSectionStatus.unavailable),
    review: review,
    recent: const DashboardSectionState(DashboardSectionStatus.unavailable),
  );
});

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
      latestBankMessageAt: accountsAvailable
          ? accounts.latestBankMessageAt
          : null,
    );
  } on RangeError {
    return const NetWorthState(status: DashboardSectionStatus.unavailable);
  }
}
