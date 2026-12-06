import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';

void main() {
  group('addKnownRials', () {
    test('adds account and crypto subtotals exactly', () {
      expect(addKnownRials(1280000000, 205200000), 1485200000);
    });

    test('supports negative totals', () {
      expect(addKnownRials(-400, 125), -275);
    });

    test('validates the final bank subtotal after cancelling balances', () {
      final container = ProviderContainer(
        overrides: [
          dashboardAccountsProvider.overrideWithValue(
            AccountsSnapshot.available(
              accounts: const [
                DisplayAccountBalance(balanceRials: 9223372036854775807),
                DisplayAccountBalance(balanceRials: 1),
                DisplayAccountBalance(balanceRials: -1),
              ],
            ),
          ),
          dashboardCryptoProvider.overrideWithValue(
            const CryptoSnapshot.unavailable(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final netWorth = container.read(dashboardProvider).netWorth;
      expect(netWorth.status, DashboardSectionStatus.ready);
      expect(netWorth.bankSubtotalRials, 9223372036854775807);
      expect(netWorth.displayedTotalRials, 9223372036854775807);
    });

    test('rejects signed int64 overflow', () {
      expect(() => addKnownRials(9223372036854775807, 1), throwsRangeError);
      expect(() => addKnownRials(-9223372036854775808, -1), throwsRangeError);
    });
  });

  test('adds non-archived account balances and available crypto value', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [
              DisplayAccountBalance(balanceRials: 1280000000),
              DisplayAccountBalance(balanceRials: 120000000, isArchived: true),
            ],
            latestBankMessageAt: DateTime.utc(2026, 12, 5, 12),
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 205200000),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.status, DashboardSectionStatus.ready);
    expect(netWorth.bankSubtotalRials, 1280000000);
    expect(netWorth.cryptoSubtotalRials, 205200000);
    expect(netWorth.displayedTotalRials, 1485200000);
    expect(netWorth.completeness, NetWorthCompleteness.complete);
    expect(netWorth.freshness, DataFreshness.fresh);
    expect(netWorth.latestBankMessageAt, DateTime.utc(2026, 12, 5, 12));
  });

  test('a stale cached crypto valuation contributes to a complete total', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 900)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(
            valuationRials: 100,
            freshness: DataFreshness.stale,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.displayedTotalRials, 1000);
    expect(netWorth.completeness, NetWorthCompleteness.complete);
    expect(netWorth.freshness, DataFreshness.stale);
  });

  test('missing crypto shows the known bank total as visibly partial', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 900)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.unavailable(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.status, DashboardSectionStatus.ready);
    expect(netWorth.bankSubtotalRials, 900);
    expect(netWorth.cryptoSubtotalRials, isNull);
    expect(netWorth.displayedTotalRials, 900);
    expect(netWorth.completeness, NetWorthCompleteness.partial);
  });

  test('unavailable account data does not hide available crypto value', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          const AccountsSnapshot.unavailable(),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 250),
        ),
      ],
    );
    addTearDown(container.dispose);

    final netWorth = container.read(dashboardProvider).netWorth;
    expect(netWorth.displayedTotalRials, 250);
    expect(netWorth.bankSubtotalRials, isNull);
    expect(netWorth.completeness, NetWorthCompleteness.partial);
  });

  test('negative known balances are summed without changing sign', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: -400)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 125),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(dashboardProvider).netWorth.displayedTotalRials,
      -275,
    );
  });

  test('overflow makes only net worth unavailable', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [
              DisplayAccountBalance(balanceRials: 9223372036854775807),
            ],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 1),
        ),
      ],
    );
    addTearDown(container.dispose);

    final state = container.read(dashboardProvider);
    expect(state.netWorth.status, DashboardSectionStatus.unavailable);
    expect(state.spend.status, DashboardSectionStatus.unavailable);
    expect(state.review.status, DashboardSectionStatus.unavailable);
    expect(state.recent.status, DashboardSectionStatus.unavailable);
  });

  test('missing local bank-message time stays absent', () {
    final container = ProviderContainer(
      overrides: [
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 10)],
          ),
        ),
        dashboardCryptoProvider.overrideWithValue(
          const CryptoSnapshot.available(valuationRials: 20),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(dashboardProvider).netWorth.latestBankMessageAt,
      isNull,
    );
  });

  test('review snapshot is typed, independently injected, and unavailable by default', () {
    final defaultContainer = ProviderContainer();
    addTearDown(defaultContainer.dispose);
    expect(
      defaultContainer.read(dashboardProvider).review.status,
      DashboardSectionStatus.unavailable,
    );

    final container = ProviderContainer(
      overrides: [
        dashboardReviewProvider.overrideWithValue(
          const DashboardReviewSnapshot.available(count: 3, sumRials: 450),
        ),
      ],
    );
    addTearDown(container.dispose);

    final review = container.read(dashboardProvider).review;
    expect(review.status, DashboardSectionStatus.ready);
    expect(review.count, 3);
    expect(review.sumRials, 450);
  });
}
