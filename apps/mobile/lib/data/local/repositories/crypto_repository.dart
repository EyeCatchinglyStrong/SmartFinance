import 'package:drift/drift.dart';

import '../app_database.dart';

class CryptoRepository {
  CryptoRepository(this._db);

  final AppDatabase _db;
  static final _maxInt64 = (BigInt.one << 63) - BigInt.one;

  Future<void> addWallet({
    required String id,
    required String chain,
    required String network,
    required String address,
    required String label,
    String? addressFormat,
  }) async {
    final trimmed = address.trim();
    final normalized = switch (chain) {
      'evm'
          when const {
                'ethereum',
                'arbitrum',
                'polygon',
                'bsc',
              }.contains(network) &&
              RegExp(r'^0x[0-9a-fA-F]{40}$').hasMatch(trimmed) =>
        trimmed.toLowerCase(),
      'tron'
          when network == 'tron' &&
              RegExp(r'^T[1-9A-HJ-NP-Za-km-z]{33}$').hasMatch(trimmed) =>
        trimmed,
      'bitcoin'
          when network == 'bitcoin' &&
              RegExp(r'^[13][1-9A-HJ-NP-Za-km-z]{25,34}$').hasMatch(trimmed) =>
        trimmed,
      'bitcoin'
          when network == 'bitcoin' &&
              (trimmed == trimmed.toLowerCase() ||
                  trimmed == trimmed.toUpperCase()) &&
              RegExp(
                r'^bc1[023456789acdefghjklmnpqrstuvwxyz]{11,87}$',
              ).hasMatch(trimmed.toLowerCase()) =>
        trimmed.toLowerCase(),
      _ => throw ArgumentError(
        'Expected a public address for the selected network.',
      ),
    };
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db
        .into(_db.cryptoWallets)
        .insert(
          CryptoWalletsCompanion.insert(
            id: id,
            chain: chain,
            network: network,
            address: normalized,
            label: label,
            addressFormat: Value(addressFormat),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> replaceAssets(
    String walletId,
    List<CryptoAssetsCompanion> assets,
  ) {
    return _db.transaction(() async {
      final wallet =
          await (_db.select(_db.cryptoWallets)..where(
                (row) => row.id.equals(walletId) & row.deletedAt.isNull(),
              ))
              .getSingle();
      final now = DateTime.now().millisecondsSinceEpoch;
      final rows = assets.map((asset) => _price(asset, walletId, now)).toList();
      await (_db.delete(
        _db.cryptoAssets,
      )..where((row) => row.walletId.equals(walletId))).go();
      await _db.batch((batch) => batch.insertAll(_db.cryptoAssets, rows));
      await (_db.update(
        _db.cryptoWallets,
      )..where((row) => row.id.equals(walletId))).write(
        CryptoWalletsCompanion(
          lastSyncedAt: Value(now),
          updatedAt: Value(now),
          version: Value(wallet.version + 1),
        ),
      );
    });
  }

  CryptoAssetsCompanion _price(
    CryptoAssetsCompanion asset,
    String walletId,
    int now,
  ) {
    final raw = asset.balanceRaw.value;
    final decimals = asset.decimals.value;
    if (!RegExp(r'^[0-9]+$').hasMatch(raw) || decimals < 0 || decimals > 255) {
      throw ArgumentError('Invalid balance or decimals.');
    }
    final balance = BigInt.parse(raw);
    final divisor = BigInt.from(10).pow(decimals);

    BigInt? valueAt(int? price) {
      if (price == null) return null;
      if (price < 0) throw ArgumentError('Asset price must be nonnegative.');
      return balance * BigInt.from(price) ~/ divisor;
    }

    final irr = valueAt(asset.priceIrrMinor.value);
    final usd = valueAt(asset.priceUsdCents.value);
    final irrOverflow = irr != null && irr > _maxInt64;
    final usdOverflow = usd != null && usd > _maxInt64;
    return asset.copyWith(
      walletId: Value(walletId),
      updatedAt: Value(now),
      valueIrrMinor: Value(irrOverflow ? null : irr?.toInt()),
      valueUsdCents: Value(usdOverflow ? null : usd?.toInt()),
      valueOverflow: Value(irrOverflow || usdOverflow ? 1 : 0),
    );
  }

  Stream<Map<CryptoWallet, List<CryptoAsset>>> watchPortfolio() {
    final wallets = _db.cryptoWallets;
    final assets = _db.cryptoAssets;
    return (_db.select(wallets).join([
            leftOuterJoin(assets, assets.walletId.equalsExp(wallets.id)),
          ])
          ..where(wallets.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.asc(wallets.createdAt),
            OrderingTerm.asc(wallets.id),
            OrderingTerm.asc(assets.symbol),
            OrderingTerm.asc(assets.id),
          ]))
        .watch()
        .map((rows) {
          final portfolio = <CryptoWallet, List<CryptoAsset>>{};
          for (final row in rows) {
            final holdings = portfolio.putIfAbsent(
              row.readTable(wallets),
              () => [],
            );
            final asset = row.readTableOrNull(assets);
            if (asset != null) holdings.add(asset);
          }
          return portfolio;
        });
  }
}
