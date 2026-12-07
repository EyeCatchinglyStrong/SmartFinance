import 'package:shamsi_date/shamsi_date.dart';

import 'digits.dart';
import '../l10n/format_labels.dart';

/// Fixed Asia/Tehran UTC offset (+03:30, DST abolished in Iran).
const Duration tehranOffset = Duration(hours: 3, minutes: 30);

class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

DateTime _tehran(DateTime value) => value.toUtc().add(tehranOffset);
DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

Jalali _jalaliOrThrow(
  int year,
  int month,
  int day, {
  int hour = 0,
  int minute = 0,
}) {
  try {
    return Jalali(year, month, day, hour, minute);
  } on DateException catch (error) {
    throw ArgumentError.value(year, 'year', error.toString());
  }
}

Jalali _validatedJalali(
  int year,
  int month,
  int day, {
  int hour = 0,
  int minute = 0,
}) {
  if (month < 1 || month > 12) {
    throw RangeError.range(month, 1, 12, 'month');
  }
  if (hour < 0 || hour > 23) {
    throw RangeError.range(hour, 0, 23, 'hour');
  }
  if (minute < 0 || minute > 59) {
    throw RangeError.range(minute, 0, 59, 'minute');
  }
  final maxDay = _jalaliOrThrow(year, month, 1).monthLength;
  if (day < 1 || day > maxDay) {
    throw RangeError.range(day, 1, maxDay, 'day');
  }
  return _jalaliOrThrow(year, month, day, hour: hour, minute: minute);
}

/// Returns the number of days in the given Jalali [year] and [month] (1..12).
int jalaliMonthLength(int year, int month) {
  if (month < 1 || month > 12) {
    throw RangeError.range(month, 1, 12, 'month');
  }
  return _jalaliOrThrow(year, month, 1).monthLength;
}

/// Returns the Saturday-first weekday index (`0 = Saturday` .. `6 = Friday`)
/// for a valid Jalali date, rejecting impossible dates with [RangeError].
int jalaliWeekday(int year, int month, int day) =>
    _validatedJalali(year, month, day).weekDay - 1;

/// Converts a Tehran-local Jalali date and time to UTC by composing the local
/// wall-clock date/time and subtracting [tehranOffset] (+03:30) once.
///
/// Rejects impossible Jalali dates (e.g. `1404-12-30` in a non-leap year) and
/// out-of-range fields with [RangeError] / [ArgumentError] instead of
/// normalizing into the next month.
DateTime jalaliToUtc(
  int year,
  int month,
  int day, {
  int hour = 0,
  int minute = 0,
}) {
  final jalali = _validatedJalali(
    year,
    month,
    day,
    hour: hour,
    minute: minute,
  );
  return jalali.toUtcDateTime().subtract(tehranOffset);
}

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

String formatDayHeaderFull(DateTime utc, DateTime nowUtc) {
  final date = toJalali(utc);
  return '${formatDayHeader(utc, nowUtc)} ${toPersianDigits('${date.year}')}';
}

String formatJalaliDate(DateTime utc) {
  final date = toJalali(utc);
  final month = FormatLabels.months[date.month - 1];
  return toPersianDigits('${date.day} $month ${date.year}');
}

String formatJalaliDateTime(DateTime utc) =>
    '${formatJalaliDate(utc)}، ${formatTime(utc)}';

String formatRelativeDateTime(DateTime utc, DateTime nowUtc) {
  final diff = nowUtc.difference(utc);
  if (diff.isNegative) {
    return formatJalaliDateTime(utc);
  }
  if (diff.inSeconds < 60) {
    return 'هم‌اکنون';
  }
  if (diff.inMinutes < 60) {
    return '${toPersianDigits('${diff.inMinutes}')} دقیقه پیش';
  }
  final local = _tehran(utc);
  final now = _tehran(nowUtc);
  final relativeDays = _day(local).difference(_day(now)).inDays;
  if (relativeDays == 0 && diff.inHours < 6) {
    return '${toPersianDigits('${diff.inHours}')} ساعت پیش';
  }
  if (relativeDays == 0) {
    return '${FormatLabels.today} ${formatTime(utc)}';
  }
  if (relativeDays == -1) {
    return '${FormatLabels.yesterday} ${formatTime(utc)}';
  }
  return formatJalaliDateTime(utc);
}

String formatTime(DateTime utc) {
  final d = _tehran(utc);
  return toPersianDigits(
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
  );
}
