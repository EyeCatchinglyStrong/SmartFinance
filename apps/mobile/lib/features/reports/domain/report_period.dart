import '../../../core/format/jalali.dart';

/// Analytics report period granularities (014 T003).
enum ReportGranularity {
  week,
  month,
  season,
  year,
}

/// Inclusive-start / exclusive-end UTC range for a Jalali analytics period.
class ReportPeriodRange {
  const ReportPeriodRange({
    required this.granularity,
    required this.startUtc,
    required this.endExclusiveUtc,
    required this.jalaliYear,
    required this.jalaliMonth,
  });

  final ReportGranularity granularity;
  final DateTime startUtc;
  final DateTime endExclusiveUtc;
  final int jalaliYear;
  final int jalaliMonth;

  /// Computes the [granularity] range anchored at [anchorUtc], clamped so
  /// [anchorUtc] never exceeds [nowUtc] (future anchors clamp to [nowUtc]).
  ///
  /// - `week`: Saturday 00:00 Asia/Tehran through next Saturday 00:00 (handles Jalali year crossing).
  /// - `month`: 1st of Jalali month through 1st of next Jalali month.
  /// - `season`: Q1 (1–3), Q2 (4–6), Q3 (7–9), Q4 (10–12).
  /// - `year`: Farvardin 1 through next year's Farvardin 1.
  factory ReportPeriodRange.resolve({
    required ReportGranularity granularity,
    required DateTime anchorUtc,
    required DateTime nowUtc,
  }) {
    final clamped = anchorUtc.toUtc().isAfter(nowUtc.toUtc())
        ? nowUtc.toUtc()
        : anchorUtc.toUtc();
    final j = toJalali(clamped);

    switch (granularity) {
      case ReportGranularity.week:
        final weekdaySat0 = jalaliWeekday(j.year, j.month, j.day);
        final todayStartUtc = jalaliToUtc(j.year, j.month, j.day);
        final weekStartUtc = todayStartUtc.subtract(Duration(days: weekdaySat0));
        final weekEndUtc = weekStartUtc.add(const Duration(days: 7));
        final startJ = toJalali(weekStartUtc);
        return ReportPeriodRange(
          granularity: granularity,
          startUtc: weekStartUtc,
          endExclusiveUtc: weekEndUtc,
          jalaliYear: startJ.year,
          jalaliMonth: startJ.month,
        );

      case ReportGranularity.month:
        final startUtc = jalaliToUtc(j.year, j.month, 1);
        final nextY = j.month == 12 ? j.year + 1 : j.year;
        final nextM = j.month == 12 ? 1 : j.month + 1;
        return ReportPeriodRange(
          granularity: granularity,
          startUtc: startUtc,
          endExclusiveUtc: jalaliToUtc(nextY, nextM, 1),
          jalaliYear: j.year,
          jalaliMonth: j.month,
        );

      case ReportGranularity.season:
        final seasonStartMonth = ((j.month - 1) ~/ 3) * 3 + 1; // 1, 4, 7, 10
        final startUtc = jalaliToUtc(j.year, seasonStartMonth, 1);
        final endYear = seasonStartMonth == 10 ? j.year + 1 : j.year;
        final endMonth = seasonStartMonth == 10 ? 1 : seasonStartMonth + 3;
        return ReportPeriodRange(
          granularity: granularity,
          startUtc: startUtc,
          endExclusiveUtc: jalaliToUtc(endYear, endMonth, 1),
          jalaliYear: j.year,
          jalaliMonth: seasonStartMonth,
        );

      case ReportGranularity.year:
        return ReportPeriodRange(
          granularity: granularity,
          startUtc: jalaliToUtc(j.year, 1, 1),
          endExclusiveUtc: jalaliToUtc(j.year + 1, 1, 1),
          jalaliYear: j.year,
          jalaliMonth: 1,
        );
    }
  }
}
