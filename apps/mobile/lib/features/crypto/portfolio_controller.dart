import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/crypto_quantity.dart';
import '../../data/local/app_database.dart';
import 'valuation.dart';

final portfolioSupportedProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

typedef Holding = ({CryptoWallet wallet, CryptoAsset asset});

PortfolioValuation _value(Iterable<Holding> holdings) => aggregateValuation(
  holdings.map((item) {
    final a = item.asset;
    final missing =
        a.valueOverflow == 1 ||
        a.valueIrrMinor == null ||
        a.valueUsdCents == null;
    return ValuedHolding(
      symbol: a.symbol,
      rials: missing ? null : a.valueIrrMinor,
      usdCents: missing ? null : a.valueUsdCents,
      changeBp: a.change24hBp,
      overflow: a.valueOverflow == 1,
    );
  }),
);

class SymbolGroup {
  SymbolGroup(this.symbol, this.holdings);
  final String symbol;
  final List<Holding> holdings;
  late final value = _value(holdings);

  // The same token can have different precision on each network.
  String get quantity {
    final scale = holdings.map((item) => item.asset.decimals).reduce(math.max);
    var raw = BigInt.zero;
    for (final item in holdings) {
      raw +=
          BigInt.parse(item.asset.balanceRaw) *
          BigInt.from(10).pow(scale - item.asset.decimals);
    }
    return formatCryptoQuantity(raw.toString(), scale);
  }
}

class PortfolioController {
  PortfolioController(this.portfolio) {
    final grouped = <String, List<Holding>>{};
    for (final entry in portfolio.entries) {
      _observe(entry.key.lastSyncedAt);
      for (final asset in entry.value) {
        _observe(asset.pricedAt);
        (grouped[asset.symbol] ??= []).add((wallet: entry.key, asset: asset));
      }
    }
    groups = [
      for (final entry in grouped.entries) SymbolGroup(entry.key, entry.value),
    ]..sort((a, b) => b.value.rials.compareTo(a.value.rials));
    total = _value(grouped.values.expand((items) => items));
    // Use cumulative boundaries so all labels and slices add up to 100%.
    if (total.rials > BigInt.zero) {
      var running = BigInt.zero;
      var previous = 0;
      for (final group in groups) {
        running += group.value.rials;
        final boundary = (running * BigInt.from(10000) ~/ total.rials).toInt();
        _shares[group] = boundary - previous;
        previous = boundary;
      }
    }
  }

  final Map<CryptoWallet, List<CryptoAsset>> portfolio;
  late final List<SymbolGroup> groups;
  late final PortfolioValuation total;
  bool get partial =>
      total.incomplete || portfolio.keys.any((w) => w.lastSyncedAt == null);
  int? oldest;
  void _observe(int? time) {
    if (time != null && (oldest == null || time < oldest!)) oldest = time;
  }

  final _shares = <SymbolGroup, int>{};
  int shareBp(SymbolGroup group) => _shares[group] ?? 0;
}
