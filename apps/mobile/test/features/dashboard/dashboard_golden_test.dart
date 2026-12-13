import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/onboarding/onboarding_controller.dart';

import '../../helpers/golden.dart';

void main() {
  receiptGoldenTest(
    description: 'S02 populated Dashboard',
    fileName: 'dashboard_populated',
    builder: () => const _DashboardGolden(reviewCount: 3),
    size: const Size(420, 1320),
  );
  receiptGoldenTest(
    description: 'S02 Dashboard with no items to review',
    fileName: 'dashboard_zero_review',
    builder: () => const _DashboardGolden(reviewCount: 0),
    size: const Size(420, 1320),
  );
  receiptGoldenTest(
    description: 'S02 Dashboard with stale crypto valuation',
    fileName: 'dashboard_stale_crypto',
    builder: () => const _DashboardGolden(
      reviewCount: 3,
      cryptoFreshness: DataFreshness.stale,
    ),
    size: const Size(420, 1320),
  );
  receiptGoldenTest(
    description: 'S02 empty Dashboard with SMS permission denied',
    fileName: 'dashboard_empty_permission_denied',
    builder: () => const _EmptyDashboardGolden(smsGranted: false),
  );
  receiptGoldenTest(
    description: 'S02 empty Dashboard with SMS permission granted',
    fileName: 'dashboard_empty_permission_granted',
    builder: () => const _EmptyDashboardGolden(smsGranted: true),
  );
  receiptGoldenTest(
    description: 'S02 Calm v2 hidden balances Dashboard',
    fileName: 'dashboard_calm_v2_hidden_balances',
    builder: () => const _DashboardGolden(
      reviewCount: 3,
      hideBalances: true,
      designVersion: AppDesignVersion.calmV2,
    ),
    size: const Size(420, 1350),
  );
  receiptGoldenTest(
    description: 'S02 Calm v2 review banner populated Dashboard',
    fileName: 'dashboard_calm_v2_review_populated',
    builder: () => const _DashboardGolden(
      reviewCount: 3,
      designVersion: AppDesignVersion.calmV2,
    ),
    size: const Size(420, 1350),
  );
  receiptGoldenTest(
    description: 'S02 Calm v2 review banner zero state Dashboard',
    fileName: 'dashboard_calm_v2_review_zero',
    builder: () => const _DashboardGolden(
      reviewCount: 0,
      designVersion: AppDesignVersion.calmV2,
    ),
    size: const Size(420, 1350),
  );
}

class _DashboardGolden extends StatefulWidget {
  const _DashboardGolden({
    required this.reviewCount,
    this.cryptoFreshness = DataFreshness.fresh,
    this.hideBalances = false,
    this.designVersion = AppDesignVersion.receiptV1,
  });

  final int reviewCount;
  final DataFreshness cryptoFreshness;
  final bool hideBalances;
  final AppDesignVersion designVersion;

  @override
  State<_DashboardGolden> createState() => _DashboardGoldenState();
}

class _DashboardGoldenState extends State<_DashboardGolden> {
  late final _router = buildAppRouter(initialLocation: '/dashboard');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(CurrencyMode.rial),
      ),
      hideBalancesSettingsProvider.overrideWithValue(
        MemoryHideBalancesSettings(widget.hideBalances),
      ),
      dashboardAccountsProvider.overrideWithValue(
        AccountsSnapshot.available(
          accounts: const [DisplayAccountBalance(balanceRials: 18_000_000)],
          latestBankMessageAt: DateTime.utc(2026, 12, 6, 9, 15),
        ),
      ),
      dashboardCryptoProvider.overrideWithValue(
        CryptoSnapshot.available(
          valuationRials: 2_500_000,
          freshness: widget.cryptoFreshness,
        ),
      ),
      dashboardReviewProvider.overrideWithValue(
        DashboardReviewSnapshot.available(
          count: widget.reviewCount,
          sumRials: widget.reviewCount == 0 ? 0 : 630_000,
        ),
      ),
      dashboardCurrentMonthProvider.overrideWithValue(
        const JalaliMonth(1405, 9),
      ),
      if (widget.designVersion == AppDesignVersion.calmV2)
        dashboardClockProvider.overrideWithValue(
          _FixedDashboardClock(DateTime.utc(2026, 12, 6, 15)),
        ),
      dashboardSpendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
        DashboardSpendSnapshot.available(
          totalSpendRial: 7_140_000,
          categories: const [
            SpendBucket(categoryId: 'food', amountRial: 2_800_000),
            SpendBucket(categoryId: 'transport', amountRial: 2_140_000),
            SpendBucket(categoryId: 'shopping', amountRial: 1_400_000),
            SpendBucket(categoryId: 'health', amountRial: 800_000),
          ],
        ),
      ),
      dashboardSpendTrendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
        const [0, 1_900_000, 1_100_000, 2_400_000, 1_600_000, 1_250_000],
      ),
      dashboardRecentProvider.overrideWithValue(
        DashboardRecentSnapshot.available(
          totalLedgerCount: widget.designVersion == AppDesignVersion.calmV2
              ? 4
              : 42,
          rows: [
            if (widget.designVersion == AppDesignVersion.calmV2) ...[
              RecentActivityRow(
                transactionId: 'golden-food',
                title: 'اسنپ‌فود',
                categoryId: 'food',
                amountRial: -284_000,
                occurredAtUtc: DateTime.utc(2026, 12, 6, 11, 15),
              ),
              RecentActivityRow(
                transactionId: 'golden-transfer',
                title: 'انتقال به کارت ملت',
                categoryId: 'transfer',
                amountRial: -500_000,
                occurredAtUtc: DateTime.utc(2026, 12, 6, 10, 20),
                direction: RecentActivityDirection.neutral,
              ),
              RecentActivityRow(
                transactionId: 'golden-salary',
                title: 'واریز حقوق ماهانه',
                categoryId: 'salary',
                amountRial: 8_500_000,
                occurredAtUtc: DateTime.utc(2026, 12, 5, 16, 30),
              ),
              RecentActivityRow(
                transactionId: 'golden-streaming',
                title: 'اشتراک فیلیمو',
                categoryId: 'entertainment',
                amountRial: -180_000,
                occurredAtUtc: DateTime.utc(2026, 12, 5, 9, 10),
              ),
            ] else ...[
              RecentActivityRow(
                transactionId: 'golden-food',
                title: 'اسنپ‌فود',
                categoryId: 'food',
                amountRial: -284_000,
                occurredAtUtc: DateTime.utc(2026, 12, 6, 8, 15),
              ),
              RecentActivityRow(
                transactionId: 'golden-salary',
                title: 'واریز حقوق ماهانه',
                categoryId: 'salary',
                amountRial: 8_500_000,
                occurredAtUtc: DateTime.utc(2026, 12, 6, 6, 30),
              ),
              RecentActivityRow(
                transactionId: 'golden-transfer',
                title: 'انتقال به کارت ملت',
                categoryId: 'transfer',
                amountRial: -500_000,
                occurredAtUtc: DateTime.utc(2026, 12, 5, 17, 20),
                direction: RecentActivityDirection.neutral,
              ),
              RecentActivityRow(
                transactionId: 'golden-crypto',
                title: 'خرید تتر (USDT)',
                categoryId: 'crypto',
                amountRial: -1_250_000,
                occurredAtUtc: DateTime.utc(2026, 12, 4, 12, 45),
              ),
              RecentActivityRow(
                transactionId: 'golden-streaming',
                title: 'اشتراک فیلیمو',
                categoryId: 'entertainment',
                amountRial: -180_000,
                occurredAtUtc: DateTime.utc(2026, 12, 3, 9, 10),
              ),
            ],
          ],
        ),
      ),
    ],
    child: SmartFinanceApp(
      router: _router,
      designVersion: widget.designVersion,
    ),
  );
}

class _FixedDashboardClock implements DashboardClock {
  const _FixedDashboardClock(this.fixedNow);

  final DateTime fixedNow;

  @override
  DateTime nowUtc() => fixedNow;

  @override
  void Function() schedule(Duration delay, void Function() callback) => () {};
}

class _EmptyDashboardGolden extends StatefulWidget {
  const _EmptyDashboardGolden({required this.smsGranted});

  final bool smsGranted;

  @override
  State<_EmptyDashboardGolden> createState() => _EmptyDashboardGoldenState();
}

class _EmptyDashboardGoldenState extends State<_EmptyDashboardGolden> {
  late final _router = buildAppRouter(initialLocation: '/dashboard');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      currencySettingsProvider.overrideWithValue(
        MemoryCurrencySettings(CurrencyMode.rial),
      ),
      hideBalancesSettingsProvider.overrideWithValue(
        MemoryHideBalancesSettings(false),
      ),
      permissionGatewayProvider.overrideWithValue(
        _GoldenPermissionGateway(smsGranted: widget.smsGranted),
      ),
      dashboardAccountsProvider.overrideWithValue(
        AccountsSnapshot.available(accounts: const []),
      ),
      dashboardCryptoProvider.overrideWithValue(const CryptoSnapshot.empty()),
      dashboardReviewProvider.overrideWithValue(
        const DashboardReviewSnapshot.available(count: 0, sumRials: 0),
      ),
      dashboardCurrentMonthProvider.overrideWithValue(
        const JalaliMonth(1405, 9),
      ),
      dashboardSpendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
        DashboardSpendSnapshot.available(
          totalSpendRial: 0,
          categories: const [],
        ),
      ),
      dashboardRecentProvider.overrideWithValue(
        DashboardRecentSnapshot.available(rows: const [], totalLedgerCount: 0),
      ),
    ],
    child: SmartFinanceApp(router: _router),
  );
}

class _GoldenPermissionGateway implements PermissionGateway {
  const _GoldenPermissionGateway({required this.smsGranted});

  final bool smsGranted;

  @override
  Future<PermissionSnapshot> readCurrent() async =>
      PermissionSnapshot(smsGranted: smsGranted, notificationGranted: false);

  @override
  Future<PermissionSnapshot> requestAll() => readCurrent();
}
