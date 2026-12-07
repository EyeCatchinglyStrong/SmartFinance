import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';

void main() {
  test('converts Tehran date and renders relative header and time', () {
    final after = DateTime.utc(2025, 3, 20, 20, 30);
    final date = toJalali(after);
    expect((date.year, date.month, date.day), (1404, 1, 1));
    expect(
      formatDayHeader(after.subtract(const Duration(seconds: 1)), after),
      'دیروز - ۳۰ اسفند',
    );
    expect(
      formatDayHeader(DateTime.utc(2025, 3, 18, 8, 0), after),
      'سه‌شنبه ۲۸ اسفند',
    );
    expect(formatTime(DateTime.utc(2025, 3, 20, 6, 45)), '۱۰:۱۵');
  });
  test('matches independent 30-day leap Esfand and Farvardin table', () {
    final vectors = (jsonDecode(
      File('../../testdata/jalali-vectors.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    expect(vectors, hasLength(33));
    for (final vector in vectors) {
      final date = toJalali(DateTime.parse(vector['utc'] as String));
      expect(
        (date.year, date.month, date.day),
        (vector['year'] as int, vector['month'] as int, vector['day'] as int),
      );
    }
  });
  test('uses Tehran day for a 23:30 UTC next-day rollover', () {
    final rollover = DateTime.utc(2025, 3, 20, 23, 30);
    expect(formatDayHeader(rollover, rollover), 'امروز - ۱ فروردین');
    expect(formatTime(rollover), '۰۳:۰۰');
  });
}
