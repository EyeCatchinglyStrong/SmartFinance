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
  test('formats full Jalali date, dateTime, and relative labels', () {
    final nowUtc = DateTime.utc(2025, 3, 20, 20, 30); // 1404-01-01 00:00 Tehran
    final beforeNowruz = nowUtc.subtract(const Duration(seconds: 1));
    final olderUtc = DateTime.utc(2025, 3, 18, 8, 0);

    expect(formatJalaliDate(beforeNowruz), '۳۰ اسفند ۱۴۰۳');
    expect(formatJalaliDateTime(beforeNowruz), '۳۰ اسفند ۱۴۰۳، ۲۳:۵۹');
    expect(formatDayHeaderFull(olderUtc, nowUtc), 'سه‌شنبه ۲۸ اسفند ۱۴۰۳');
    expect(
      formatRelativeDateTime(nowUtc.subtract(const Duration(seconds: 30)), nowUtc),
      'هم‌اکنون',
    );
    expect(
      formatRelativeDateTime(nowUtc.subtract(const Duration(minutes: 10)), nowUtc),
      '۱۰ دقیقه پیش',
    );
    expect(
      formatRelativeDateTime(nowUtc, nowUtc.add(const Duration(hours: 2))),
      '۲ ساعت پیش',
    );
    expect(
      formatRelativeDateTime(
        DateTime.utc(2025, 3, 20, 19, 30),
        DateTime.utc(2025, 3, 21, 3, 0),
      ),
      'دیروز ۲۳:۰۰',
    );
    expect(
      formatRelativeDateTime(olderUtc, nowUtc),
      '۲۸ اسفند ۱۴۰۳، ۱۱:۳۰',
    );
  });
}
