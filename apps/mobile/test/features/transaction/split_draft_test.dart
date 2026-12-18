import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/transaction/split_draft.dart';

void main() {
  group('008/T011 SplitDraft allocation and validation (INV-7)', () {
    test('allocate matches every vector in testdata/split-allocation-vectors.json', () {
      final file = File('../../testdata/split-allocation-vectors.json');
      expect(file.existsSync(), isTrue);

      final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final vectors = (decoded['vectors'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(vectors.length, greaterThanOrEqualTo(60));

      for (final vector in vectors) {
        final id = vector['id'] as String;
        final totalMinor = vector['total_minor'] as int;
        final weights = (vector['weights'] as List<dynamic>).cast<int>();
        final expected = (vector['expected'] as List<dynamic>).cast<int>();

        final actual = SplitDraft.allocate(totalMinor, weights);
        expect(actual, equals(expected), reason: 'Vector $id failed');
        final sum = actual.fold<BigInt>(
          BigInt.zero,
          (acc, part) => acc + BigInt.from(part),
        );
        expect(
          sum,
          equals(BigInt.from(totalMinor)),
          reason: 'Vector $id sum mismatch',
        );
      }
    });

    test('equalAmounts uses largest-remainder with ties to earlier rows and handles int64 max', () {
      expect(SplitDraft.equalAmounts(100, 3), equals([34, 33, 33]));
      expect(SplitDraft.equalAmounts(1001, 3), equals([334, 334, 333]));
      expect(SplitDraft.equalAmounts(2840001, 2), equals([1420001, 1420000]));
      expect(
        SplitDraft.equalAmounts(9223372036854775807, 3),
        equals([3074457345618258603, 3074457345618258602, 3074457345618258602]),
      );
    });

    test('rejects invalid weights, counts, and negative/insufficient totals', () {
      expect(() => SplitDraft.allocate(100, const []), throwsArgumentError);
      expect(() => SplitDraft.allocate(100, const [0, 0]), throwsArgumentError);
      expect(() => SplitDraft.allocate(100, const [1, -1]), throwsArgumentError);
      expect(() => SplitDraft.equalAmounts(100, 1), throwsArgumentError);
      expect(() => SplitDraft.equalAmounts(100, 0), throwsArgumentError);
      expect(() => SplitDraft.equalAmounts(1, 2), throwsArgumentError);
      expect(() => SplitDraft.equalAmounts(-10, 2), throwsArgumentError);
    });

    test('remainderMinor and canSave enforce >=2 positive rows summing to totalMinor', () {
      // Empty splits (single-category mode) can save.
      final empty = SplitDraft(480000, const []);
      expect(empty.remainderMinor, BigInt.from(480000));
      expect(empty.canSave, isTrue);

      // Single split row cannot save even when matching totalMinor.
      final single = SplitDraft(480000, const [480000]);
      expect(single.remainderMinor, BigInt.zero);
      expect(single.canSave, isFalse);

      // Zero or negative row cannot save even when remainderMinor is zero.
      final withZero = SplitDraft(480000, const [480000, 0]);
      expect(withZero.remainderMinor, BigInt.zero);
      expect(withZero.canSave, isFalse);

      final withNegative = SplitDraft(480000, const [490000, -10000]);
      expect(withNegative.remainderMinor, BigInt.zero);
      expect(withNegative.canSave, isFalse);

      // Under-allocated or over-allocated cannot save.
      final under = SplitDraft(480000, const [300000, 160000]);
      expect(under.remainderMinor, BigInt.from(20000));
      expect(under.canSave, isFalse);

      final over = SplitDraft(480000, const [320000, 200000]);
      expect(over.remainderMinor, BigInt.from(-40000));
      expect(over.canSave, isFalse);

      // Balanced >=2 positive rows can save.
      final balanced = SplitDraft(480000, const [320000, 160000]);
      expect(balanced.remainderMinor, BigInt.zero);
      expect(balanced.canSave, isTrue);
    });
  });
}
