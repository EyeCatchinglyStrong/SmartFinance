import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';
import 'package:smartfinance/features/budget/domain/jalali_period.dart';

void main() {
  group('JalaliPeriod', () {
    test('handles Farvardin 31 days, Mehr 30 days, and Esfand leap/non-leap', () {
      final farvardin = JalaliPeriod.fromYearMonth(1404, 1);
      expect(farvardin.lengthDays, equals(31));
      expect(farvardin.periodYm, equals('1404-01'));
      expect(farvardin.endExclusiveUtc.difference(farvardin.startUtc).inDays, equals(31));

      final mehr = JalaliPeriod.fromYearMonth(1404, 7);
      expect(mehr.lengthDays, equals(30));
      expect(mehr.periodYm, equals('1404-07'));
      expect(mehr.endExclusiveUtc.difference(mehr.startUtc).inDays, equals(30));

      // 1403 is a Jalali leap year (Esfand = 30 days); 1404 is non-leap (Esfand = 29 days).
      final esfandLeap = JalaliPeriod.fromYearMonth(1403, 12);
      expect(esfandLeap.lengthDays, equals(30));
      expect(esfandLeap.endExclusiveUtc.difference(esfandLeap.startUtc).inDays, equals(30));

      final esfandCommon = JalaliPeriod.fromYearMonth(1404, 12);
      expect(esfandCommon.lengthDays, equals(29));
      expect(esfandCommon.endExclusiveUtc.difference(esfandCommon.startUtc).inDays, equals(29));
    });

    test('resolves 00:10 Tehran on the 1st of the month into the new month', () {
      // 1404-01-01 00:10 Asia/Tehran is still previous UTC calendar day (20:40 UTC).
      final firstAt0010Utc = jalaliToUtc(1404, 1, 1, hour: 0, minute: 10);
      final period = JalaliPeriod.forInstant(firstAt0010Utc);
      expect(period.periodYm, equals('1404-01'));
      expect(period.contains(firstAt0010Utc), isTrue);
      expect(period.daysLeftInclusive(firstAt0010Utc), equals(31));
    });

    test('computes daysLeftInclusive at start, middle, last day, past, and future', () {
      final mehr = JalaliPeriod.fromYearMonth(1404, 7);
      expect(mehr.daysLeftInclusive(jalaliToUtc(1404, 6, 31, hour: 23)), equals(30));
      expect(mehr.daysLeftInclusive(jalaliToUtc(1404, 7, 1, hour: 12)), equals(30));
      expect(mehr.daysLeftInclusive(jalaliToUtc(1404, 7, 15, hour: 12)), equals(16));
      expect(mehr.daysLeftInclusive(jalaliToUtc(1404, 7, 30, hour: 23)), equals(1));
      expect(mehr.daysLeftInclusive(jalaliToUtc(1404, 8, 1, hour: 0)), equals(0));
    });
  });
}
