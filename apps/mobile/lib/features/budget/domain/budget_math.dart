/// Pure integer budget progress calculations (012 T005, INV-7).
///
/// All monetary inputs/outputs are `int` Rials minor units; percentages are
/// expressed in integer basis points (`10000 == 100.00%`) using `BigInt`
/// intermediates to prevent overflow and avoid floating-point arithmetic.
enum BudgetStatus {
  /// Under 80% of the monthly limit (`percentBp < 8000`).
  stable,

  /// Between 80% (inclusive) and 100% (exclusive) of the limit (`8000 <= percentBp < 10000`).
  warning,

  /// At or above 100% of the monthly limit (`percentBp >= 10000`).
  over,
}

class BudgetProgress {
  const BudgetProgress({
    required this.spentMinor,
    required this.limitMinor,
    required this.percentBp,
    required this.status,
    required this.remainingMinor,
    required this.overMinor,
    required this.dailyAllowanceMinor,
  });

  final int spentMinor;
  final int limitMinor;

  /// Spent / limit in integer basis points (`0..∞`, rounded down via integer division).
  final int percentBp;
  final BudgetStatus status;

  /// Remaining budget in minor units (`0` when at or over limit).
  final int remainingMinor;

  /// Amount over budget in minor units (`0` when under or equal to limit).
  final int overMinor;

  /// Even daily spending allowance across [daysLeftInclusive] (`0` when over limit or daysLeft <= 0).
  final int dailyAllowanceMinor;
}

class BudgetMath {
  const BudgetMath._();

  static const int warningThresholdBp = 8000;
  static const int overThresholdBp = 10000;

  /// Computes exact integer budget progress metrics.
  ///
  /// Throws [ArgumentError] if [limitMinor] <= 0 or [spentMinor] < 0.
  static BudgetProgress compute({
    required int spentMinor,
    required int limitMinor,
    required int daysLeftInclusive,
  }) {
    if (limitMinor <= 0) {
      throw ArgumentError.value(limitMinor, 'limitMinor', 'must be > 0');
    }
    if (spentMinor < 0) {
      throw ArgumentError.value(spentMinor, 'spentMinor', 'must be >= 0');
    }

    final percentBp = ((BigInt.from(spentMinor) * BigInt.from(10000)) ~/ BigInt.from(limitMinor)).toInt();

    final BudgetStatus status;
    if (percentBp >= overThresholdBp) {
      status = BudgetStatus.over;
    } else if (percentBp >= warningThresholdBp) {
      status = BudgetStatus.warning;
    } else {
      status = BudgetStatus.stable;
    }

    final diff = limitMinor - spentMinor;
    final remainingMinor = diff > 0 ? diff : 0;
    final overMinor = diff < 0 ? -diff : 0;
    final dailyAllowanceMinor =
        (remainingMinor > 0 && daysLeftInclusive > 0) ? remainingMinor ~/ daysLeftInclusive : 0;

    return BudgetProgress(
      spentMinor: spentMinor,
      limitMinor: limitMinor,
      percentBp: percentBp,
      status: status,
      remainingMinor: remainingMinor,
      overMinor: overMinor,
      dailyAllowanceMinor: dailyAllowanceMinor,
    );
  }
}
