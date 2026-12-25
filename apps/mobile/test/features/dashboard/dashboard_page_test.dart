import 'dart:async';
import 'dart:ui' as ui;
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/data/local/repositories/review_repository.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_page.dart';
import 'package:smartfinance/features/dashboard/app_menu_sheet.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/review/review_queue_page.dart';
import 'package:smartfinance/ui/receipt/data/count_badge.dart';
import 'package:smartfinance/ui/receipt/text/amount_text.dart';

void main() {
  testWidgets('dashboard menu scrolls to the lock action', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 350));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('منو'));
    await tester.pumpAndSettle();
    final lock = find.text('تنظیم رمز قفل برنامه');
    expect(lock.hitTestable(), findsNothing);
    await tester.drag(find.byType(AppMenuSheet), const Offset(0, -315));
    await tester.pumpAndSettle();
    expect(lock.hitTestable(), findsOneWidget);
    await tester.tap(lock);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Dashboard renders independent summaries and routes truthfully', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
    expect(find.text('حساب‌های بانکی'), findsOneWidget);
    expect(find.text('پورتفوی رمزارز'), findsOneWidget);
    expect(find.text('۳ تراکنش مبهم نیازمند بازبینی شماست'), findsOneWidget);
    expect(find.text('تراز کل مالی'), findsOneWidget);
    expect(find.text('هزینه‌های این ماه'), findsOneWidget);
    expect(
      find.textContaining('مشاهده همه تراکنش‌ها (۴۲ قلم)'),
      findsOneWidget,
    );
    final transferBadge = tester.widget<Text>(find.text('انتقال'));
    expect(transferBadge.style?.color, ReceiptTokens.tealText);
    for (final merchant in _merchants) {
      expect(find.text(merchant), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('dashboard-view-ledger')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/accounts');
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');

    await tester.tap(find.byKey(const ValueKey('dashboard-review')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard/review');
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');

    await tester.ensureVisible(
      find.byKey(const ValueKey('dashboard-view-ledger')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard-view-ledger')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/ledger');
    await tester.tap(find.byKey(const ValueKey('receipt-tab-crypto')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/crypto');
  });

  testWidgets('currency toggle updates all displayed Dashboard amounts', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    final settings = MemoryCurrencySettings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(currencySettings: settings),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('۱۲,۰۰۰,۰۰۰'), findsOneWidget);
    expect(find.textContaining('۸,۰۰۰,۰۰۰ ریال'), findsOneWidget);
    expect(find.textContaining('۴,۰۰۰,۰۰۰ ریال'), findsOneWidget);
    expect(find.textContaining('۱,۴۰۰,۰۰۰ ریال'), findsOneWidget);
    expect(find.textContaining('۶۵۰,۰۰۰ ریال'), findsOneWidget);
    expect(find.textContaining('۱۰۰,۰۰۰- ریال'), findsOneWidget);
    final tomanCenter = tester.getCenter(
      find.byKey(const ValueKey('currency-toggle-toman')),
    );
    final rialCenter = tester.getCenter(
      find.byKey(const ValueKey('currency-toggle-rial')),
    );
    expect(rialCenter.dx, greaterThan(tomanCenter.dx));
    await tester.tap(find.byKey(const ValueKey('currency-toggle-toman')));
    await tester.pumpAndSettle();

    expect(settings.value, CurrencyMode.toman);
    expect(find.textContaining('۱,۲۰۰,۰۰۰'), findsOneWidget);
    expect(find.textContaining('۸۰۰,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('۴۰۰,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('۱۴۰,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('۶۵,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('۱۰,۰۰۰- تومان'), findsOneWidget);
  });

  testWidgets('dashboard actions have accessible 48dp targets and state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _populatedOverrides(),
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      const rialKey = ValueKey('currency-toggle-rial');
      const tomanKey = ValueKey('currency-toggle-toman');
      const accountsKey = ValueKey('dashboard-accounts');
      const cryptoKey = ValueKey('dashboard-crypto');
      for (final key in [rialKey, tomanKey, accountsKey, cryptoKey]) {
        expect(tester.getSize(find.byKey(key)).width, greaterThanOrEqualTo(48));
        expect(
          tester.getSize(find.byKey(key)).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          find.ancestor(of: find.byKey(key), matching: find.byType(Ink)),
          findsOneWidget,
        );
      }

      expect(
        tester
            .getSemantics(find.byKey(rialKey))
            .hasFlag(SemanticsFlag.isSelected),
        isTrue,
      );
      expect(
        tester
            .getSemantics(find.byKey(tomanKey))
            .hasFlag(SemanticsFlag.isSelected),
        isFalse,
      );
      for (final label in ['منو', 'قفل برنامه', 'اعلان‌ها']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(node.hasFlag(SemanticsFlag.isEnabled), isTrue);
      }

      await tester.tap(find.byKey(tomanKey));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.byKey(tomanKey))
            .hasFlag(SemanticsFlag.isSelected),
        isTrue,
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Crypto subtotal navigates to the named Crypto branch', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('dashboard-crypto')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/crypto');
  });

  testWidgets('ready zero review reacts and hides the banner only at zero', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        ..._populatedOverrides(
          reviewOverride: dashboardReviewProvider.overrideWith(
            (ref) => ref.watch(_reviewFixtureProvider),
          ),
        ),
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

    expect(find.byKey(const ValueKey('dashboard-review')), findsOneWidget);
    container.read(_reviewFixtureProvider.notifier).state =
        const DashboardReviewSnapshot.available(count: 0, sumRials: 0);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('dashboard-review')), findsNothing);
    expect(find.text('مجموع دارایی‌های شما'), findsOneWidget);
    expect(find.text('هزینه‌های این ماه'), findsOneWidget);
    for (final merchant in _merchants) {
      expect(find.text(merchant), findsOneWidget);
    }
  });

  testWidgets('negative ready review total keeps its debit sign', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(
          reviewOverride: dashboardReviewProvider.overrideWithValue(
            const DashboardReviewSnapshot.available(
              count: 1,
              sumRials: -650_000,
            ),
          ),
        ),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AmountText &&
            widget.minor == -650_000 &&
            widget.direction == AmountDirection.debit,
      ),
      findsOneWidget,
    );
    expect(find.textContaining('۶۵۰,۰۰۰- ریال'), findsOneWidget);
  });

  testWidgets('loading review does not claim review is required', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(
          reviewOverride: dashboardReviewProvider.overrideWithValue(
            const DashboardReviewSnapshot.loading(),
          ),
        ),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pump();

    expect(find.text('بررسی لازم'), findsNothing);
    expect(find.text('در حال بررسی تراکنش‌ها…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('unavailable review does not claim review is required', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(
          reviewOverride: dashboardReviewProvider.overrideWithValue(
            const DashboardReviewSnapshot.unavailable(),
          ),
        ),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('بررسی لازم'), findsNothing);
    expect(find.text('صف بررسی در دسترس نیست'), findsOneWidget);
  });

  testWidgets(
    'unavailable feeds keep healthy summaries and show partial status',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardAccountsProvider.overrideWithValue(
              AccountsSnapshot.available(
                accounts: const [
                  DisplayAccountBalance(balanceRials: 8_000_000),
                ],
                freshness: DataFreshness.stale,
              ),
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

      expect(
        find.byKey(const ValueKey('dashboard-networth-partial')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dashboard-net-worth-ready')),
        findsNothing,
      );
      expect(find.text('حساب‌های بانکی'), findsOneWidget);
      expect(find.text('پورتفوی رمزارز'), findsOneWidget);
      expect(find.text('آخرین همگام‌سازی بانکی'), findsNothing);
      expect(find.text('داده قدیمی است'), findsOneWidget);
      expect(find.text('هزینه‌های این ماه در دسترس نیست'), findsOneWidget);
      expect(find.text('مشاهده همه تراکنش‌ها'), findsOneWidget);
      expect(find.textContaining('۰ قلم'), findsNothing);
    },
  );

  testWidgets('loading recent feed uses a generic ledger action', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(
          recent: const DashboardRecentSnapshot.loading(),
        ),
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pump();

    expect(find.text('مشاهده همه تراکنش‌ها'), findsOneWidget);
    expect(find.textContaining('۰ قلم'), findsNothing);
  });

  testWidgets('narrow Dashboard handles long merchant and int64 values', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(() async {
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.binding.setSurfaceSize(null);
    });
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    const largestInt64 = 9223372036854775807;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardAccountsProvider.overrideWithValue(
            AccountsSnapshot.available(
              accounts: const [
                DisplayAccountBalance(balanceRials: largestInt64),
              ],
            ),
          ),
          dashboardCryptoProvider.overrideWithValue(
            const CryptoSnapshot.unavailable(),
          ),
          dashboardReviewProvider.overrideWithValue(
            const DashboardReviewSnapshot.available(
              count: 1,
              sumRials: largestInt64,
            ),
          ),
          dashboardCurrentMonthProvider.overrideWithValue(
            const JalaliMonth(1405, 9),
          ),
          dashboardSpendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
            DashboardSpendSnapshot.available(
              totalSpendRial: largestInt64,
              categories: const [
                SpendBucket(categoryId: 'food', amountRial: largestInt64),
              ],
            ),
          ),
          dashboardRecentProvider.overrideWithValue(
            DashboardRecentSnapshot.available(
              totalLedgerCount: 1,
              rows: [
                RecentActivityRow(
                  transactionId: 'synthetic-large',
                  title: 'نام پذیرنده بسیار بلند که نباید باعث بیرون‌زدگی از رسید شود',
                  categoryId: 'food',
                  amountRial: -largestInt64,
                  occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
                ),
              ],
            ),
          ),
        ],
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اطلاعات ناقص'), findsOneWidget);
    expect(find.textContaining('نام پذیرنده بسیار بلند'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('negative net worth and account subtotal keep debit signs', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardAccountsProvider.overrideWithValue(
            AccountsSnapshot.available(
              accounts: const [DisplayAccountBalance(balanceRials: -1_000_000)],
            ),
          ),
          dashboardCryptoProvider.overrideWithValue(
            const CryptoSnapshot.unavailable(),
          ),
          dashboardReviewProvider.overrideWithValue(
            const DashboardReviewSnapshot.available(count: 0, sumRials: 0),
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

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AmountText &&
            widget.minor == -1_000_000 &&
            widget.direction == AmountDirection.debit,
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('narrow 390x844 Dashboard interactions work at 1.0x and 1.3x', (
    tester,
  ) async {
    for (final scale in [1.0, 1.3]) {
      final router = buildAppRouter(initialLocation: '/dashboard');
      try {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        tester.binding.platformDispatcher.textScaleFactorTestValue = scale;
        final settings = MemoryCurrencySettings();

        await tester.pumpWidget(
          ProviderScope(
            overrides: _populatedOverrides(currencySettings: settings),
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('currency-toggle-toman')));
        await tester.pumpAndSettle();
        expect(settings.value, CurrencyMode.toman);
        expect(find.textContaining('۱,۲۰۰,۰۰۰'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/accounts');
        expect(tester.takeException(), isNull);
        router.pop();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/dashboard');
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('dashboard-review')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/dashboard/review');
        expect(tester.takeException(), isNull);
        router.pop();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/dashboard');
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byKey(const ValueKey('dashboard-view-ledger')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('dashboard-view-ledger')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/ledger');
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const ValueKey('receipt-tab-dashboard')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/dashboard');
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byKey(const ValueKey('dashboard-crypto')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('dashboard-crypto')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/crypto');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.binding.setSurfaceSize(null);
      }
    }
  });

  testWidgets(
    'eye toggle masks S02 balances and S07 without hiding transaction amounts, and persists on reopen',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var router = buildAppRouter(initialLocation: '/dashboard');
      try {
        final hideSettings = MemoryHideBalancesSettings(false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._populatedOverrides(hideBalancesSettings: hideSettings),
              s07AccountSnapshotProvider.overrideWith(
                (ref) => Stream.value(
                  S07AccountSnapshot(
                    accounts: [
                      S07AccountRecord(
                        id: 'mellat-1',
                        kind: S07AccountKind.bankCard,
                        bankName: 'بانک ملت',
                        alias: 'کارت حقوق',
                        lastFour: '۴۵۶۷',
                        reportedBalanceRials: 8_000_000,
                        isPrimary: true,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        const eyeKey = ValueKey('dashboard-hide-balances-toggle');
        expect(find.byKey(eyeKey), findsOneWidget);
        expect(
          tester.getSize(find.byKey(eyeKey)).width,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(eyeKey)).height,
          greaterThanOrEqualTo(48),
        );
        expect(find.bySemanticsLabel('پنهان کردن موجودی'), findsOneWidget);

        expect(find.textContaining('۱۲,۰۰۰,۰۰۰'), findsOneWidget);
        expect(find.textContaining('۸,۰۰۰,۰۰۰ ریال'), findsOneWidget);
        expect(find.textContaining('۴,۰۰۰,۰۰۰ ریال'), findsOneWidget);

        await tester.tap(find.byKey(eyeKey));
        await tester.pumpAndSettle();

        expect(hideSettings.value, isTrue);
        expect(find.bySemanticsLabel('نمایش موجودی'), findsOneWidget);
        // 1 net worth + 2 breakdown subtotals
        expect(find.text('••••••'), findsNWidgets(3));
        expect(find.textContaining('۱۲,۰۰۰,۰۰۰'), findsNothing);
        expect(find.textContaining('۸,۰۰۰,۰۰۰'), findsNothing);
        expect(find.textContaining('۴,۰۰۰,۰۰۰'), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('۱۲,۰۰۰,۰۰۰|۸,۰۰۰,۰۰۰|۴,۰۰۰,۰۰۰')),
          findsNothing,
        );
        expect(find.bySemanticsLabel('مبلغ پنهان'), findsNWidgets(3));

        // Ordinary review, spending, and transaction amounts stay readable.
        expect(find.textContaining('۶۵۰,۰۰۰ ریال'), findsOneWidget);
        expect(find.textContaining('۱,۴۰۰,۰۰۰ ریال'), findsOneWidget);
        expect(find.textContaining('۱۰۰,۰۰۰- ریال'), findsOneWidget);

        // S07 shares the persisted masked state.
        await tester.tap(find.byKey(const ValueKey('dashboard-accounts')));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/accounts');
        expect(find.text('••••••'), findsNWidgets(2));
        expect(find.textContaining('۸,۰۰۰,۰۰۰'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('۸,۰۰۰,۰۰۰')), findsNothing);

        // Reopening Dashboard restores the persisted hidden state.
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        router = buildAppRouter(initialLocation: '/dashboard');

        await tester.pumpWidget(
          ProviderScope(
            overrides: _populatedOverrides(hideBalancesSettings: hideSettings),
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel('نمایش موجودی'), findsOneWidget);
        expect(find.text('••••••'), findsNWidgets(3));
        expect(find.textContaining('۱۲,۰۰۰,۰۰۰'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Calm v2 S02 eye toggle has accessible target and masks balances',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final router = buildAppRouter(initialLocation: '/dashboard');
      try {
        final hideSettings = MemoryHideBalancesSettings(false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: _populatedOverrides(hideBalancesSettings: hideSettings),
            child: SmartFinanceApp(
              router: router,
              designVersion: AppDesignVersion.calmV2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('dashboard-net-worth-ready')),
          findsOneWidget,
        );

        const eyeKey = ValueKey('dashboard-hide-balances-toggle');
        expect(find.byKey(eyeKey), findsOneWidget);
        expect(
          tester.getSize(find.byKey(eyeKey)).width,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(eyeKey)).height,
          greaterThanOrEqualTo(48),
        );

        await tester.tap(find.byKey(eyeKey));
        await tester.pumpAndSettle();
        expect(find.text('••••••'), findsNWidgets(3));
        expect(find.bySemanticsLabel('نمایش موجودی'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'English locale uses Hide/Show balances semantics on eye toggle',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: _populatedOverrides(
              hideBalancesSettings: MemoryHideBalancesSettings(false),
            ),
            child: const MaterialApp(
              locale: Locale('en'),
              home: Scaffold(body: DashboardPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        const eyeKey = ValueKey('dashboard-hide-balances-toggle');
        expect(find.bySemanticsLabel('Hide balances'), findsOneWidget);

        await tester.tap(find.byKey(eyeKey));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Show balances'), findsOneWidget);
        expect(find.bySemanticsLabel('Hidden balance'), findsNWidgets(3));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'Calm v2 S02 review row renders compact card, CountBadge, readable amount, and RTL chevron, and hides at zero',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      final hideSettings = MemoryHideBalancesSettings(false);
      final container = ProviderContainer(
        overrides: _populatedOverrides(
          hideBalancesSettings: hideSettings,
          reviewOverride: dashboardReviewProvider.overrideWith(
            (ref) => ref.watch(_reviewFixtureProvider),
          ),
        ),
      );
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: SmartFinanceApp(
              router: router,
              designVersion: AppDesignVersion.calmV2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final reviewFinder = find.byKey(const ValueKey('dashboard-review'));
        expect(reviewFinder, findsOneWidget);
        expect(tester.getSize(reviewFinder).height, greaterThanOrEqualTo(48));

        final badgeFinder = find.descendant(
          of: reviewFinder,
          matching: find.byType(CountBadge),
        );
        expect(badgeFinder, findsOneWidget);
        expect(tester.widget<CountBadge>(badgeFinder).count, 3);

        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.text('تراکنش منتظر تأییدته'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.textContaining('۶۵۰,۰۰۰ ریال'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.text('هوش مصنوعی مطمئن نبود؛ یه نگاه بنداز'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.byIcon(Icons.auto_awesome),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.byIcon(Icons.chevron_right_rounded),
          ),
          findsOneWidget,
        );
        expect(find.text('۳ تراکنش مبهم نیازمند بازبینی شماست'), findsNothing);
        expect(find.text('بررسی لازم'), findsNothing);

        final accent = tester.widget<Container>(
          find
              .ancestor(
                of: find.byIcon(Icons.auto_awesome),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (accent.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(CalmTokens.radius),
        );

        final semantics = tester.ensureSemantics();
        try {
          final actionNode = tester.getSemantics(reviewFinder);
          expect(actionNode.hasFlag(SemanticsFlag.isButton), isTrue);
          expect(actionNode.hasFlag(SemanticsFlag.isFocusable), isTrue);
          expect(
            actionNode.getSemanticsData().hasAction(ui.SemanticsAction.tap),
            isTrue,
          );
          expect(
            find.bySemanticsLabel('۶۵۰,۰۰۰ ریال'),
            findsOneWidget,
            reason: 'The review sum remains available to screen readers.',
          );
          expect(
            find.bySemanticsLabel('۳ تراکنش منتظر تأییدته'),
            findsNothing,
            reason: 'The decorative badge must not repeat the headline count.',
          );
          expect(
            find.bySemanticsLabel(
              '۳ تراکنش منتظر تأییدته. هوش مصنوعی مطمئن نبود؛ یه نگاه بنداز',
            ),
            findsOneWidget,
          );
        } finally {
          semantics.dispose();
        }

        final cardMaterial = tester.widget<Material>(
          find
              .ancestor(of: reviewFinder, matching: find.byType(Material))
              .first,
        );
        expect(cardMaterial.color, CalmTokens.card);

        // Hiding balances keeps the review amount readable (isBalance: false).
        await tester.tap(
          find.byKey(const ValueKey('dashboard-hide-balances-toggle')),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.textContaining('۶۵۰,۰۰۰ ریال'),
          ),
          findsOneWidget,
        );

        // Zero count hides the review banner completely.
        container.read(_reviewFixtureProvider.notifier).state =
            const DashboardReviewSnapshot.available(count: 0, sumRials: 0);
        await tester.pumpAndSettle();
        expect(reviewFinder, findsNothing);
        expect(find.byType(CountBadge), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        router.dispose();
      }
    },
  );

  testWidgets('Calm v2 review dock fits 375px portrait and landscape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dashboard-review')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(812, 375));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dashboard-review')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Calm day subtotal excludes neutral internal transfers', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    final nowUtc = DateTime.utc(2026, 12, 6, 15);
    final recent = DashboardRecentSnapshot.available(
      totalLedgerCount: 2,
      rows: [
        RecentActivityRow(
          transactionId: 'today-food',
          title: 'خوراک روز',
          categoryId: 'food',
          amountRial: -284_000,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 11),
        ),
        RecentActivityRow(
          transactionId: 'today-transfer',
          title: 'انتقال داخلی',
          categoryId: 'transfer',
          amountRial: -500_000,
          occurredAtUtc: DateTime.utc(2026, 12, 6, 10),
          direction: RecentActivityDirection.neutral,
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ..._populatedOverrides(recent: recent),
          dashboardClockProvider.overrideWithValue(_TestDashboardClock(nowUtc)),
        ],
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final todayNet = find.byKey(
      const ValueKey('dashboard-recent-day-net-امروز'),
    );
    final amount = tester.widget<AmountText>(
      find.descendant(of: todayNet, matching: find.byType(AmountText)),
    );
    expect(amount.minor, -284_000);
  });

  testWidgets(
    'Calm day nets use Tehran dates and suppress truncated oldest group',
    (tester) async {
      final router = buildAppRouter(initialLocation: '/dashboard');
      addTearDown(router.dispose);
      final recent = DashboardRecentSnapshot.available(
        totalLedgerCount: 6,
        rows: [
          _recentRow('today-a', -10, DateTime.utc(2026, 12, 6, 20, 30)),
          _recentRow('today-b', -20, DateTime.utc(2026, 12, 6, 20, 45)),
          _recentRow('yesterday-a', -30, DateTime.utc(2026, 12, 6, 18, 30)),
          _recentRow('yesterday-b', -40, DateTime.utc(2026, 12, 6, 18)),
          _recentRow('oldest-truncated', -60, DateTime.utc(2026, 12, 5, 18)),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._populatedOverrides(recent: recent),
            dashboardClockProvider.overrideWithValue(
              _TestDashboardClock(DateTime.utc(2026, 12, 6, 21)),
            ),
          ],
          child: SmartFinanceApp(
            router: router,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('امروز'), findsOneWidget);
      expect(find.text('دیروز'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dashboard-recent-day-net-امروز')),
        findsOneWidget,
      );
      final yesterdayNet = find.byKey(
        const ValueKey('dashboard-recent-day-net-دیروز'),
      );
      expect(yesterdayNet, findsOneWidget);
      expect(
        tester
            .widget<AmountText>(
              find.descendant(
                of: yesterdayNet,
                matching: find.byType(AmountText),
              ),
            )
            .minor,
        -70,
      );
      expect(find.text('۲ روز پیش'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dashboard-recent-day-net-۲ روز پیش')),
        findsNothing,
      );
    },
  );

  testWidgets('Calm quick actions use square tiles and truthful destinations', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedOverrides(),
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final manualAction = find.text('ثبت دستی');
    final manualTapTarget = find
        .ancestor(of: manualAction, matching: find.byType(InkWell))
        .first;
    expect(tester.getSize(manualTapTarget).height, greaterThanOrEqualTo(48));

    final glyphTile = find
        .ancestor(
          of: find.byIcon(Icons.add_rounded),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(glyphTile), const Size(50, 50));
    final tileDecoration = tester.widget<Container>(glyphTile).decoration!;
    expect(tileDecoration, isA<BoxDecoration>());
    expect((tileDecoration as BoxDecoration).borderRadius, isNotNull);
    expect(tileDecoration.shape, BoxShape.rectangle);

    await tester.ensureVisible(find.text('خرید روزانه'));
    await tester.tap(find.text('خرید روزانه'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/ledger/synthetic-0');

    router.go('/dashboard');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('گزارش ماه'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('گزارش ماه'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard');
    expect(find.text('گزارش خرج‌های آذر ۱۴۰۵'), findsOneWidget);
    expect(find.text('مجموع خرج‌های ثبت‌شده'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('dashboard-month-report-general-ledger')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('dashboard-month-report-general-ledger')),
    );
    await tester.tap(
      find.byKey(const ValueKey('dashboard-month-report-general-ledger')),
    );
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/ledger');

    router.go('/dashboard');
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('dashboard-spending-details')),
    );
    await tester.tap(find.byKey(const ValueKey('dashboard-spending-details')));
    await tester.pumpAndSettle();
    expect(find.text('گزارش خرج‌های آذر ۱۴۰۵'), findsOneWidget);
    Navigator.of(tester.element(find.text('گزارش خرج‌های آذر ۱۴۰۵'))).pop();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('دنگ و دونگ'));
    await tester.tap(find.text('دنگ و دونگ'));
    await tester.pump();
    expect(find.text('فضای اشتراکی هنوز در دسترس نیست'), findsOneWidget);
  });

  testWidgets(
    'Calm v2 S02 review loading and unavailable states stay distinct from zero',
    (tester) async {
      for (final scenario in [
        (
          snapshot: const DashboardReviewSnapshot.loading(),
          expectedText: 'در حال بررسی تراکنش‌ها…',
          expectSpinner: true,
        ),
        (
          snapshot: const DashboardReviewSnapshot.unavailable(),
          expectedText: 'صف بررسی در دسترس نیست',
          expectSpinner: false,
        ),
      ]) {
        final router = buildAppRouter(initialLocation: '/dashboard');
        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: _populatedOverrides(
                reviewOverride: dashboardReviewProvider.overrideWithValue(
                  scenario.snapshot,
                ),
              ),
              child: SmartFinanceApp(
                router: router,
                designVersion: AppDesignVersion.calmV2,
              ),
            ),
          );
          await tester.pump();

          expect(find.text(scenario.expectedText), findsOneWidget);
          expect(find.byKey(const ValueKey('dashboard-review')), findsNothing);
          expect(find.byType(CountBadge), findsNothing);
          expect(find.text('بررسی لازم'), findsNothing);
          final statusMaterial = tester.widget<Material>(
            find
                .ancestor(
                  of: find.text(scenario.expectedText),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(statusMaterial.color, CalmTokens.card);
          if (scenario.expectSpinner) {
            expect(
              find.descendant(
                of: find
                    .ancestor(
                      of: find.text(scenario.expectedText),
                      matching: find.byType(Material),
                    )
                    .first,
                matching: find.byType(CircularProgressIndicator),
              ),
              findsOneWidget,
            );
          } else {
            expect(
              find.descendant(
                of: find
                    .ancestor(
                      of: find.text(scenario.expectedText),
                      matching: find.byType(Material),
                    )
                    .first,
                matching: find.byType(CircularProgressIndicator),
              ),
              findsNothing,
            );
          }
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          router.dispose();
        }
      }
    },
  );

  testWidgets(
    'live review stream triages 2 -> 1 -> 0 through named review route without relaunch',
    (tester) async {
      final fakeRepo = _FakeReviewRepository([
        const ReviewItem(
          id: 'rev-1',
          merchant: 'فروشگاه تست اول',
          amountMinor: 250_000,
          level: 'llm',
          categoryId: 'food',
          confidence: 0.62,
        ),
        const ReviewItem(
          id: 'rev-2',
          merchant: 'فروشگاه تست دوم',
          amountMinor: 400_000,
          level: 'llm',
          categoryId: 'shopping',
          confidence: 0.58,
        ),
      ]);
      addTearDown(fakeRepo.dispose);

      final router = buildAppRouter(initialLocation: '/dashboard');
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._populatedOverrides(includeReviewOverride: false),
              dashboardReviewSupportsDatabaseProvider.overrideWithValue(true),
              reviewRepositoryProvider.overrideWith((ref) async => fakeRepo),
            ],
            child: SmartFinanceApp(
              router: router,
              designVersion: AppDesignVersion.calmV2,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final reviewFinder = find.byKey(const ValueKey('dashboard-review'));
        expect(reviewFinder, findsOneWidget);
        expect(tester.widget<CountBadge>(find.byType(CountBadge)).count, 2);
        expect(find.text('تراکنش منتظر تأییدته'), findsOneWidget);
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.textContaining('۶۵۰,۰۰۰ ریال'),
          ),
          findsOneWidget,
        );

        // Navigate to named review route and confirm the first item (2 -> 1).
        await tester.tap(reviewFinder);
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/dashboard/review');
        expect(find.byType(ReviewQueuePage), findsOneWidget);
        expect(find.text('فروشگاه تست اول'), findsOneWidget);
        expect(find.text('فروشگاه تست دوم'), findsNothing);

        // Calm review presents one actionable card at a time.
        await tester.ensureVisible(
          find.byKey(const ValueKey('review-confirm')),
        );
        await tester.tap(find.byKey(const ValueKey('review-confirm')));
        await tester.pumpAndSettle();
        expect(find.text('فروشگاه تست اول'), findsNothing);
        expect(find.text('فروشگاه تست دوم'), findsOneWidget);

        // Pop back to S02 without relaunch: count updates 2 -> 1 immediately.
        router.pop();
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/dashboard');
        expect(reviewFinder, findsOneWidget);
        expect(tester.widget<CountBadge>(find.byType(CountBadge)).count, 1);
        expect(find.text('تراکنش منتظر تأییدته'), findsOneWidget);
        expect(
          find.descendant(
            of: reviewFinder,
            matching: find.textContaining('۴۰۰,۰۰۰ ریال'),
          ),
          findsOneWidget,
        );

        // Navigate again and confirm the remaining item (1 -> 0).
        await tester.tap(reviewFinder);
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/dashboard/review');
        await tester.ensureVisible(
          find.byKey(const ValueKey('review-confirm')),
        );
        await tester.tap(find.byKey(const ValueKey('review-confirm')));
        await tester.pumpAndSettle();
        expect(find.text('فروشگاه تست دوم'), findsNothing);

        // Pop back to S02 without relaunch: banner disappears at zero.
        router.pop();
        await tester.pumpAndSettle();

        expect(router.state.uri.path, '/dashboard');
        expect(reviewFinder, findsNothing);
        expect(find.byType(CountBadge), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
      }
    },
  );
}

class _TestDashboardClock implements DashboardClock {
  const _TestDashboardClock(this.fixedNowUtc);

  final DateTime fixedNowUtc;

  @override
  DateTime nowUtc() => fixedNowUtc;

  @override
  void Function() schedule(Duration delay, void Function() callback) => () {};
}

final _reviewFixtureProvider = StateProvider<DashboardReviewSnapshot>(
  (ref) => const DashboardReviewSnapshot.available(count: 3, sumRials: 650_000),
);

List<Override> _populatedOverrides({
  Override? reviewOverride,
  bool includeReviewOverride = true,
  DashboardRecentSnapshot? recent,
  CurrencySettings? currencySettings,
  HideBalancesSettings? hideBalancesSettings,
}) => [
  currencySettingsProvider.overrideWithValue(
    currencySettings ?? MemoryCurrencySettings(CurrencyMode.rial),
  ),
  hideBalancesSettingsProvider.overrideWithValue(
    hideBalancesSettings ?? MemoryHideBalancesSettings(false),
  ),
  dashboardAccountsProvider.overrideWithValue(
    AccountsSnapshot.available(
      accounts: const [DisplayAccountBalance(balanceRials: 8_000_000)],
    ),
  ),
  dashboardCryptoProvider.overrideWithValue(
    const CryptoSnapshot.available(valuationRials: 4_000_000),
  ),
  if (includeReviewOverride)
    reviewOverride ??
        dashboardReviewProvider.overrideWithValue(
          const DashboardReviewSnapshot.available(count: 3, sumRials: 650_000),
        ),
  dashboardCurrentMonthProvider.overrideWithValue(const JalaliMonth(1405, 9)),
  dashboardSpendProvider(const JalaliMonth(1405, 9)).overrideWithValue(
    DashboardSpendSnapshot.available(
      totalSpendRial: 1_400_000,
      categories: const [
        SpendBucket(categoryId: 'food', amountRial: 700_000),
        SpendBucket(categoryId: 'transport', amountRial: 500_000),
        SpendBucket(categoryId: 'shopping', amountRial: 200_000),
      ],
    ),
  ),
  dashboardRecentProvider.overrideWithValue(
    recent ??
        DashboardRecentSnapshot.available(
          totalLedgerCount: 42,
          rows: [
            for (var index = 0; index < _merchants.length; index++)
              RecentActivityRow(
                transactionId: 'synthetic-$index',
                title: _merchants[index],
                categoryId: index == 2 ? 'transfer' : 'food',
                amountRial: -(index + 1) * 100_000,
                occurredAtUtc: DateTime.utc(2026, 12, 6, 10, index),
              ),
          ],
        ),
  ),
];

const _merchants = [
  'خرید روزانه',
  'پرداخت حقوق ماهانه',
  'انتقال به کارت ملت',
  'خرید تتر (USDT)',
  'اشتراک فیلیمو',
];

RecentActivityRow _recentRow(String id, int amount, DateTime occurredAt) =>
    RecentActivityRow(
      transactionId: id,
      title: id,
      categoryId: 'food',
      amountRial: amount,
      occurredAtUtc: occurredAt,
    );

class _FakeReviewRepository implements ReviewRepository {
  _FakeReviewRepository(List<ReviewItem> initial)
    : _items = List<ReviewItem>.of(initial);

  final List<ReviewItem> _items;
  final _controller = StreamController<List<ReviewItem>>.broadcast();
  bool _consent = false;

  @override
  Stream<List<ReviewItem>> watchItems() async* {
    yield List<ReviewItem>.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<List<ReviewCategory>> categories() async => const [
    ReviewCategory('food', 'خوراک'),
    ReviewCategory('shopping', 'خرید'),
  ];

  @override
  Future<int> confirm(String id) async {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    final removed = before - _items.length;
    if (removed > 0) {
      _controller.add(List<ReviewItem>.unmodifiable(_items));
    }
    return removed;
  }

  @override
  Future<int> exclude(String id) => confirm(id);

  @override
  Future<int> confirmAll(Iterable<String> ids) async {
    final set = ids.toSet();
    final before = _items.length;
    _items.removeWhere((item) => set.contains(item.id));
    final removed = before - _items.length;
    if (removed > 0) {
      _controller.add(List<ReviewItem>.unmodifiable(_items));
    }
    return removed;
  }

  @override
  Future<bool> feedbackConsent() async => _consent;

  @override
  Future<void> setFeedbackConsent(bool consent) async {
    _consent = consent;
  }

  @override
  Future<void> undoLastResolution() async {}

  @override
  Future<void> changeCategory(
    String id,
    String categoryId, {
    required String ruleId,
  }) async {
    await confirm(id);
  }

  Future<void> dispose() => _controller.close();
}
