import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';
import 'package:smartfinance/features/reports/domain/report_period.dart';

void main() {
  group('ReportPeriodRange', () {
    test('computes Saturday-start week including Jalali year-end crossing', () {
      // 1404-01-01 (Nowruz 1404) is Friday -> its Saturday-start week started in Esfand 1403.
      final nowruz1404 = jalaliToUtc(1404, 1, 1, hour: 12);
      final week = ReportPeriodRange.resolve(
        granularity: ReportGranularity.week,
        anchorUtc: nowruz1404,
        nowUtc: nowruz1404,
      );
      expect(week.endExclusiveUtc.difference(week.startUtc).inDays, equals(7));
      final startJ = toJalali(week.startUtc);
      expect(jalaliWeekday(startJ.year, startJ.month, startJ.day), equals(0)); // Saturday
      expect(startJ.year, equals(1403));
      expect(startJ.month, equals(12));
    });

    test('computes all four Jalali season boundaries accurately', () {
      final now = jalaliToUtc(1405, 1, 1);

      final spring = ReportPeriodRange.resolve(
        granularity: ReportGranularity.season,
        anchorUtc: jalaliToUtc(1404, 2, 15),
        nowUtc: now,
      );
      expect(spring.startUtc, equals(jalaliToUtc(1404, 1, 1)));
      expect(spring.endExclusiveUtc, equals(jalaliToUtc(1404, 4, 1)));
      expect(spring.endExclusiveUtc.difference(spring.startUtc).inDays, equals(93));

      final winter = ReportPeriodRange.resolve(
        granularity: ReportGranularity.season,
        anchorUtc: jalaliToUtc(1404, 11, 10),
        nowUtc: now,
      );
      expect(winter.startUtc, equals(jalaliToUtc(1404, 10, 1)));
      expect(winter.endExclusiveUtc, equals(jalaliToUtc(1405, 1, 1)));
      expect(winter.endExclusiveUtc.difference(winter.startUtc).inDays, equals(89));
    });

    test('computes full Jalali year for leap (366) and common (365) years', () {
      final now = jalaliToUtc(1406, 1, 1);
      final leap = ReportPeriodRange.resolve(
        granularity: ReportGranularity.year,
        anchorUtc: jalaliToUtc(1403, 6, 1),
        nowUtc: now,
      );
      expect(leap.endExclusiveUtc.difference(leap.startUtc).inDays, equals(366));

      final common = ReportPeriodRange.resolve(
        granularity: ReportGranularity.year,
        anchorUtc: jalaliToUtc(1404, 6, 1),
        nowUtc: now,
      );
      expect(common.endExclusiveUtc.difference(common.startUtc).inDays, equals(365));
    });

    test('clamps future anchor to nowUtc', () {
      final now = jalaliToUtc(1404, 5, 10, hour: 12);
      final futureAnchor = jalaliToUtc(1404, 9, 10, hour: 12);
      final month = ReportPeriodRange.resolve(
        granularity: ReportGranularity.month,
        anchorUtc: futureAnchor,
        nowUtc: now,
      );
      expect(month.jalaliYear, equals(1404));
      expect(month.jalaliMonth, equals(5));
    });
  });
}
