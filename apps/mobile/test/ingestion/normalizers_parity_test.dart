import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/parse/normalizers.dart';
import 'package:smartfinance/ingestion/parse/template_engine.dart';

void main() {
  final raw = File('../../testdata/catalog-normalizer-vectors.json')
      .readAsStringSync();
  final vectors = jsonDecode(raw) as Map<String, dynamic>;

  group('jalali_date parity', () {
    for (final item
        in (vectors['jalali_date'] as List).cast<Map<String, dynamic>>()) {
      test(item['name'] as String, () {
        final input = item['input'] as String;
        if (item['want_error'] == true) {
          expect(
            () => normalizeJalaliDate(input),
            throwsA(isA<FormatException>()),
          );
        } else {
          expect(normalizeJalaliDate(input), item['want']);
        }
      });
    }
  });

  group('time_hm parity', () {
    for (final item
        in (vectors['time_hm'] as List).cast<Map<String, dynamic>>()) {
      test(item['name'] as String, () {
        final input = item['input'] as String;
        if (item['want_error'] == true) {
          expect(() => normalizeTimeHM(input), throwsA(isA<FormatException>()));
        } else {
          expect(normalizeTimeHM(input), item['want']);
        }
      });
    }
  });

  group('merchant_clean parity', () {
    for (final item
        in (vectors['merchant_clean'] as List).cast<Map<String, dynamic>>()) {
      test(item['name'] as String, () {
        expect(normalizeMerchantClean(item['input'] as String), item['want']);
      });
    }
  });

  group('occurred_at parity', () {
    for (final item
        in (vectors['occurred_at'] as List).cast<Map<String, dynamic>>()) {
      test(item['name'] as String, () {
        final got = jalaliDateTimeToUtc(
          item['date'] as String,
          item['time'] as String?,
        );
        final want = DateTime.parse(item['want_utc'] as String).toUtc();
        expect(got, want);
      });
    }
  });

  test('TemplateEngine sets occurredAt and cleaned merchant', () {
    final engine = TemplateEngine([
      {
        'id': 'test.full.v1',
        'bank_id': 'bank-test',
        'channel': 'sms',
        'type': 'purchase',
        'pattern': r'(?P<dir>برداشت) (?P<amount>[0-9,]+) ریال (?P<merchant>[^|]+)\|(?P<date>[0-9/\-]+) (?P<time>[0-9:]+)',
        'fields': {
          'direction': {
            'group': 'dir',
            'map': {'برداشت': 'debit'},
          },
          'amount': {
            'group': 'amount',
            'normalize': ['persian_digits', 'strip_separators'],
          },
          'merchant': {
            'group': 'merchant',
            'normalize': ['merchant_clean'],
          },
          'date': {
            'group': 'date',
            'normalize': ['jalali_date'],
          },
          'time': {
            'group': 'time',
            'normalize': ['time_hm'],
          },
        },
      },
    ]);

    final match = engine.parse(
      'برداشت 250,000 ریال  :-- كافه\u00a0لميز * |1404/01/01 01:00:45',
      bankId: 'bank-test',
      channel: 'sms',
    );
    expect(match, isNotNull);
    expect(match!.fields['merchant'], 'کافه لمیز');
    expect(match.occurredAt, DateTime.utc(2025, 3, 20, 21, 30));
  });
}
