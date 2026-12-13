import '../../../core/format/jalali.dart';
import 'domain/report_period.dart';

/// Compatibility names for the original report-period API.
enum ReportPeriodKind { week, month, season, year }

/// Compatibility wrapper around the canonical [ReportPeriodRange] resolver.
class ReportPeriod {
  factory ReportPeriod({
    required ReportPeriodKind kind,
    required DateTime anchor,
    required DateTime now,
  }) {
    final anchorDate = toJalali(anchor);
    final nowDate = toJalali(now);
    if (anchorDate.year > nowDate.year ||
        (anchorDate.year == nowDate.year && anchorDate.month > nowDate.month) ||
        (anchorDate.year == nowDate.year &&
            anchorDate.month == nowDate.month &&
            anchorDate.day > nowDate.day)) {
      throw ArgumentError.value(
        anchor,
        'anchor',
        'cannot be after Tehran today',
      );
    }
    final range = ReportPeriodRange.resolve(
      granularity: ReportGranularity.values[kind.index],
      anchorUtc: anchor.toUtc(),
      nowUtc: now.toUtc(),
    );
    return ReportPeriod._(range.startUtc, range.endExclusiveUtc);
  }

  const ReportPeriod._(this.startUtc, this.endUtcExclusive);
  final DateTime startUtc;
  final DateTime endUtcExclusive;
}
