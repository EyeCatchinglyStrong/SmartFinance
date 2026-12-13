/// Deterministic integer split allocator (013 T018, INV-7).
///
/// Exact Dart mirror of Go `services/core/internal/kernel/money.Allocate`:
/// uses `BigInt` largest-remainder allocation with deterministic index tie-breaking
/// so `sum(parts) == totalMinor` for every valid input without floating-point math.
class SplitAllocator {
  const SplitAllocator._();

  /// Allocates [totalMinor] (in Rials minor units) across [weights].
  ///
  /// Throws [ArgumentError] if [weights] is empty, contains a negative weight,
  /// or sums to zero.
  static List<int> allocate(int totalMinor, List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'must not be empty');
    }

    var totalWeight = BigInt.zero;
    for (final w in weights) {
      if (w < 0) {
        throw ArgumentError.value(weights, 'weights', 'weights must be >= 0');
      }
      totalWeight += BigInt.from(w);
    }
    if (totalWeight <= BigInt.zero) {
      throw ArgumentError.value(weights, 'weights', 'sum of weights must be > 0');
    }

    final isNegative = totalMinor < 0;
    final absAmount = BigInt.from(totalMinor).abs();

    final results = List<BigInt>.filled(weights.length, BigInt.zero);
    final remainders = <_RemainderEntry>[];
    var allocatedSum = BigInt.zero;

    for (var i = 0; i < weights.length; i++) {
      final prod = absAmount * BigInt.from(weights[i]);
      final share = prod ~/ totalWeight;
      final rem = prod % totalWeight;
      results[i] = share;
      allocatedSum += share;
      remainders.add(_RemainderEntry(i, rem));
    }

    final unassigned = (absAmount - allocatedSum).toInt();

    remainders.sort((a, b) {
      final cmp = b.remainder.compareTo(a.remainder);
      if (cmp != 0) return cmp;
      return a.index.compareTo(b.index);
    });

    for (var i = 0; i < unassigned; i++) {
      results[remainders[i].index] += BigInt.one;
    }

    return List<int>.generate(results.length, (i) {
      final v = isNegative ? -results[i] : results[i];
      return v.toInt();
    });
  }

  /// Convenience helper for equal splits across [memberCount] participants.
  static List<int> allocateEqual(int totalMinor, int memberCount) {
    if (memberCount <= 0) {
      throw ArgumentError.value(memberCount, 'memberCount', 'must be > 0');
    }
    return allocate(totalMinor, List<int>.filled(memberCount, 1));
  }
}

class _RemainderEntry {
  const _RemainderEntry(this.index, this.remainder);
  final int index;
  final BigInt remainder;
}
