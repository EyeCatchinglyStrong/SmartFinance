import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../remote/core_api_client.dart';
import '../app_database.dart';
import '../balances.dart';
import 'crypto_repository.dart';

final cryptoSyncProvider = FutureProvider<CryptoSync>((ref) async {
  final api = ref.watch(coreApiClientProvider);
  return CryptoSync(await ref.watch(localDatabaseProvider.future), api);
});

final cryptoPortfolioProvider =
    StreamProvider<Map<CryptoWallet, List<CryptoAsset>>>((ref) async* {
      final db = await ref.watch(localDatabaseProvider.future);
      yield* CryptoRepository(db).watchPortfolio();
    });

class CryptoSync {
  CryptoSync(this._db, this._api);

  final AppDatabase _db;
  final CoreApiClient _api;
  Future<bool>? _running;

  Future<void> deleteWallet(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      final wallet =
          await (_db.select(_db.cryptoWallets)
                ..where((row) => row.id.equals(id) & row.deletedAt.isNull()))
              .getSingleOrNull();
      if (wallet == null) return;
      await (_db.update(
        _db.cryptoWallets,
      )..where((row) => row.id.equals(id))).write(
        CryptoWalletsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          version: Value(wallet.version + 1),
        ),
      );
      await (_db.delete(
        _db.cryptoAssets,
      )..where((row) => row.walletId.equals(id))).go();
    });
  }

  Future<bool> refresh() => _running ??= _refresh().whenComplete(() {
    _running = null;
  });

  Future<bool> _refresh() async {
    final wallets =
        await (_db.select(_db.cryptoWallets)
              ..where((row) => row.deletedAt.isNull())
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get();
    var complete = true;
    final repository = CryptoRepository(_db);
    for (var start = 0; start < wallets.length; start += 20) {
      final batch = wallets.skip(start).take(20).toList();
      try {
        final response = await _api.getCryptoBalances([
          for (final wallet in batch)
            CryptoWalletRefDto(
              chain: wallet.chain,
              network: wallet.network,
              address: wallet.address,
            ),
        ]);
        final indexed = {for (final item in response.results) item.index: item};
        final symbols = {
          for (final result in response.results)
            if (result.status == 'ok')
              for (final asset in result.assets) asset.symbol,
        }.toList()..sort();
        final prices = <String, CryptoPriceDto>{};
        var priceStale = false;
        int? pricedAt;
        for (var offset = 0; offset < symbols.length; offset += 20) {
          try {
            final quote = await _api.getCryptoPrices(
              symbols.skip(offset).take(20).toList(),
            );
            for (final price in quote.prices) {
              prices[price.symbol] = price;
            }
            priceStale = priceStale || quote.isStale || quote.cacheStaleHeader;
            pricedAt = quote.pricedAt.millisecondsSinceEpoch;
          } on DioException {
            complete = false;
            priceStale = true;
          }
        }
        for (final (index, wallet) in batch.indexed) {
          final balance = indexed[index];
          if (balance == null || balance.status != 'ok') {
            complete = false;
            await _markStale(wallet.id);
            continue;
          }
          final old = await (_db.select(
            _db.cryptoAssets,
          )..where((row) => row.walletId.equals(wallet.id))).get();
          final cached = {
            for (final asset in old)
              (asset.symbol, asset.contractAddress): asset,
          };
          final assets = <CryptoAssetsCompanion>[];
          for (final holding in balance.assets) {
            final price = prices[holding.symbol];
            final prior = cached[(holding.symbol, holding.contractAddress)];
            final stale =
                response.cacheStaleHeader ||
                balance.isStale ||
                priceStale ||
                price == null;
            if (stale) complete = false;
            assets.add(
              CryptoAssetsCompanion(
                id: Value(
                  '${wallet.id}:${holding.symbol}:${holding.contractAddress ?? 'native'}',
                ),
                symbol: Value(holding.symbol),
                contractAddress: Value(holding.contractAddress),
                balanceRaw: Value(holding.balanceRaw),
                decimals: Value(holding.decimals),
                priceIrrMinor: Value(price?.irrMinor ?? prior?.priceIrrMinor),
                priceUsdCents: Value(price?.usdCents ?? prior?.priceUsdCents),
                change24hBp: Value(price?.change24hBp ?? prior?.change24hBp),
                pricedAt: Value(price == null ? prior?.pricedAt : pricedAt),
                isStale: Value(stale ? 1 : 0),
              ),
            );
          }
          await repository.replaceAssets(wallet.id, assets);
        }
      } on DioException {
        complete = false;
        for (final wallet in batch) {
          await _markStale(wallet.id);
        }
      }
    }
    return complete;
  }

  Future<void> _markStale(String walletId) async {
    await (_db.update(_db.cryptoAssets)
          ..where((row) => row.walletId.equals(walletId)))
        .write(const CryptoAssetsCompanion(isStale: Value(1)));
  }
}
