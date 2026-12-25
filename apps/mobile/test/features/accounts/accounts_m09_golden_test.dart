import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/accounts/account_edit_sheet.dart';
import 'package:smartfinance/features/accounts/account_picker_sheet.dart';
import 'package:smartfinance/features/accounts/accounts_controller.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/accounts/bin_lookup.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';

import '../../helpers/golden.dart';

void main() {
  late BinLookup lookup;

  setUpAll(() async {
    final catalog = await loadVerifiedBundledCatalog();
    lookup = BinLookup.fromCatalog(catalog);
  });

  group('M09, M08 & S07 Calm v2 lifecycle 420x844 goldens', () {
    receiptGoldenTest(
      description: 'M09 Add Card modal Calm v2',
      fileName: 'm09_add_card_calm_v2',
      builder: () => _M09GoldenHost(lookup: lookup),
      whilePerforming: (tester) async {
        await tester.tap(find.text('open-edit'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('m09-card-number-field')),
          '6037 9910 0000 0004',
        );
        await tester.enterText(
          find.byKey(const ValueKey('m09-alias-field')),
          'کارت خرید روزمره',
        );
        await tester.enterText(
          find.byKey(const ValueKey('m09-balance-field')),
          '2500000',
        );
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final scrollable = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        );
        if (scrollable.evaluate().isNotEmpty) {
          tester.state<ScrollableState>(scrollable.first).position.jumpTo(0);
          await tester.pumpAndSettle();
        }
        return null;
      },
    );

    receiptGoldenTest(
      description: 'M09 Edit Card modal Calm v2',
      fileName: 'm09_edit_card_calm_v2',
      builder: () => _M09GoldenHost(
        lookup: lookup,
        existing: const S07AccountRecord(
          id: 'mellat-1',
          kind: S07AccountKind.bankCard,
          bankId: 'bank-mellat',
          bankName: 'بانک ملت',
          alias: 'کارت حقوق',
          bin6: '610433',
          lastFour: '4567',
          colorToken: 'teal',
          initialBalanceMinor: 1500000,
          isPrimary: true,
        ),
      ),
      whilePerforming: (tester) async {
        await tester.tap(find.text('open-edit'));
        await tester.pumpAndSettle();
        return null;
      },
    );

    receiptGoldenTest(
      description: 'M08 Account Picker Calm v2',
      fileName: 'm08_account_picker_calm_v2',
      builder: () => const _M08PickerGoldenHost(),
      whilePerforming: (tester) async {
        await tester.tap(find.text('open-picker'));
        await tester.pumpAndSettle();
        return null;
      },
    );

    receiptGoldenTest(
      description: 'S07 Calm v2 with cards, wallet, and archived section',
      fileName: 's07_lifecycle_calm_v2',
      builder: () => const _S07LifecycleGoldenHost(),
    );
  });
}

class _M09GoldenHost extends StatelessWidget {
  const _M09GoldenHost({required this.lookup, this.existing});

  final BinLookup lookup;
  final S07AccountRecord? existing;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        binLookupProvider.overrideWith((ref) => Stream.value(lookup)),
        catalogBankOptionsProvider.overrideWith(
          (ref) async => defaultBankCatalogOptions,
        ),
        currencySettingsProvider.overrideWithValue(
          MemoryCurrencySettings(CurrencyMode.toman),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: CalmTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showAccountEditSheet(context, existing: existing),
                child: const Text('open-edit'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _M08PickerGoldenHost extends StatelessWidget {
  const _M08PickerGoldenHost();

  static const _accounts = [
    LedgerAccount(
      id: 'card-1',
      title: 'کارت حقوق',
      bankName: 'بانک ملت',
      maskedPan: '•••• ۴۵۶۷',
      balanceMinor: 428500000,
    ),
    LedgerAccount(
      id: 'card-2',
      title: 'کارت روزمره',
      bankName: 'بلوبانک',
      maskedPan: '•••• ۸۸۱۲',
      balanceMinor: 124000000,
    ),
    LedgerAccount(
      id: 'wallet-1',
      title: 'کیف پول نقدی',
      bankName: '',
      maskedPan: '',
      balanceMinor: 1200000,
      isCash: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        currencySettingsProvider.overrideWithValue(
          MemoryCurrencySettings(CurrencyMode.toman),
        ),
        hideBalancesSettingsProvider.overrideWithValue(
          MemoryHideBalancesSettings(false),
        ),
        s07AccountSnapshotProvider.overrideWith(
          (ref) => Stream.value(S07AccountSnapshot(accounts: const [])),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: CalmTheme.light(),
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAccountPicker(
                  context,
                  accounts: _accounts,
                  selectedId: 'card-1',
                ),
                child: const Text('open-picker'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _S07LifecycleGoldenHost extends StatefulWidget {
  const _S07LifecycleGoldenHost();

  @override
  State<_S07LifecycleGoldenHost> createState() =>
      _S07LifecycleGoldenHostState();
}

class _S07LifecycleGoldenHostState extends State<_S07LifecycleGoldenHost> {
  late final _router = buildAppRouter(initialLocation: '/accounts');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        currencySettingsProvider.overrideWithValue(
          MemoryCurrencySettings(CurrencyMode.toman),
        ),
        hideBalancesSettingsProvider.overrideWithValue(
          MemoryHideBalancesSettings(false),
        ),
        s07NowUtcProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 7, 6, 45),
        ),
        dashboardAccountsProvider.overrideWithValue(
          AccountsSnapshot.available(
            accounts: const [DisplayAccountBalance(balanceRials: 552500000)],
          ),
        ),
        s07AccountSnapshotProvider.overrideWith(
          (ref) => Stream.value(
            S07AccountSnapshot(
              isFree: true,
              accounts: [
                S07AccountRecord(
                  id: 'mellat-1',
                  kind: S07AccountKind.bankCard,
                  bankId: 'bank-mellat',
                  bankName: 'بانک ملت',
                  alias: 'کارت حقوق',
                  lastFour: '۴۵۶۷',
                  colorToken: 'primary',
                  reportedBalanceRials: 428500000,
                  lastMessageAt: DateTime.utc(2026, 12, 7, 6, 45),
                  isPrimary: true,
                  hasTransactions: true,
                ),
                const S07AccountRecord(
                  id: 'blu-1',
                  kind: S07AccountKind.bankCard,
                  bankId: 'blubank',
                  bankName: 'بلوبانک',
                  alias: 'کارت روزمره',
                  lastFour: '۸۸۱۲',
                  colorToken: 'teal',
                  computedBalanceRials: 124000000,
                ),
                const S07AccountRecord(
                  id: 'cash-1',
                  kind: S07AccountKind.cash,
                  bankName: 'نقدی',
                  alias: 'کیف پول نقدی',
                  lastFour: '',
                  computedBalanceRials: 1200000,
                ),
                const S07AccountRecord(
                  id: 'arch-1',
                  kind: S07AccountKind.bankCard,
                  bankId: 'bank-melli',
                  bankName: 'بانک ملی',
                  alias: 'کارت قدیمی',
                  lastFour: '۹۹۱۱',
                  isArchived: true,
                ),
              ],
            ),
          ),
        ),
      ],
      child: SmartFinanceApp(
        router: _router,
        demoMode: false,
        designVersion: AppDesignVersion.calmV2,
      ),
    );
  }
}
