import 'package:flutter/material.dart';

import '../../../core/format/jalali.dart';

/// Display mode for [JalaliDateText].
enum JalaliDateFormat { dayHeader, time, dateTime, relative }

DateTime _defaultUtcClock() => DateTime.now().toUtc();

/// Renders a UTC timestamp in Asia/Tehran Jalali format with tabular Persian digits.
class JalaliDateText extends StatelessWidget {
  const JalaliDateText({
    super.key,
    required this.utc,
    this.format = JalaliDateFormat.dateTime,
    this.clock,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final DateTime utc;
  final JalaliDateFormat format;
  final DateTime Function()? clock;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final nowUtc = (clock ?? _defaultUtcClock)();
    final displayed = switch (format) {
      JalaliDateFormat.dayHeader => formatDayHeader(utc, nowUtc),
      JalaliDateFormat.time => formatTime(utc),
      JalaliDateFormat.dateTime => formatJalaliDateTime(utc),
      JalaliDateFormat.relative => formatRelativeDateTime(utc, nowUtc),
    };
    final semanticLabel = switch (format) {
      JalaliDateFormat.dayHeader => formatDayHeaderFull(utc, nowUtc),
      JalaliDateFormat.time => formatTime(utc),
      JalaliDateFormat.dateTime => displayed,
      JalaliDateFormat.relative => formatJalaliDateTime(utc),
    };

    final inherited = DefaultTextStyle.of(context).style;
    final effectiveStyle = inherited
        .merge(style)
        .merge(const TextStyle(fontFeatures: [FontFeature.tabularFigures()]));

    return Text(
      displayed,
      semanticsLabel: semanticLabel,
      style: effectiveStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
