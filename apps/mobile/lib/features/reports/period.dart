import '../../core/format/jalali.dart';

/// Calendar units supported by analytics reports.
enum ReportPeriodKind { week, month, season, year }

/// Half-open reporting bounds in UTC, anchored to the Tehran Jalali calendar.
class ReportPeriod {
  factory ReportPeriod({
    required ReportPeriodKind kind,
    required DateTime anchor,
    required DateTime now,
  }) {
    final anchorDate = toJalali(anchor);
    final today = toJalali(now);
    if (_isAfter(anchorDate, today)) {
      throw ArgumentError.value(
        anchor,
        'anchor',
        'cannot be after Tehran today',
      );
    }

    final start = switch (kind) {
      ReportPeriodKind.week => _weekStart(anchorDate),
      ReportPeriodKind.month => jalaliToUtc(
        anchorDate.year,
        anchorDate.month,
        1,
      ),
      ReportPeriodKind.season => _seasonStart(anchorDate),
      ReportPeriodKind.year => jalaliToUtc(anchorDate.year, 1, 1),
    };
    final end = switch (kind) {
      ReportPeriodKind.week => start.add(const Duration(days: 7)),
      ReportPeriodKind.month => _nextMonthStart(
        anchorDate.year,
        anchorDate.month,
      ),
      ReportPeriodKind.season => _nextSeasonStart(anchorDate),
      ReportPeriodKind.year => jalaliToUtc(anchorDate.year + 1, 1, 1),
    };
    return ReportPeriod._(start.toUtc(), end.toUtc());
  }

  const ReportPeriod._(this.startUtc, this.endUtcExclusive);

  final DateTime startUtc;
  final DateTime endUtcExclusive;

  static bool _isAfter(JalaliDate left, JalaliDate right) =>
      left.year > right.year ||
      (left.year == right.year && left.month > right.month) ||
      (left.year == right.year &&
          left.month == right.month &&
          left.day > right.day);

  static DateTime _weekStart(JalaliDate date) => jalaliToUtc(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: jalaliWeekday(date.year, date.month, date.day)));

  static DateTime _seasonStart(JalaliDate date) {
    final month = ((date.month - 1) ~/ 3) * 3 + 1;
    return jalaliToUtc(date.year, month, 1);
  }

  static DateTime _nextMonthStart(int year, int month) => month == 12
      ? jalaliToUtc(year + 1, 1, 1)
      : jalaliToUtc(year, month + 1, 1);

  static DateTime _nextSeasonStart(JalaliDate date) {
    final month = ((date.month - 1) ~/ 3) * 3 + 4;
    return month > 12
        ? jalaliToUtc(date.year + 1, 1, 1)
        : jalaliToUtc(date.year, month, 1);
  }
}
