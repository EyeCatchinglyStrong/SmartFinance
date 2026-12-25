import 'dart:async';

import 'package:flutter/widgets.dart' show WidgetsBinding, AppLifecycleState;
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../remote/core_api_client.dart';
import '../app_database.dart';
import '../balances.dart';
import 'crypto_repository.dart';

// The proxy returns the reference rate even when USDT is not held.
final usdtRateProvider = StateProvider<int?>((ref) => null);

final cryptoSyncProvider = FutureProvider<CryptoSync>((ref) async {
  final api = ref.watch(coreApiClientProvider);
  final rate = ref.read(usdtRateProvider.notifier);
  return CryptoSync(
    await ref.watch(localDatabaseProvider.future),
    api,
    onRate: (value) => rate.state = value,
  );
});

final cryptoPortfolioProvider =
    StreamProvider<Map<CryptoWallet, List<CryptoAsset>>>((ref) async* {
      final db = await ref.watch(localDatabaseProvider.future);
      yield* CryptoRepository(db).watchPortfolio();
    });

const _freshMs = 5 * 60 * 1000;

bool _expired(int? stamp, int now) => stamp == null || now - stamp > _freshMs;

typedef CryptoTotal = ({int? irrMinor, int? usdCents, bool isStale});

final cryptoTotalProvider = Provider<AsyncValue<CryptoTotal>>((ref) {
  return ref.watch(cryptoPortfolioProvider).whenData((portfolio) {
    final now = DateTime.now().millisecondsSinceEpoch;
    var irr = BigInt.zero;
    var usd = BigInt.zero;
    var incomplete = false;
    var stale = false;
    int? oldest;
    void observe(int? stamp) {
      if (_expired(stamp, now)) {
        stale = true;
      } else if (oldest == null || stamp! < oldest!) {
        oldest = stamp;
      }
    }

    for (final entry in portfolio.entries) {
      observe(entry.key.lastSyncedAt);
      if (entry.key.lastSyncedAt == null) incomplete = true;
      for (final asset in entry.value) {
        observe(asset.pricedAt);
        if (asset.isStale == 1) stale = true;
        if (asset.valueOverflow == 1 ||
            asset.valueIrrMinor == null ||
            asset.valueUsdCents == null) {
          incomplete = true;
          continue;
        }
        irr += BigInt.from(asset.valueIrrMinor!);
        usd += BigInt.from(asset.valueUsdCents!);
      }
    }
    if (!stale && oldest != null) {
      final expiry = Timer(
        Duration(milliseconds: oldest! + _freshMs + 1 - now),
        ref.invalidateSelf,
      );
      ref.onDispose(expiry.cancel);
    }
    return (
      irrMinor: incomplete || !irr.isValidInt ? null : irr.toInt(),
      usdCents: incomplete || !usd.isValidInt ? null : usd.toInt(),
      isStale: stale || incomplete,
    );
  });
});

// Only current dashboard/portfolio routes subscribe. Share one timer across both.
final visibleCryptoRefreshProvider = Provider.autoDispose<void>((ref) {
  final sync = ref.watch(cryptoSyncProvider).asData?.value;
  if (sync == null) return;
  final timer = Timer.periodic(const Duration(minutes: 30), (_) async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    try {
      await sync.refresh(ifNeeded: true);
    } catch (_) {
      // Keep the persisted snapshot available until the next retry.
    }
  });
  ref.onDispose(timer.cancel);
});

class CryptoSync {
  CryptoSync(this._db, this._api, {this.onRate});

  final void Function(int)? onRate;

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

  Future<bool> refresh({bool ifNeeded = false}) =>
      _running ??= _refresh(ifNeeded).whenComplete(() {
        _running = null;
      });

  Future<bool> _refresh(bool ifNeeded) async {
    final wallets =
        await (_db.select(_db.cryptoWallets)
              ..where((row) => row.deletedAt.isNull())
              ..orderBy([(row) => OrderingTerm.asc(row.id)]))
            .get();
    if (ifNeeded) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!wallets.any((w) => _expired(w.lastSyncedAt, now))) {
        final assets = await _db.select(_db.cryptoAssets).get();
        if (!assets.any((a) => a.isStale == 1 || _expired(a.pricedAt, now))) {
          return true;
        }
      }
    }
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
        final quotes = <String, CryptoPricesResponse>{};
        for (var offset = 0; offset < symbols.length; offset += 20) {
          try {
            final quote = await _api.getCryptoPrices(
              symbols.skip(offset).take(20).toList(),
            );
            onRate?.call(quote.usdtIrrMinor);
            for (final price in quote.prices) {
              prices[price.symbol] = price;
              quotes[price.symbol] = quote;
            }
          } on DioException {
            complete = false;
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
            final quote = quotes[holding.symbol];
            final pricedAt = quote?.pricedAt.millisecondsSinceEpoch;
            final now = DateTime.now().millisecondsSinceEpoch;
            final stale =
                response.cacheStaleHeader ||
                balance.isStale ||
                (balance.fetchedAt != null &&
                    _expired(balance.fetchedAt!.millisecondsSinceEpoch, now)) ||
                quote == null ||
                quote.isStale ||
                quote.cacheStaleHeader ||
                _expired(pricedAt, now) ||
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
          await repository.replaceAssets(
            wallet.id,
            assets,
            fetchedAt: balance.fetchedAt?.millisecondsSinceEpoch,
          );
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
