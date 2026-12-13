import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/core/settings/hide_balances_provider.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/features/accounts/accounts_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_provider.dart';
import 'package:smartfinance/features/dashboard/dashboard_state.dart';

import '../../helpers/golden.dart';

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  testWidgets('S07 two-card receipt at 420 logical pixels', (tester) async {
    tester.view.physicalSize = const Size(420, 890);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = buildAppRouter(initialLocation: '/accounts');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _populatedAccountsOverrides(),
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/accounts_two_cards.png'),
    );
  }, tags: ['golden']);

  group('S07 420x844 state goldens', () {
    receiptGoldenTest(
      description: 'S07 populated Accounts',
      fileName: 'accounts_populated',
      builder: () => const _AccountsGolden(empty: false),
    );
    receiptGoldenTest(
      description: 'S07 empty Accounts',
      fileName: 'accounts_empty',
      builder: () => const _AccountsGolden(empty: true),
    );
    receiptGoldenTest(
      description: 'S07 Calm v2 hidden balances Accounts',
      fileName: 'accounts_calm_v2_hidden_balances',
      builder: () => const _AccountsGolden(
        empty: false,
        hideBalances: true,
        designVersion: AppDesignVersion.calmV2,
      ),
    );
  });
}

class _AccountsGolden extends StatefulWidget {
  const _AccountsGolden({
    required this.empty,
    this.hideBalances = false,
    this.designVersion = AppDesignVersion.receiptV1,
  });

  final bool empty;
  final bool hideBalances;
  final AppDesignVersion designVersion;

  @override
  State<_AccountsGolden> createState() => _AccountsGoldenState();
}

class _AccountsGoldenState extends State<_AccountsGolden> {
  late final _router = buildAppRouter(initialLocation: '/accounts');

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      ...(widget.empty
          ? _emptyAccountsOverrides()
          : _populatedAccountsOverrides()),
      hideBalancesSettingsProvider.overrideWithValue(
        MemoryHideBalancesSettings(widget.hideBalances),
      ),
    ],
    child: SmartFinanceApp(
      router: _router,
      demoMode: false,
      designVersion: widget.designVersion,
    ),
  );
}

List<Override> _populatedAccountsOverrides() => [
  currencySettingsProvider.overrideWithValue(
    MemoryCurrencySettings(CurrencyMode.rial),
  ),
  s07NowUtcProvider.overrideWithValue(() => DateTime.utc(2026, 12, 7, 6, 45)),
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
            bankName: 'بانک ملت',
            alias: 'کارت حقوق',
            lastFour: '۴۵۶۷',
            reportedBalanceRials: 428500000,
            lastMessageAt: DateTime.utc(2026, 12, 7, 6, 45),
            isPrimary: true,
          ),
          const S07AccountRecord(
            id: 'blu-1',
            kind: S07AccountKind.bankCard,
            bankName: 'بلوبانک',
            alias: 'کارت روزمره',
            lastFour: '۸۸۱۲',
            computedBalanceRials: 124000000,
          ),
        ],
      ),
    ),
  ),
];

List<Override> _emptyAccountsOverrides() => [
  currencySettingsProvider.overrideWithValue(
    MemoryCurrencySettings(CurrencyMode.rial),
  ),
  s07NowUtcProvider.overrideWithValue(() => DateTime.utc(2026, 12, 7, 6, 45)),
  dashboardAccountsProvider.overrideWithValue(
    AccountsSnapshot.available(accounts: const []),
  ),
  s07AccountSnapshotProvider.overrideWith(
    (ref) => Stream.value(S07AccountSnapshot(isFree: true, accounts: const [])),
  ),
];
