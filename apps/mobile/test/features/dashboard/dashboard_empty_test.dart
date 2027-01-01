import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/onboarding/onboarding_controller.dart';
import 'package:smartfinance/features/onboarding/sms_rationale_sheet.dart';
import 'package:smartfinance/features/transaction/presentation/manual_entry_screen.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('M03 V2 can be dismissed or grant access from the dashboard', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    final gateway = _FakePermissionGateway(
      smsGranted: false,
      grantOnRequest: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: _readyEmptyOverrides(gateway: gateway),
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final prompt = find.text('بررسی و اعطای دسترسی به پیامک‌ها');
    await tester.tap(prompt);
    await tester.pumpAndSettle();
    expect(find.text('چرا حسابچی به پیامک نیاز دارد؟'), findsOneWidget);
    expect(find.text('فیلتر اختصاصی پیامک‌های بانکی'), findsOneWidget);
    await tester.tap(find.byTooltip('بستن'));
    await tester.pumpAndSettle();
    expect(prompt, findsOneWidget);
    await tester.tap(prompt);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('m03_grant_button')));
    await tester.pumpAndSettle();
    expect(prompt, findsNothing);
    expect(router.state.uri.path, '/dashboard');
  });

  testWidgets(
    'ready empty Dashboard with denied SMS renders EmptySlip with both CTAs',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final gateway = _FakePermissionGateway(smsGranted: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(gateway: gateway),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsOneWidget);
      expect(find.text('در انتظار اولین پیامک بانکی'), findsOneWidget);
      expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsOneWidget);

      expect(find.text('مجموع دارایی‌های شما'), findsNothing);
      expect(find.text('هزینه‌های این ماه'), findsNothing);
      expect(find.text('تراکنش‌های اخیر'), findsNothing);
    },
  );

  testWidgets(
    'ready empty Dashboard with granted SMS omits permission link',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final gateway = _FakePermissionGateway(smsGranted: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(gateway: gateway),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsOneWidget);
      expect(find.text('در انتظار اولین پیامک بانکی'), findsOneWidget);
      expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsNothing);
    },
  );

  testWidgets(
    'does not flicker permission CTA on frame 1 before OS check finishes when SMS is granted',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final gateway = _FakePermissionGateway(smsGranted: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(gateway: gateway),
          child: SmartFinanceApp(router: router),
        ),
      );
      expect(find.byType(EmptySlip), findsOneWidget);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsNothing);
    },
  );

  testWidgets(
    'loading sections do not render EmptySlip and keep normal cards',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            dashboardAccountsProvider.overrideWithValue(
              const AccountsSnapshot.loading(),
            ),
            dashboardCryptoProvider.overrideWithValue(
              const CryptoSnapshot.loading(),
            ),
            dashboardReviewProvider.overrideWithValue(
              const DashboardReviewSnapshot.loading(),
            ),
            dashboardCurrentMonthProvider.overrideWithValue(
              const JalaliMonth(1405, 9),
            ),
            dashboardSpendProvider(const JalaliMonth(1405, 9))
                .overrideWithValue(const DashboardSpendSnapshot.loading()),
            dashboardRecentProvider.overrideWithValue(
              const DashboardRecentSnapshot.loading(),
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pump();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
      expect(find.text('هزینه‌های این ماه'), findsOneWidget);
      expect(find.text('تراکنش‌های اخیر'), findsOneWidget);
    },
  );

  testWidgets(
    'all unavailable sections do not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            dashboardAccountsProvider.overrideWithValue(
              const AccountsSnapshot.unavailable(),
            ),
            dashboardCryptoProvider.overrideWithValue(
              const CryptoSnapshot.unavailable(),
            ),
            dashboardReviewProvider.overrideWithValue(
              const DashboardReviewSnapshot.unavailable(),
            ),
            dashboardCurrentMonthProvider.overrideWithValue(
              const JalaliMonth(1405, 9),
            ),
            dashboardSpendProvider(const JalaliMonth(1405, 9))
                .overrideWithValue(const DashboardSpendSnapshot.unavailable()),
            dashboardRecentProvider.overrideWithValue(
              const DashboardRecentSnapshot.unavailable(),
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
      expect(find.text('هزینه‌های این ماه'), findsOneWidget);
      expect(find.text('تراکنش‌های اخیر'), findsOneWidget);
    },
  );

  testWidgets(
    'empty recent list with unavailable accounts is mixed and does not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            accounts: const AccountsSnapshot.unavailable(),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
      expect(find.text('تراکنش‌های اخیر'), findsOneWidget);
    },
  );

  testWidgets(
    'known zero balance on an existing account does not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            accounts: AccountsSnapshot.available(
              accounts: const [DisplayAccountBalance(balanceRials: 0)],
            ),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
      expect(find.text('حساب‌های بانکی'), findsOneWidget);
    },
  );

  testWidgets(
    'CryptoSnapshot.available(valuationRials: 0) without explicit empty marker does not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            crypto: const CryptoSnapshot.available(valuationRials: 0),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
    },
  );

  testWidgets(
    'zero net worth from cancelling balances does not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            accounts: AccountsSnapshot.available(
              accounts: const [
                DisplayAccountBalance(balanceRials: 500_000),
                DisplayAccountBalance(balanceRials: -500_000),
              ],
            ),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
    },
  );

  testWidgets(
    'non-zero totalLedgerCount with empty recent rows does not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            recent: DashboardRecentSnapshot.available(
              rows: const [],
              totalLedgerCount: 2,
            ),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('تراکنش‌های اخیر'), findsOneWidget);
    },
  );

  testWidgets(
    'archived-only accounts with zero transactions do not render EmptySlip',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
            permissionGatewayProvider.overrideWithValue(
              _FakePermissionGateway(smsGranted: false),
            ),
            s07AccountSnapshotProvider.overrideWith(
              (ref) => Stream.value(
                S07AccountSnapshot(
                  accounts: const [
                    S07AccountRecord(
                      id: 'arch-1',
                      kind: S07AccountKind.bankCard,
                      bankName: 'بانک ملت',
                      alias: 'کارت قدیمی',
                      lastFour: '۱۲۳۴',
                      reportedBalanceRials: 0,
                      isArchived: true,
                    ),
                  ],
                ),
              ),
            ),
            dashboardCryptoProvider.overrideWithValue(
              const CryptoSnapshot.empty(),
            ),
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
              DashboardRecentSnapshot.available(
                rows: const [],
                totalLedgerCount: 0,
              ),
            ),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsNothing);
      expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
      expect(find.text('حساب‌های بانکی'), findsOneWidget);
    },
  );

  testWidgets(
    'manual entry CTA navigates to /ledger/new and Back returns to /dashboard',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            gateway: _FakePermissionGateway(smsGranted: false),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('ثبت دستی اولین تراکنش'));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/ledger/new');
      expect(find.byType(ManualEntryScreen), findsOneWidget);

      // In-app back button on ManualEntryScreen returns to /dashboard.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/dashboard');
      expect(find.byType(EmptySlip), findsOneWidget);

      // Pushing again and using system Back also returns to /dashboard.
      await tester.tap(find.text('ثبت دستی اولین تراکنش'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/ledger/new');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/dashboard');
      expect(find.byType(EmptySlip), findsOneWidget);
    },
  );

  testWidgets(
    'narrow empty Dashboard fits 390x844 at 1.3x text scale without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() async {
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.binding.setSurfaceSize(null);
      });
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(
            gateway: _FakePermissionGateway(smsGranted: false),
          ),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptySlip), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  group('DashboardState.isKnownEmpty', () {
    test('requires all sections ready and positively empty', () {
      final emptyContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(),
      );
      addTearDown(emptyContainer.dispose);
      expect(emptyContainer.read(dashboardProvider).isKnownEmpty, isTrue);

      final explicitCountContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(
          crypto: const CryptoSnapshot.available(
            valuationRials: 0,
            assetCount: 0,
          ),
        ),
      );
      addTearDown(explicitCountContainer.dispose);
      expect(
        explicitCountContainer.read(dashboardProvider).isKnownEmpty,
        isTrue,
      );

      final cryptoWithAssetContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(
          crypto: const CryptoSnapshot.available(
            valuationRials: 0,
            assetCount: 1,
          ),
        ),
      );
      addTearDown(cryptoWithAssetContainer.dispose);
      expect(
        cryptoWithAssetContainer.read(dashboardProvider).isKnownEmpty,
        isFalse,
      );

      final pendingReviewContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(
          review: const DashboardReviewSnapshot.available(
            count: 1,
            sumRials: 1000,
          ),
        ),
      );
      addTearDown(pendingReviewContainer.dispose);
      expect(
        pendingReviewContainer.read(dashboardProvider).isKnownEmpty,
        isFalse,
      );

      final spendContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(
          spend: DashboardSpendSnapshot.available(
            totalSpendRial: 1000,
            categories: const [SpendBucket(categoryId: 'food', amountRial: 1000)],
          ),
        ),
      );
      addTearDown(spendContainer.dispose);
      expect(spendContainer.read(dashboardProvider).isKnownEmpty, isFalse);

      final loadingSpendContainer = ProviderContainer(
        overrides: _readyEmptyOverrides(
          spend: const DashboardSpendSnapshot.loading(),
        ),
      );
      addTearDown(loadingSpendContainer.dispose);
      expect(
        loadingSpendContainer.read(dashboardProvider).isKnownEmpty,
        isFalse,
      );
    });
  });

  testWidgets(
    'permission access CTA opens M03 SmsRationaleSheet and updates Dashboard live when granted',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final gateway = _FakePermissionGateway(
        smsGranted: false,
        grantOnRequest: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _readyEmptyOverrides(gateway: gateway),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsOneWidget);

      await tester.tap(find.text('بررسی و اعطای دسترسی به پیامک‌ها'));
      await tester.pumpAndSettle();

      expect(find.byType(SmsRationaleSheet), findsOneWidget);
      expect(find.text('چرا به دسترسی پیامک نیاز داریم؟'), findsOneWidget);

      await tester.tap(find.byKey(const Key('m03_grant_button')));
      await tester.pumpAndSettle();

      expect(find.byType(SmsRationaleSheet), findsNothing);
      expect(router.state.uri.path, '/dashboard');
      expect(find.byType(EmptySlip), findsOneWidget);
      expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsNothing);
    },
  );

  testWidgets(
    'M03 manual button records manual mode, closes sheet, and keeps permission CTA when SMS stays denied',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final gateway = _FakePermissionGateway(smsGranted: false);
      final container = ProviderContainer(
        overrides: _readyEmptyOverrides(gateway: gateway),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('بررسی و اعطای دسترسی به پیامک‌ها'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('m03_manual_button')));
      await tester.pumpAndSettle();

      expect(find.byType(SmsRationaleSheet), findsNothing);
      expect(router.state.uri.path, '/dashboard');
      expect(
        container.read(onboardingControllerProvider).captureMode,
        CaptureMode.manual,
      );
      expect(container.read(onboardingControllerProvider).isCompleted, isTrue);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsOneWidget);
    },
  );

  testWidgets(
    'mounting DashboardPage preserves pre-populated OnboardingStore completedAt',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final completedAt = DateTime.utc(2026, 12, 2, 8, 15);
      final store = InMemoryOnboardingStore();
      await store.write(
        OnboardingPersistedState(
          completedAt: completedAt,
          captureMode: CaptureMode.manual,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          ..._readyEmptyOverrides(
            gateway: _FakePermissionGateway(smsGranted: false),
          ),
          onboardingStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        container.read(onboardingControllerProvider).completedAt,
        completedAt,
      );
      expect((await store.read()).completedAt, completedAt);
    },
  );
}

List<Override> _readyEmptyOverrides({
  _FakePermissionGateway? gateway,
  AccountsSnapshot? accounts,
  CryptoSnapshot? crypto,
  DashboardReviewSnapshot? review,
  DashboardSpendSnapshot? spend,
  DashboardRecentSnapshot? recent,
}) => [
  currencySettingsProvider.overrideWithValue(
    MemoryCurrencySettings(CurrencyMode.rial),
  ),
  permissionGatewayProvider.overrideWithValue(
    gateway ?? _FakePermissionGateway(smsGranted: false),
  ),
  dashboardAccountsProvider.overrideWithValue(
    accounts ?? AccountsSnapshot.available(accounts: const []),
  ),
  dashboardCryptoProvider.overrideWithValue(
    crypto ?? const CryptoSnapshot.empty(),
  ),
  dashboardReviewProvider.overrideWithValue(
    review ?? const DashboardReviewSnapshot.available(count: 0, sumRials: 0),
  ),
  dashboardCurrentMonthProvider.overrideWithValue(const JalaliMonth(1405, 9)),
  dashboardSpendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
    spend ??
        DashboardSpendSnapshot.available(
          totalSpendRial: 0,
          categories: const [],
        ),
  ),
  dashboardRecentProvider.overrideWithValue(
    recent ??
        DashboardRecentSnapshot.available(rows: const [], totalLedgerCount: 0),
  ),
];

class _FakePermissionGateway implements PermissionGateway {
  _FakePermissionGateway({
    required this.smsGranted,
    this.grantOnRequest = false,
  });

  bool smsGranted;
  final bool grantOnRequest;

  @override
  Future<PermissionSnapshot> readCurrent() async => PermissionSnapshot(
        smsGranted: smsGranted,
        notificationGranted: false,
      );

  @override
  Future<PermissionSnapshot> requestAll() async {
    if (grantOnRequest) {
      smsGranted = true;
    }
    return PermissionSnapshot(
      smsGranted: smsGranted,
      notificationGranted: false,
    );
  }
}
