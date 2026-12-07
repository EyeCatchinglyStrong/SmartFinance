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

  static List<int> equalAmounts(int totalMinor, int count) {
    if (count < 2 || totalMinor < count) {
      throw ArgumentError(
        'An equal split requires at least two positive shares.',
      );
    }
    final share = totalMinor ~/ count;
    final remainder = totalMinor % count;
    return List.generate(count, (index) => share + (index < remainder ? 1 : 0));
  }
}
