import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/settings/currency_mode_provider.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/crypto_sync.dart';
import 'package:smartfinance/features/crypto/portfolio_page.dart';
import 'package:smartfinance/features/crypto/portfolio_controller.dart';

import '../../helpers/golden.dart';

class _Sync extends Fake implements CryptoSync {
  final calls = <bool>[];
  @override
  Future<bool> refresh({bool ifNeeded = false}) async {
    calls.add(ifNeeded);
    return true;
  }
}

Map<CryptoWallet, List<CryptoAsset>> fixture(String state) {
  if (state == 'empty') return {};
  final time = DateTime.now()
      .subtract(Duration(minutes: state == 'stale' ? 15 : 1))
      .millisecondsSinceEpoch;
  CryptoWallet wallet(String id) => CryptoWallet(
    id: id,
    chain: 'evm',
    network: 'ethereum',
    address: '0x000000000000000000000000000000000000000$id',
    label: 'کیف پول $id',
    lastSyncedAt: time,
    createdAt: 1,
    updatedAt: 1,
    version: 1,
  );
  CryptoAsset asset(
    String id,
    String symbol,
    int raw,
    int decimals,
    int? cents,
    int bp,
  ) => CryptoAsset(
    id: '$id-$symbol',
    walletId: id,
    symbol: symbol,
    balanceRaw: '$raw',
    decimals: decimals,
    valueIrrMinor: cents == null ? null : cents * 6725,
    valueUsdCents: cents,
    change24hBp: bp,
    valueOverflow: 0,
    isStale: 0,
    pricedAt: time,
    updatedAt: time,
  );
  return {
    wallet('1'): [
      asset('1', 'ETH', 125, 2, 100000, 250),
      asset('1', 'USDT', 300, 0, state == 'partial' ? null : 30000, 0),
    ],
    wallet('2'): [asset('2', 'ETH', 5, 1, 40000, 250)],
  };
}

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  test('combines quantities at different scales and weights known values', () {
    final view = PortfolioController(fixture('populated'));
    expect(view.groups.first.quantity, '۱.۷۵');
    expect(view.total.rials, BigInt.from(1143250000));
    expect(view.total.changeBp, 205);
    expect(view.groups.length, 2);
    expect(view.groups.map(view.shareBp), [8235, 1765]);
    expect(
      PortfolioController(fixture('partial')).total.usdCents,
      BigInt.from(140000),
    );
  });
  for (final state in ['populated', 'stale', 'partial', 'empty']) {
    testWidgets('S08 $state', (tester) async {
      tester.view.physicalSize = const Size(420, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final sync = _Sync();
      final data = fixture(state);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            portfolioSupportedProvider.overrideWithValue(true),
            cryptoSyncProvider.overrideWith((ref) async => sync),
            cryptoPortfolioProvider.overrideWith((ref) => Stream.value(data)),
            usdtRateProvider.overrideWith((ref) => 672500),
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(
                state == 'stale' ? CurrencyMode.toman : CurrencyMode.rial,
              ),
            ),
          ],
          child: receiptGoldenHome(home: const PortfolioPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('فقط خواندنی'), findsOneWidget);
      if (state == 'empty') {
        expect(find.text('افزودن آدرس عمومی جدید'), findsOneWidget);
      } else {
        expect(find.text('ETH'), findsOneWidget);
        expect(find.textContaining('۱.۷۵'), findsOneWidget);
        if (state == 'stale') {
          expect(find.textContaining('۱۵ دقیقه پیش'), findsOneWidget);
        }
        if (state == 'partial') expect(find.text('نامشخص'), findsWidgets);
      }
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/s08_$state.png'),
      );
      if (state != 'empty') {
        await tester.tap(find.text('تازه‌سازی'));
        await tester.pumpAndSettle();
        expect(sync.calls, [true, false]);
        if (state == 'populated') {
          tester.view.physicalSize = const Size(320, 680);
          await tester.pumpAndSettle();
          await tester.tap(find.text('ETH'));
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(ListTile),
            ),
            findsNWidgets(2),
          );
        }
      }
    }, tags: ['golden']);
  }
}
