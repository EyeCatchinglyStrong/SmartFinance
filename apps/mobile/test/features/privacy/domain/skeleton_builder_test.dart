import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/privacy/domain/skeleton_builder.dart';

void main() {
  group('SkeletonBuilder (018 T031)', () {
    test('matches every vector in shared testdata/skeleton-vectors.json with zero digit leaks', () {
      final file = File('../../testdata/skeleton-vectors.json');
      expect(file.existsSync(), isTrue, reason: 'shared vector file must exist');

      final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final vectors = (decoded['vectors'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(vectors.length, greaterThanOrEqualTo(80));

      final anyDigit = RegExp(r'\d');
      for (final v in vectors) {
        final id = v['id'] as String;
        final input = v['input'] as String;
        final expected = v['expected'] as String;

        final got = SkeletonBuilder.build(input);
        if (expected == 'drop') {
          expect(got, isNull, reason: 'vector $id should be dropped');
        } else {
          expect(got, equals(expected), reason: 'vector $id mismatch');
          expect(anyDigit.hasMatch(got!), isFalse, reason: 'vector $id leaked digits');
        }
      }
    });

    for (final (script, zero) in const [
      ('Persian', 0x06F0),
      ('Arabic', 0x0660),
    ]) {
      test('reads $script digits like ASCII ones', () {
        final file = File('../../testdata/skeleton-vectors.json');
        final decoded =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        for (final v in decoded['vectors'] as List<dynamic>) {
          final input = (v['input'] as String).replaceAllMapped(
            RegExp('[0-9]'),
            (m) => String.fromCharCode(zero + int.parse(m[0]!)),
          );
          final expected = v['expected'] == 'drop' ? null : v['expected'];
          expect(SkeletonBuilder.build(input), expected, reason: '${v['id']}');
        }
      });
    }

    test('drops a message with any other kind of number', () {
      for (final number in const ['２５０', '²', '½', '④']) {
        expect(SkeletonBuilder.build('برداشت $number ریال'), isNull, reason: number);
      }
    });
  });
}
