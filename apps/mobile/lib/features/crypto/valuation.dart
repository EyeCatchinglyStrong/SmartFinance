class ValuedHolding {
  const ValuedHolding({
    required this.symbol,
    required this.rials,
    required this.usdCents,
    required this.changeBp,
    this.overflow = false,
  });

  final String symbol;
  final int? rials;
  final int? usdCents;
  final int? changeBp;
  final bool overflow;
}

class PortfolioValuation {
  const PortfolioValuation({
    required this.rials,
    required this.usdCents,
    required this.rialsBySymbol,
    required this.changeBp,
    required this.hasQuote,
    required this.incomplete,
  });

  final BigInt rials;
  final BigInt usdCents;
  final Map<String, BigInt> rialsBySymbol;
  final int? changeBp;
  final bool hasQuote;
  final bool incomplete;
}

PortfolioValuation aggregateValuation(Iterable<ValuedHolding> holdings) {
  final bySymbol = <String, BigInt>{};
  var rials = BigInt.zero;
  var usd = BigInt.zero;
  var weightedChange = BigInt.zero;
  var weight = BigInt.zero;
  var hasQuote = false;
  var incomplete = false;
  for (final asset in holdings) {
    if (asset.overflow || asset.rials == null || asset.usdCents == null)
      incomplete = true;
    final quote = asset.rials;
    usd += BigInt.from(asset.usdCents ?? 0);
    if (quote == null) continue;
    hasQuote = true;
    final value = BigInt.from(quote);
    rials += value;
    bySymbol.update(
      asset.symbol,
      (current) => current + value,
      ifAbsent: () => value,
    );
    final change = asset.changeBp;
    if (change != null) {
      weightedChange += value * BigInt.from(change);
      weight += value;
    }
  }
  return PortfolioValuation(
    rials: rials,
    usdCents: usd,
    rialsBySymbol: Map.unmodifiable(bySymbol),
    changeBp: weight == BigInt.zero ? null : (weightedChange ~/ weight).toInt(),
    hasQuote: hasQuote,
    incomplete: incomplete,
  );
}
