import '../../../core/format/jalali.dart';

/// Jalali calendar month boundaries in Asia/Tehran (+03:30) for budgets (012 T003).
class JalaliPeriod {
  const JalaliPeriod({
    required this.year,
    required this.month,
    required this.startUtc,
    required this.endExclusiveUtc,
    required this.lengthDays,
  });

  final int year;
  final int month;

  /// Inclusive start of the Jalali month (`YYYY-MM-01 00:00 Asia/Tehran` in UTC).
  final DateTime startUtc;

  /// Exclusive end of the Jalali month (`nextMonth-01 00:00 Asia/Tehran` in UTC).
  final DateTime endExclusiveUtc;

  /// Number of days in this Jalali month (31, 30, or 29).
  final int lengthDays;

  /// Canonical `YYYY-MM` period key (e.g. `1404-01`, `1403-12`).
  String get periodYm =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  /// Builds the Jalali month containing [utcInstant] in Asia/Tehran time.
  factory JalaliPeriod.forInstant(DateTime utcInstant) {
    final j = toJalali(utcInstant);
    return JalaliPeriod.fromYearMonth(j.year, j.month);
  }

  /// Builds the Jalali month for [year] and [month] (1..12).
  factory JalaliPeriod.fromYearMonth(int year, int month) {
    final len = jalaliMonthLength(year, month);
    final startUtc = jalaliToUtc(year, month, 1);
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    final endExclusiveUtc = jalaliToUtc(nextYear, nextMonth, 1);
    return JalaliPeriod(
      year: year,
      month: month,
      startUtc: startUtc,
      endExclusiveUtc: endExclusiveUtc,
      lengthDays: len,
    );
  }

  /// Returns the inclusive number of days remaining in this month as of [nowUtc]:
  /// - If [nowUtc] is before [startUtc]: [lengthDays].
  /// - If [nowUtc] is at or after [endExclusiveUtc]: `0`.
  /// - Otherwise: `lengthDays - currentJalaliDay + 1` (at least 1 on the last day).
  int daysLeftInclusive(DateTime nowUtc) {
    final utc = nowUtc.toUtc();
    if (utc.isBefore(startUtc)) return lengthDays;
    if (!utc.isBefore(endExclusiveUtc)) return 0;
    final current = toJalali(utc);
    return (lengthDays - current.day + 1).clamp(1, lengthDays);
  }

  bool contains(DateTime utcInstant) {
    final utc = utcInstant.toUtc();
    return !utc.isBefore(startUtc) && utc.isBefore(endExclusiveUtc);
  }
}
