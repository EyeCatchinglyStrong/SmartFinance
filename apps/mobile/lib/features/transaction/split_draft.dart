import '../spaces/domain/split_allocator.dart';

/// Pure-integer split allocation and validation model for S05 (INV-7).
class SplitDraft {
  SplitDraft(this.totalMinor, Iterable<int> amounts)
    : amounts = List.unmodifiable(amounts);

  final int totalMinor;
  final List<int> amounts;

  BigInt get remainderMinor => amounts.fold(
    BigInt.from(totalMinor),
    (remaining, amount) => remaining - BigInt.from(amount),
  );

  bool get canSave =>
      amounts.isEmpty ||
      (amounts.length >= 2 &&
          amounts.every((amount) => amount > 0) &&
          remainderMinor == BigInt.zero);

  /// Allocates [totalMinor] across [weights] using largest-remainder integer math
  /// with ties broken to earlier rows (matching [SplitAllocator.allocate]).
  static List<int> allocate(int totalMinor, List<int> weights) =>
      SplitAllocator.allocate(totalMinor, weights);

  /// Splits [totalMinor] equally into [count] positive integer shares.
  static List<int> equalAmounts(int totalMinor, int count) {
    if (count < 2 || totalMinor < count) {
      throw ArgumentError(
        'An equal split requires at least two positive shares.',
      );
    }
    return SplitAllocator.allocateEqual(totalMinor, count);
  }
}
