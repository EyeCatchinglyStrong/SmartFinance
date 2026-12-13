import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/spaces/domain/split_allocator.dart';

void main() {
  group('SplitAllocator', () {
    test('matches every vector in shared testdata/split-allocation-vectors.json', () {
      final file = File('../../testdata/split-allocation-vectors.json');
      expect(file.existsSync(), isTrue, reason: 'shared vector file must exist');

      final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final vectors = (decoded['vectors'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(vectors.length, greaterThanOrEqualTo(60));

      for (final v in vectors) {
        final id = v['id'] as String;
        final totalMinor = (v['total_minor'] as num).toInt();
        final weights = (v['weights'] as List<dynamic>).map((e) => (e as num).toInt()).toList();
        final expected = (v['expected'] as List<dynamic>).map((e) => (e as num).toInt()).toList();

        final actual = SplitAllocator.allocate(totalMinor, weights);
        expect(actual, equals(expected), reason: 'vector $id failed');
        final sum = actual.fold<int>(0, (acc, x) => acc + x);
        expect(sum, equals(totalMinor), reason: 'vector $id sum mismatch');
      }
    });

    test('allocateEqual matches allocate with all-ones weights', () {
      expect(SplitAllocator.allocateEqual(100, 3), equals([34, 33, 33]));
      expect(SplitAllocator.allocateEqual(1, 3), equals([1, 0, 0]));
    });

    test('rejects invalid weights and counts', () {
      expect(() => SplitAllocator.allocate(100, []), throwsArgumentError);
      expect(() => SplitAllocator.allocate(100, [0, 0]), throwsArgumentError);
      expect(() => SplitAllocator.allocate(100, [1, -1]), throwsArgumentError);
      expect(() => SplitAllocator.allocateEqual(100, 0), throwsArgumentError);
    });
  });
}
