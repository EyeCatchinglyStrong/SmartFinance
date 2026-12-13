import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/budget/domain/budget_math.dart';

void main() {
  group('BudgetMath', () {
    test('computes stable progress, remaining, and daily allowance', () {
      final p = BudgetMath.compute(
        spentMinor: 2500000,
        limitMinor: 10000000,
        daysLeftInclusive: 15,
      );
      expect(p.percentBp, equals(2500));
      expect(p.status, equals(BudgetStatus.stable));
      expect(p.remainingMinor, equals(7500000));
      expect(p.overMinor, equals(0));
      expect(p.dailyAllowanceMinor, equals(500000));
    });

    test('triggers warning at exactly 80% (8000 bp) and stays warning below 100%', () {
      final at80 = BudgetMath.compute(
        spentMinor: 800000,
        limitMinor: 1000000,
        daysLeftInclusive: 5,
      );
      expect(at80.percentBp, equals(8000));
      expect(at80.status, equals(BudgetStatus.warning));
      expect(at80.remainingMinor, equals(200000));
      expect(at80.dailyAllowanceMinor, equals(40000));

      final justUnder100 = BudgetMath.compute(
        spentMinor: 999999,
        limitMinor: 1000000,
        daysLeftInclusive: 1,
      );
      expect(justUnder100.percentBp, equals(9999));
      expect(justUnder100.status, equals(BudgetStatus.warning));
    });

    test('triggers over at 100% and above with zero remaining and daily allowance', () {
      final at100 = BudgetMath.compute(
        spentMinor: 1000000,
        limitMinor: 1000000,
        daysLeftInclusive: 10,
      );
      expect(at100.percentBp, equals(10000));
      expect(at100.status, equals(BudgetStatus.over));
      expect(at100.remainingMinor, equals(0));
      expect(at100.overMinor, equals(0));
      expect(at100.dailyAllowanceMinor, equals(0));

      final over = BudgetMath.compute(
        spentMinor: 1350000,
        limitMinor: 1000000,
        daysLeftInclusive: 10,
      );
      expect(over.percentBp, equals(13500));
      expect(over.status, equals(BudgetStatus.over));
      expect(over.remainingMinor, equals(0));
      expect(over.overMinor, equals(350000));
      expect(over.dailyAllowanceMinor, equals(0));
    });

    test('handles large int64 Rial values without overflow', () {
      const limit = 1000000000000000; // 10^15 Rials
      const spent = 850000000000000;
      final p = BudgetMath.compute(
        spentMinor: spent,
        limitMinor: limit,
        daysLeftInclusive: 30,
      );
      expect(p.percentBp, equals(8500));
      expect(p.status, equals(BudgetStatus.warning));
      expect(p.remainingMinor, equals(150000000000000));
    });

    test('rejects non-positive limit or negative spent', () {
      expect(
        () => BudgetMath.compute(spentMinor: 0, limitMinor: 0, daysLeftInclusive: 10),
        throwsArgumentError,
      );
      expect(
        () => BudgetMath.compute(spentMinor: -1, limitMinor: 1000, daysLeftInclusive: 10),
        throwsArgumentError,
      );
    });
  });
}
