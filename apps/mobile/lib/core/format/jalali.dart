import 'package:shamsi_date/shamsi_date.dart';

import 'digits.dart';
import '../l10n/format_labels.dart';

class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

DateTime _tehran(DateTime value) =>
    value.toUtc().add(const Duration(hours: 3, minutes: 30));
DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

JalaliDate toJalali(DateTime utc) {
  final shifted = _tehran(utc);
  final j = Jalali.fromDateTime(shifted);
  return JalaliDate(j.year, j.month, j.day);
}

String formatDayHeader(DateTime utc, DateTime nowUtc) {
  final local = _tehran(utc), now = _tehran(nowUtc);
  final date = toJalali(utc);
  final relative = _day(local).difference(_day(now)).inDays;
  final month = FormatLabels.months[date.month - 1];
  if (relative == 0) {
    return '${FormatLabels.today} - ${toPersianDigits('${date.day} $month')}';
  }
  if (relative == -1) {
    return '${FormatLabels.yesterday} - ${toPersianDigits('${date.day} $month')}';
  }
  return toPersianDigits(
    '${FormatLabels.weekdays[local.weekday - 1]} ${date.day} $month',
  );
}

String formatTime(DateTime utc) {
  final d = _tehran(utc);
  return toPersianDigits(
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
  );
}
