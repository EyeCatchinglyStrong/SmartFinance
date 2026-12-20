import '../../core/format/jalali.dart';

final _jalaliDatePattern = RegExp(r'^(\d{2}|\d{4})[/-](\d{1,2})[/-](\d{1,2})$');
final _timeHmPattern = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$');
final _whitespaceRun = RegExp(r'\s+', unicode: true);
final _edgeNoise = RegExp(
  r'^[\s:\-_*•،./\\]+|[\s:\-_*•،./\\]+$',
  unicode: true,
);

/// Converts Persian and Arabic-Indic decimal digits to ASCII.
String normalizeDigits(String input) =>
    input.replaceAllMapped(RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'), (match) {
      final code = match[0]!.codeUnitAt(0);
      return String.fromCharCode(
        0x30 + code - (code >= 0x06F0 ? 0x06F0 : 0x0660),
      );
    });

/// Parses a Jalali date (`YY/MM/DD`, `YYYY/MM/DD`, or dash separated, with
/// Persian/Arabic/ASCII digits), validates calendar bounds and leap years using
/// [jalaliMonthLength], and returns canonical `YYYY-MM-DD`.
String normalizeJalaliDate(String input) {
  final normalized = normalizeDigits(input).trim();
  final match = _jalaliDatePattern.firstMatch(normalized);
  if (match == null) {
    throw FormatException('Invalid Jalali date: "$input"');
  }
  var year = int.parse(match.group(1)!);
  if (match.group(1)!.length == 2) {
    year += 1400;
  }
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12) {
    throw FormatException('Jalali month out of range: "$input"');
  }
  final maxDay = jalaliMonthLength(year, month);
  if (day < 1 || day > maxDay) {
    throw FormatException('Jalali day out of range: "$input"');
  }
  final y = year.toString().padLeft(4, '0');
  final m = month.toString().padLeft(2, '0');
  final d = day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses `H:MM`, `HH:MM`, or `HH:MM:SS` (Persian/Arabic/ASCII digits) and
/// returns canonical `HH:MM`.
String normalizeTimeHM(String input) {
  final normalized = normalizeDigits(input).trim();
  final match = _timeHmPattern.firstMatch(normalized);
  if (match == null) {
    throw FormatException('Invalid time: "$input"');
  }
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour < 0 || hour > 23) {
    throw FormatException('Time hour out of range: "$input"');
  }
  if (minute < 0 || minute > 59) {
    throw FormatException('Time minute out of range: "$input"');
  }
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// Normalizes Arabic letters to Persian equivalents, collapses whitespace runs
/// to a single ASCII space, and trims leading/trailing whitespace and noise
/// punctuation.
String normalizeMerchantClean(String input) {
  final persian = input
      .replaceAll('\u064A', '\u06CC')
      .replaceAll('\u0643', '\u06A9')
      .replaceAll('\u0629', '\u0647');
  final collapsed = persian.replaceAll(_whitespaceRun, ' ');
  return collapsed.replaceAll(_edgeNoise, '').trim();
}

/// Converts a Jalali date and optional `HH:MM` time in fixed Asia/Tehran
/// (`+03:30`) to a UTC [DateTime].
DateTime jalaliDateTimeToUtc(String dateStr, [String? timeStr]) {
  final normDate = normalizeJalaliDate(dateStr);
  final dateParts = normDate.split('-');
  final year = int.parse(dateParts[0]);
  final month = int.parse(dateParts[1]);
  final day = int.parse(dateParts[2]);
  var hour = 0;
  var minute = 0;
  if (timeStr != null && timeStr.trim().isNotEmpty) {
    final normTime = normalizeTimeHM(timeStr);
    final timeParts = normTime.split(':');
    hour = int.parse(timeParts[0]);
    minute = int.parse(timeParts[1]);
  }
  return jalaliToUtc(year, month, day, hour: hour, minute: minute);
}
