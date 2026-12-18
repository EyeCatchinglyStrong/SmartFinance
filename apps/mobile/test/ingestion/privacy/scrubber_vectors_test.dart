import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/privacy/merchant_key.dart';
import 'package:smartfinance/ingestion/privacy/scrubber.dart';

Map<String, dynamic> _load(String name) {
  final file = File('../../testdata/$name');
  expect(file.existsSync(), isTrue, reason: '$name must exist');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  group('SmsScrubber shared vectors', () {
    final data = _load('scrubber-vectors.json');
    final cases = (data['cases'] as List<dynamic>).cast<Map<String, dynamic>>();

    test('file has at least 40 cases', () {
      expect(cases.length, greaterThanOrEqualTo(40));
    });

    for (final c in cases) {
      test(c['id'] as String, () {
        final options = (c['options'] as Map<String, dynamic>?) ?? const {};
        final markers = ((options['name_markers'] as List<dynamic>?) ?? const [])
            .cast<String>();
        final scrubber = SmsScrubber(nameMarkers: markers);
        final actual = scrubber.scrub(
          c['input'] as String,
          counterparty: options['counterparty'] as String?,
        );
        expect(actual, equals(c['expected'] as String));
      });
    }

    test('scrubbed output never contains a vector card, IBAN or mobile', () {
      final scrubber = SmsScrubber(
        nameMarkers: const ['به نام', 'از طرف', 'انتقال به'],
      );
      final leaks = RegExp(r'IR[0-9]{24}|(?<![0-9])09[0-9]{9}(?![0-9])');
      for (final c in cases.where((c) => c['category'] != 'kept')) {
        final out = scrubber.scrub(c['input'] as String);
        expect(leaks.hasMatch(out), isFalse, reason: c['id'] as String);
      }
    });
  });

  group('merchantKey shared vectors', () {
    final data = _load('merchant-key-vectors.json');
    final cases = (data['cases'] as List<dynamic>).cast<Map<String, dynamic>>();

    test('file has at least 30 cases', () {
      expect(cases.length, greaterThanOrEqualTo(30));
    });

    for (final c in cases) {
      test(c['id'] as String, () {
        expect(merchantKey(c['input'] as String), equals(c['expected']));
      });
    }

    test('is idempotent on every vector', () {
      for (final c in cases) {
        final once = merchantKey(c['input'] as String);
        expect(merchantKey(once), equals(once), reason: c['id'] as String);
      }
    });
  });
}
