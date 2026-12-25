import 'dart:ui' show AppLifecycleState;

import 'package:smartfinance/data/local/repositories/crypto_repository.dart';
import 'package:drift/drift.dart' show MigrationStrategy;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/crypto_sync.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

class _CountingSync extends Fake implements CryptoSync {
  final calls = <bool>[];
  @override
  Future<bool> refresh({bool ifNeeded = false}) async {
    calls.add(ifNeeded);
    return true;
  }
}

class _Database extends AppDatabase {
  _Database() : super(NativeDatabase.memory());
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createTable(cryptoWallets);
      await m.createTable(cryptoAssets);
    },
  );
}

class _Api extends Fake implements CoreApiClient {
  final batches = <int>[];
  final symbols = <List<String>>[];
  bool unavailable = false;
  bool missingPrice = false;
  DateTime timestamp = DateTime.now();

  @override
  Future<CryptoBalancesResponse> getCryptoBalances(
    List<CryptoWalletRefDto> wallets,
  ) async {
    batches.add(wallets.length);
    return CryptoBalancesResponse(
      results: [
        for (var i = 0; i < wallets.length; i++)
          CryptoWalletBalanceDto(
            index: i,
            status: unavailable ? 'unavailable' : 'ok',
            isStale: false,
            fetchedAt: timestamp,
            assets: const [
              CryptoAssetDto(symbol: 'BTC', balanceRaw: '125', decimals: 2),
            ],
          ),
      ],
    );
  }

  @override
  Future<CryptoPricesResponse> getCryptoPrices(List<String> requested) async {
    symbols.add(requested);
    return CryptoPricesResponse(
      usdtIrrMinor: 1000,
      isStale: false,
      pricedAt: timestamp,
      prices: missingPrice
          ? []
          : const [
              CryptoPriceDto(
                symbol: 'BTC',
                usdCents: 11,
                irrMinor: 101,
                change24hBp: -42,
              ),
            ],
    );
  }
}

void main() {
  testWidgets('refresh timer stops when the last screen unsubscribes', (
    tester,
  ) async {
    final counter = _CountingSync();
    final container = ProviderContainer(
      overrides: [cryptoSyncProvider.overrideWith((ref) async => counter)],
    );
    addTearDown(container.dispose);
    await container.read(cryptoSyncProvider.future);
    final subscription = container.listen(
      visibleCryptoRefreshProvider,
      (_, _) {},
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(minutes: 29));
    expect(counter.calls, isEmpty);
    await tester.pump(const Duration(minutes: 1));
    expect(counter.calls, [true]);
    subscription.close();
    await tester.pump();
    await tester.pump(const Duration(minutes: 30));
    expect(counter.calls, [true]);
  });
  group('local sync', () {
    late AppDatabase db;
    late _Api api;
    late CryptoSync sync;
    setUp(() async {
      db = _Database();
      addTearDown(db.close);
      api = _Api();
      sync = CryptoSync(db, api);
      for (var i = 0; i < 21; i++) {
        await db
            .into(db.cryptoWallets)
            .insert(
              CryptoWalletsCompanion.insert(
                id: 'w$i',
                chain: 'bitcoin',
                network: 'bitcoin',
                address: 'synthetic-$i',
                label: 'test',
                createdAt: 1,
                updatedAt: 1,
              ),
            );
      }
    });

    test(
      'coalesces requests, batches active wallets and prices only held symbols',
      () async {
        final first = sync.refresh();
        expect(sync.refresh(), same(first));
        expect(await first, isTrue);
        expect(api.batches, [20, 1]);
        expect(api.symbols, [
          ['BTC'],
          ['BTC'],
        ]);
        final assets = await db.select(db.cryptoAssets).get();
        expect(assets, hasLength(21));
        expect(assets.first.valueIrrMinor, 126);
        expect(assets.first.valueUsdCents, 13);
        expect(assets.first.change24hBp, -42);
        api.unavailable = true;
        expect(await sync.refresh(), isFalse);
        expect(api.symbols, hasLength(2));
        final retained = await db.select(db.cryptoAssets).get();
        expect(retained.first.valueIrrMinor, 126);
        expect(retained.first.isStale, 1);
      },
    );

    test('old quotes are stale and on-open refresh retries them', () async {
      api.timestamp = DateTime.now().subtract(const Duration(minutes: 6));
      expect(await sync.refresh(), isFalse);
      api.timestamp = DateTime.now();
      expect(await sync.refresh(ifNeeded: true), isTrue);
      expect(await sync.refresh(ifNeeded: true), isTrue);
      expect(api.batches, [20, 1, 20, 1]);
    });

    test(
      'totals exclude deleted wallets and retain missing quotes as stale',
      () async {
        await sync.deleteWallet('w0');
        await sync.refresh();
        api.missingPrice = true;
        expect(await sync.refresh(), isFalse);
        final portfolio = await CryptoRepository(db).watchPortfolio().first;
        final container = ProviderContainer(
          overrides: [
            cryptoPortfolioProvider.overrideWith(
              (ref) => Stream.value(portfolio),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(cryptoPortfolioProvider.future);
        final total = container.read(cryptoTotalProvider).requireValue;
        expect(total.irrMinor, 2520);
        expect(total.usdCents, 260);
        expect(total.isStale, isTrue);
      },
    );
  });
}
