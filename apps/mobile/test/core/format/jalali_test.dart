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

  group('jalaliToUtc and calendar helpers', () {
    test('converts 1404-01-01 00:00 Tehran to DateTime.utc(2025, 3, 20, 20, 30)', () {
      final utc = jalaliToUtc(1404, 1, 1, hour: 0, minute: 0);
      expect(utc.isUtc, isTrue);
      expect(utc, DateTime.utc(2025, 3, 20, 20, 30));
    });

    test('converts leap 1403-12-30 and round-trips jalali-vectors.json', () {
      final leapEnd = jalaliToUtc(1403, 12, 30, hour: 23, minute: 59);
      expect(leapEnd, DateTime.utc(2025, 3, 20, 20, 29));
      expect((toJalali(leapEnd).year, toJalali(leapEnd).month, toJalali(leapEnd).day), (1403, 12, 30));

      final vectors = (jsonDecode(
        File('../../testdata/jalali-vectors.json').readAsStringSync(),
      ) as List).cast<Map<String, dynamic>>();
      for (final vector in vectors) {
        final original = DateTime.parse(vector['utc'] as String).toUtc();
        final tehran = original.add(const Duration(hours: 3, minutes: 30));
        final roundTripped = jalaliToUtc(
          vector['year'] as int,
          vector['month'] as int,
          vector['day'] as int,
          hour: tehran.hour,
          minute: tehran.minute,
        );
        expect(roundTripped, DateTime.utc(original.year, original.month, original.day, original.hour, original.minute));
      }
    });

    test('rejects impossible Jalali dates and times instead of normalizing', () {
      expect(() => jalaliToUtc(1404, 12, 30), throwsRangeError);
      expect(() => jalaliToUtc(1404, 12, 30), throwsArgumentError);
      expect(() => jalaliToUtc(1404, 0, 1), throwsRangeError);
      expect(() => jalaliToUtc(1404, 13, 1), throwsRangeError);
      expect(() => jalaliToUtc(1404, 7, 31), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 0), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 32), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 1, hour: -1), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 1, hour: 24), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 1, minute: -1), throwsRangeError);
      expect(() => jalaliToUtc(1404, 1, 1, minute: 60), throwsRangeError);
      expect(() => jalaliToUtc(5000, 1, 1), throwsArgumentError);
    });

    test('computes monthLength and Saturday-first weekday index', () {
      expect(jalaliMonthLength(1403, 12), 30);
      expect(jalaliMonthLength(1404, 12), 29);
      expect(jalaliMonthLength(1404, 1), 31);
      expect(jalaliMonthLength(1404, 7), 30);
      expect(() => jalaliMonthLength(1404, 0), throwsRangeError);
      expect(() => jalaliMonthLength(1404, 13), throwsRangeError);

      // 1403-12-28 is Tuesday (Sat=0, Sun=1, Mon=2, Tue=3).
      expect(jalaliWeekday(1403, 12, 28), 3);
      // 1404-01-01 is Friday (6).
      expect(jalaliWeekday(1404, 1, 1), 6);
      expect(() => jalaliWeekday(1404, 12, 30), throwsRangeError);
    });
  });
}
