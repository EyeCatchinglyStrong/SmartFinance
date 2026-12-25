import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';

import '../../../core/format/digits.dart';
import '../../../core/format/jalali.dart';
import '../../../core/l10n/format_labels.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../action/receipt_button.dart';
import '../action/receipt_chip.dart';
import '../action/receipt_icon_button.dart';
import '../container/receipt_sheet.dart';
import '../surface/receipt_divider.dart';

DateTime _defaultUtcClock() => DateTime.now().toUtc();

BoxDecoration _pickerPanel(BuildContext context, {double borderWidth = 2}) =>
    context.isCalmV2
    ? BoxDecoration(
        color: CalmTokens.bg,
        borderRadius: BorderRadius.circular(CalmTokens.radiusRow),
      )
    : BoxDecoration(
        color: ReceiptTokens.paper,
        border: Border.all(color: ReceiptTokens.ink, width: borderWidth),
      );

/// Opens the Receipt-styled Jalali date & time picker inside a [ReceiptSheet]
/// modal bottom sheet and resolves with the confirmed UTC [DateTime], or `null`
/// when cancelled or dismissed.
Future<DateTime?> showJalaliPicker(
  BuildContext context, {
  required DateTime value,
  required DateTime min,
  required DateTime max,
  DateTime Function()? clock,
}) {
  if (min.isAfter(max)) {
    throw ArgumentError('min must not be after max');
  }
  final localizations = MaterialLocalizations.of(context);
  final openerFocus = FocusManager.instance.primaryFocus;
  final navigator = Navigator.of(context);

  return navigator.push<DateTime>(
    _JalaliPickerSheetRoute(
      builder: (sheetContext) =>
          JalaliPickerSheet(value: value, min: min, max: max, clock: clock),
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      barrierLabel: localizations.modalBarrierDismissLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(
        localizations.bottomSheetLabel,
      ),
      openerFocus: openerFocus,
      calm: context.isCalmV2,
    ),
  );
}

/// Interactive Receipt form field displaying a Tehran-local Jalali date and
/// time and opening [showJalaliPicker] on tap or keyboard activation.
class JalaliDateTimeField extends StatefulWidget {
  const JalaliDateTimeField({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.label = 'تاریخ و زمان',
    this.helper,
    this.error,
    this.enabled = true,
    this.focusNode,
    this.clock,
  });

  final DateTime value;
  final DateTime min;
  final DateTime max;
  final ValueChanged<DateTime>? onChanged;
  final String label;
  final String? helper;
  final String? error;
  final bool enabled;
  final FocusNode? focusNode;
  final DateTime Function()? clock;

  @override
  State<JalaliDateTimeField> createState() => _JalaliDateTimeFieldState();
}

class _JalaliDateTimeFieldState extends State<JalaliDateTimeField> {
  FocusNode? _ownedFocusNode;
  bool _isFocused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _isFocused = _focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(JalaliDateTimeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  Future<void> _openPicker() async {
    final picked = await showJalaliPicker(
      context,
      value: widget.value,
      min: widget.min,
      max: widget.max,
      clock: widget.clock,
    );
    if (picked != null && mounted) {
      widget.onChanged?.call(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onChanged != null;
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final focused = interactive && _isFocused;
    final nowUtc = (widget.clock ?? _defaultUtcClock)();
    final displayText =
        '${formatDayHeaderFull(widget.value, nowUtc)} • ${formatTime(widget.value)}';

    final borderColor = !interactive
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.4)
        : hasError
        ? ReceiptTokens.red
        : focused
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk;

    final borderWidth = hasError
        ? ReceiptTokens.inputErrorBorderWidth
        : focused
        ? ReceiptTokens.inputFocusedBorderWidth
        : ReceiptTokens.inputBorderWidth;

    final backgroundColor = !interactive
        ? ReceiptTokens.ink.withValues(alpha: 0.04)
        : hasError
        ? ReceiptTokens.redTint.withValues(alpha: 0.25)
        : focused
        ? ReceiptTokens.softYellow.withValues(alpha: 0.25)
        : ReceiptTokens.paper;

    final labelColor = interactive
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.65);
    final textColor = interactive ? ReceiptTokens.ink : ReceiptTokens.fadedInk;
    final iconColor = interactive
        ? ReceiptTokens.fadedInk
        : ReceiptTokens.fadedInk.withValues(alpha: 0.55);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
          const SizedBox(height: ReceiptTokens.inputLabelGap),
        ],
        Semantics(
          container: true,
          button: true,
          enabled: interactive,
          label: widget.label,
          value: displayText,
          child: Material(
            type: MaterialType.transparency,
            clipBehavior: context.isCalmV2 ? Clip.antiAlias : Clip.hardEdge,
            child: Ink(
              decoration: BoxDecoration(
                color: context.isCalmV2 ? CalmTokens.card : backgroundColor,
                borderRadius: context.isCalmV2
                    ? BorderRadius.circular(CalmTokens.radiusSm)
                    : null,
                boxShadow: context.isCalmV2 ? CalmTokens.cardShadow : null,
                border: context.isCalmV2
                    ? (hasError
                          ? Border.all(color: CalmTokens.red, width: 1.5)
                          : focused
                          ? Border.all(color: CalmTokens.primary, width: 2)
                          : null)
                    : Border.all(color: borderColor, width: borderWidth),
              ),
              child: InkWell(
                focusNode: _focusNode,
                canRequestFocus: interactive,
                onTap: interactive ? _openPicker : null,
                overlayColor: WidgetStatePropertyAll(
                  ReceiptTokens.ink.withValues(alpha: 0.08),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: ReceiptTokens.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ReceiptTokens.inputHorizontalPadding,
                      vertical: ReceiptTokens.inputVerticalPadding,
                    ),
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: ReceiptTokens.actionIconSize,
                            color: iconColor,
                          ),
                          const SizedBox(
                            width: ReceiptTokens.inputAdornmentGap,
                          ),
                          Expanded(
                            child: Text(
                              displayText,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: ReceiptTokens.inputAdornmentGap,
                          ),
                          Icon(
                            Icons.keyboard_arrow_down,
                            size: ReceiptTokens.actionIconSize,
                            color: iconColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            widget.error!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ReceiptTokens.redText,
            ),
          ),
        ] else if (widget.helper != null && widget.helper!.isNotEmpty) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            widget.helper!,
            style: const TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
          ),
        ],
      ],
    );
  }
}

/// Receipt-styled Jalali calendar & Tehran-time picker sheet body (c01).
class JalaliPickerSheet extends StatefulWidget {
  const JalaliPickerSheet({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.clock,
  });

  final DateTime value;
  final DateTime min;
  final DateTime max;
  final DateTime Function()? clock;

  @override
  State<JalaliPickerSheet> createState() => _JalaliPickerSheetState();
}

class _JalaliPickerSheetState extends State<JalaliPickerSheet> {
  static const List<int> _saturdayFirstWeekdayIndices = [5, 6, 0, 1, 2, 3, 4];
  static const List<String> _saturdayFirstShortLabels = [
    'ش',
    'ی',
    'د',
    'س',
    'چ',
    'پ',
    'ج',
  ];

  late DateTime _minUtc;
  late DateTime _maxUtc;
  late DateTime _minTehran;
  late DateTime _maxTehran;
  late JalaliDate _minJalali;
  late JalaliDate _maxJalali;

  late int _displayedYear;
  late int _displayedMonth;
  late int _selectedYear;
  late int _selectedMonth;
  late int _selectedDay;
  late int _selectedHour;
  late int _selectedMinute;

  @override
  void initState() {
    super.initState();
    _syncBoundsAndInit(widget.value);
  }

  @override
  void didUpdateWidget(JalaliPickerSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.min != widget.min || oldWidget.max != widget.max) {
      final currentSelected = jalaliToUtc(
        _selectedYear,
        _selectedMonth,
        _selectedDay,
        hour: _selectedHour,
        minute: _selectedMinute,
      );
      _syncBoundsAndInit(currentSelected);
    }
  }

  void _syncBoundsAndInit(DateTime candidateUtc) {
    if (widget.min.isAfter(widget.max)) {
      throw ArgumentError('min must not be after max');
    }
    _minUtc = widget.min.toUtc();
    _maxUtc = widget.max.toUtc();
    _minTehran = _minUtc.add(tehranOffset);
    _maxTehran = _maxUtc.add(tehranOffset);
    _minJalali = toJalali(_minUtc);
    _maxJalali = toJalali(_maxUtc);

    final clampedUtc = _clampUtc(candidateUtc.toUtc());
    final initialJalali = toJalali(clampedUtc);
    final initialTehran = clampedUtc.add(tehranOffset);

    _displayedYear = initialJalali.year;
    _displayedMonth = initialJalali.month;
    _selectedYear = initialJalali.year;
    _selectedMonth = initialJalali.month;
    _selectedDay = initialJalali.day;
    _selectedHour = initialTehran.hour;
    _selectedMinute = initialTehran.minute;
  }

  DateTime _clampUtc(DateTime utc) {
    if (utc.isBefore(_minUtc)) return _minUtc;
    if (utc.isAfter(_maxUtc)) return _maxUtc;
    return utc;
  }

  int _dayKey(int year, int month, int day) => year * 10000 + month * 100 + day;

  int _monthKey(int year, int month) => year * 100 + month;

  int get _minDayKey =>
      _dayKey(_minJalali.year, _minJalali.month, _minJalali.day);
  int get _maxDayKey =>
      _dayKey(_maxJalali.year, _maxJalali.month, _maxJalali.day);
  int get _minMonthKey => _monthKey(_minJalali.year, _minJalali.month);
  int get _maxMonthKey => _monthKey(_maxJalali.year, _maxJalali.month);

  bool _isDayInRange(int year, int month, int day) {
    final key = _dayKey(year, month, day);
    return key >= _minDayKey && key <= _maxDayKey;
  }

  bool get _canGoPrevMonth =>
      _monthKey(_displayedYear, _displayedMonth) > _minMonthKey;

  bool get _canGoNextMonth =>
      _monthKey(_displayedYear, _displayedMonth) < _maxMonthKey;

  void _goPrevMonth() {
    if (!_canGoPrevMonth) return;
    setState(() {
      if (_displayedMonth == 1) {
        _displayedYear -= 1;
        _displayedMonth = 12;
      } else {
        _displayedMonth -= 1;
      }
    });
  }

  void _goNextMonth() {
    if (!_canGoNextMonth) return;
    setState(() {
      if (_displayedMonth == 12) {
        _displayedYear += 1;
        _displayedMonth = 1;
      } else {
        _displayedMonth += 1;
      }
    });
  }

  ({int minHour, int maxHour, int minMinute, int maxMinute}) _timeBoundsForDay(
    int year,
    int month,
    int day,
    int hour,
  ) {
    final key = _dayKey(year, month, day);
    final minHour = key == _minDayKey ? _minTehran.hour : 0;
    final maxHour = key == _maxDayKey ? _maxTehran.hour : 23;
    final minMinute = (key == _minDayKey && hour == minHour)
        ? _minTehran.minute
        : 0;
    final maxMinute = (key == _maxDayKey && hour == maxHour)
        ? _maxTehran.minute
        : 59;
    return (
      minHour: minHour,
      maxHour: maxHour,
      minMinute: minMinute,
      maxMinute: maxMinute,
    );
  }

  void _selectDate(int year, int month, int day, {bool jumpToMonth = false}) {
    if (!_isDayInRange(year, month, day)) return;
    final hourBounds = _timeBoundsForDay(year, month, day, _selectedHour);
    var nextHour = _selectedHour.clamp(hourBounds.minHour, hourBounds.maxHour);
    final minuteBounds = _timeBoundsForDay(year, month, day, nextHour);
    var nextMinute = _selectedMinute.clamp(
      minuteBounds.minMinute,
      minuteBounds.maxMinute,
    );
    setState(() {
      _selectedYear = year;
      _selectedMonth = month;
      _selectedDay = day;
      _selectedHour = nextHour;
      _selectedMinute = nextMinute;
      if (jumpToMonth) {
        _displayedYear = year;
        _displayedMonth = month;
      }
    });
  }

  void _changeHour(int delta) {
    final bounds = _timeBoundsForDay(
      _selectedYear,
      _selectedMonth,
      _selectedDay,
      _selectedHour,
    );
    final nextHour = _selectedHour + delta;
    if (nextHour < bounds.minHour || nextHour > bounds.maxHour) return;
    final nextMinuteBounds = _timeBoundsForDay(
      _selectedYear,
      _selectedMonth,
      _selectedDay,
      nextHour,
    );
    setState(() {
      _selectedHour = nextHour;
      _selectedMinute = _selectedMinute.clamp(
        nextMinuteBounds.minMinute,
        nextMinuteBounds.maxMinute,
      );
    });
  }

  void _changeMinute(int delta) {
    final bounds = _timeBoundsForDay(
      _selectedYear,
      _selectedMonth,
      _selectedDay,
      _selectedHour,
    );
    final nextMinute = _selectedMinute + delta;
    if (nextMinute < bounds.minMinute || nextMinute > bounds.maxMinute) return;
    setState(() => _selectedMinute = nextMinute);
  }

  void _confirm() {
    final selectedUtc = jalaliToUtc(
      _selectedYear,
      _selectedMonth,
      _selectedDay,
      hour: _selectedHour,
      minute: _selectedMinute,
    );
    Navigator.of(context).pop(selectedUtc);
  }

  @override
  Widget build(BuildContext context) {
    final nowUtc = (widget.clock ?? _defaultUtcClock)().toUtc();
    final today = toJalali(nowUtc);
    final yesterday = toJalali(nowUtc.subtract(const Duration(days: 1)));

    final todayEnabled = _isDayInRange(today.year, today.month, today.day);
    final yesterdayEnabled = _isDayInRange(
      yesterday.year,
      yesterday.month,
      yesterday.day,
    );

    final selectedKey = _dayKey(_selectedYear, _selectedMonth, _selectedDay);
    final todayKey = _dayKey(today.year, today.month, today.day);
    final yesterdayKey = _dayKey(
      yesterday.year,
      yesterday.month,
      yesterday.day,
    );

    final timeBounds = _timeBoundsForDay(
      _selectedYear,
      _selectedMonth,
      _selectedDay,
      _selectedHour,
    );

    final formattedDate = toPersianDigits(
      '$_selectedDay ${FormatLabels.months[_selectedMonth - 1]} $_selectedYear',
    );
    final formattedHour = toPersianDigits(
      _selectedHour.toString().padLeft(2, '0'),
    );
    final formattedMinute = toPersianDigits(
      _selectedMinute.toString().padLeft(2, '0'),
    );
    final formattedTime = '$formattedHour:$formattedMinute';

    return ReceiptSheet(
      title: 'انتخاب تاریخ و زمان شمسی',
      subtitle: 'تقویم خورشیدی به وقت تهران (+۰۳:۳۰)',
      onClose: () => Navigator.of(context).pop(),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: ReceiptTokens.containerGap,
            runSpacing: ReceiptTokens.containerGap,
            children: [
              const Text(
                'میان‌برها:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
              ReceiptChip(
                label: FormatLabels.today,
                kind: ReceiptChipKind.choice,
                selected: selectedKey == todayKey,
                onPressed: todayEnabled
                    ? () => _selectDate(
                        today.year,
                        today.month,
                        today.day,
                        jumpToMonth: true,
                      )
                    : null,
              ),
              ReceiptChip(
                label: FormatLabels.yesterday,
                kind: ReceiptChipKind.choice,
                selected: selectedKey == yesterdayKey,
                onPressed: yesterdayEnabled
                    ? () => _selectDate(
                        yesterday.year,
                        yesterday.month,
                        yesterday.day,
                        jumpToMonth: true,
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          _MonthNavigationHeader(
            year: _displayedYear,
            month: _displayedMonth,
            onPrevMonth: _canGoPrevMonth ? _goPrevMonth : null,
            onNextMonth: _canGoNextMonth ? _goNextMonth : null,
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          _JalaliMonthGrid(
            year: _displayedYear,
            month: _displayedMonth,
            selectedKey: selectedKey,
            todayKey: todayKey,
            weekdayIndices: _saturdayFirstWeekdayIndices,
            weekdayShortLabels: _saturdayFirstShortLabels,
            isDayEnabled: (day) =>
                _isDayInRange(_displayedYear, _displayedMonth, day),
            onSelectDay: (day) =>
                _selectDate(_displayedYear, _displayedMonth, day),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          _TimeSelectionBox(
            formattedHour: formattedHour,
            formattedMinute: formattedMinute,
            formattedTime: formattedTime,
            canDecrementHour: _selectedHour > timeBounds.minHour,
            canIncrementHour: _selectedHour < timeBounds.maxHour,
            canDecrementMinute: _selectedMinute > timeBounds.minMinute,
            canIncrementMinute: _selectedMinute < timeBounds.maxMinute,
            onDecrementHour: () => _changeHour(-1),
            onIncrementHour: () => _changeHour(1),
            onDecrementMinute: () => _changeMinute(-1),
            onIncrementMinute: () => _changeMinute(1),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptTokens.inputHorizontalPadding,
              vertical: ReceiptTokens.actionRowVerticalPadding,
            ),
            decoration: BoxDecoration(
              color: context.isCalmV2
                  ? CalmTokens.primary50
                  : ReceiptTokens.softYellow.withValues(alpha: 0.4),
              borderRadius: context.isCalmV2
                  ? BorderRadius.circular(CalmTokens.radiusRow)
                  : null,
              border: context.isCalmV2
                  ? null
                  : Border.all(
                      color: ReceiptTokens.ink.withValues(alpha: 0.4),
                      width: ReceiptTokens.actionThinBorderWidth,
                    ),
            ),
            child: Row(
              children: [
                const Text(
                  'انتخاب فعلی:',
                  style: TextStyle(fontSize: 12, color: ReceiptTokens.fadedInk),
                ),
                const SizedBox(width: ReceiptTokens.containerGap),
                Expanded(
                  child: Text(
                    '$formattedDate • $formattedTime',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: Row(
        children: [
          Expanded(
            flex: 3,
            child: ReceiptButton(
              label: 'تأیید و انتخاب',
              icon: Icons.check,
              onPressed: _confirm,
            ),
          ),
          const SizedBox(width: ReceiptTokens.containerGap),
          Expanded(
            flex: 2,
            child: ReceiptButton(
              label: 'انصراف',
              variant: ReceiptButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthNavigationHeader extends StatelessWidget {
  const _MonthNavigationHeader({
    required this.year,
    required this.month,
    required this.onPrevMonth,
    required this.onNextMonth,
  });

  final int year;
  final int month;
  final VoidCallback? onPrevMonth;
  final VoidCallback? onNextMonth;

  @override
  Widget build(BuildContext context) {
    final title = toPersianDigits('${FormatLabels.months[month - 1]} $year');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ReceiptTokens.containerGap,
        vertical: ReceiptTokens.topBarVerticalPadding,
      ),
      decoration: _pickerPanel(
        context,
        borderWidth: ReceiptTokens.actionBorderWidth,
      ),
      child: Row(
        children: [
          ReceiptIconButton(
            icon: Icons.chevron_left,
            semanticLabel: 'ماه قبل',
            onPressed: onPrevMonth,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ReceiptTokens.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          ReceiptIconButton(
            icon: Icons.chevron_right,
            semanticLabel: 'ماه بعد',
            onPressed: onNextMonth,
          ),
        ],
      ),
    );
  }
}

class _JalaliMonthGrid extends StatelessWidget {
  const _JalaliMonthGrid({
    required this.year,
    required this.month,
    required this.selectedKey,
    required this.todayKey,
    required this.weekdayIndices,
    required this.weekdayShortLabels,
    required this.isDayEnabled,
    required this.onSelectDay,
  });

  final int year;
  final int month;
  final int selectedKey;
  final int todayKey;
  final List<int> weekdayIndices;
  final List<String> weekdayShortLabels;
  final bool Function(int day) isDayEnabled;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final leadingEmpty = jalaliWeekday(year, month, 1);
    final daysInMonth = jalaliMonthLength(year, month);
    final weekCount = (leadingEmpty + daysInMonth + 6) ~/ 7;
    final monthName = FormatLabels.months[month - 1];
    final persianYear = toPersianDigits('$year');

    return Container(
      padding: const EdgeInsets.all(ReceiptTokens.containerGap),
      decoration: _pickerPanel(
        context,
        borderWidth: ReceiptTokens.actionBorderWidth,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Semantics(
                    label: FormatLabels.weekdays[weekdayIndices[col]],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: ExcludeSemantics(
                        child: Text(
                          weekdayShortLabels[col],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: col == 6
                                ? ReceiptTokens.redText
                                : ReceiptTokens.fadedInk,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (!context.isCalmV2)
            const ReceiptDivider(style: ReceiptDividerStyle.dotted),
          const SizedBox(height: 6),
          for (var week = 0; week < weekCount; week++) ...[
            if (week > 0) const SizedBox(height: 2),
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: _buildSlot(
                        slotIndex: week * 7 + col,
                        leadingEmpty: leadingEmpty,
                        daysInMonth: daysInMonth,
                        isFriday: col == 6,
                        monthName: monthName,
                        persianYear: persianYear,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static const double _dayCellMinHeight = 44;

  Widget _buildSlot({
    required int slotIndex,
    required int leadingEmpty,
    required int daysInMonth,
    required bool isFriday,
    required String monthName,
    required String persianYear,
  }) {
    final day = slotIndex - leadingEmpty + 1;
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: _dayCellMinHeight);
    }

    final key = year * 10000 + month * 100 + day;
    final enabled = isDayEnabled(day);
    final selected = key == selectedKey;
    final isToday = key == todayKey;
    final dayLabel = toPersianDigits('$day');

    return _DayCell(
      dayLabel: dayLabel,
      semanticLabel: '$dayLabel $monthName $persianYear',
      selected: selected,
      isToday: isToday,
      isFriday: isFriday,
      enabled: enabled,
      onTap: enabled ? () => onSelectDay(day) : null,
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.dayLabel,
    required this.semanticLabel,
    required this.selected,
    required this.isToday,
    required this.isFriday,
    required this.enabled,
    required this.onTap,
  });

  final String dayLabel;
  final String semanticLabel;
  final bool selected;
  final bool isToday;
  final bool isFriday;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final calm = context.isCalmV2;
    final backgroundColor = selected
        ? ReceiptTokens.ink
        : (isToday && enabled)
        ? ReceiptTokens.softYellow
        : ReceiptTokens.paper;

    final borderColor = selected
        ? ReceiptTokens.ink
        : (isToday && enabled)
        ? ReceiptTokens.ink
        : ReceiptTokens.transparent;

    final borderWidth = selected
        ? ReceiptTokens.actionBorderWidth
        : ReceiptTokens.inputBorderWidth;

    final textColor = !enabled
        ? ReceiptTokens.fadedInk.withValues(alpha: 0.35)
        : selected
        ? ReceiptTokens.paper
        : isFriday
        ? ReceiptTokens.redText
        : ReceiptTokens.ink;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: calm ? Clip.antiAlias : Clip.hardEdge,
        child: Ink(
          decoration: BoxDecoration(
            color: calm
                ? (selected
                      ? CalmTokens.primary
                      : isToday && enabled
                      ? CalmTokens.primary50
                      : CalmTokens.transparent)
                : backgroundColor,
            borderRadius: calm
                ? BorderRadius.circular(CalmTokens.radiusSm)
                : null,
            border: calm
                ? null
                : Border.all(color: borderColor, width: borderWidth),
          ),
          child: InkWell(
            onTap: onTap,
            canRequestFocus: enabled,
            overlayColor: WidgetStatePropertyAll(
              (selected ? ReceiptTokens.paper : ReceiptTokens.ink).withValues(
                alpha: 0.1,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: _JalaliMonthGrid._dayCellMinHeight,
              ),
              child: Center(
                child: ExcludeSemantics(
                  child: Text(
                    dayLabel,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: (selected || isToday)
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: calm && enabled
                          ? (selected
                                ? CalmTokens.white
                                : isFriday
                                ? CalmTokens.redDark
                                : CalmTokens.ink)
                          : textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeSelectionBox extends StatelessWidget {
  const _TimeSelectionBox({
    required this.formattedHour,
    required this.formattedMinute,
    required this.formattedTime,
    required this.canDecrementHour,
    required this.canIncrementHour,
    required this.canDecrementMinute,
    required this.canIncrementMinute,
    required this.onDecrementHour,
    required this.onIncrementHour,
    required this.onDecrementMinute,
    required this.onIncrementMinute,
  });

  final String formattedHour;
  final String formattedMinute;
  final String formattedTime;
  final bool canDecrementHour;
  final bool canIncrementHour;
  final bool canDecrementMinute;
  final bool canIncrementMinute;
  final VoidCallback onDecrementHour;
  final VoidCallback onIncrementHour;
  final VoidCallback onDecrementMinute;
  final VoidCallback onIncrementMinute;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ReceiptTokens.containerGap),
      decoration: _pickerPanel(
        context,
        borderWidth: ReceiptTokens.inputBorderWidth,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ساعت و دقیقه (تهران):',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: ReceiptTokens.containerGap),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReceiptTokens.containerGap,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.isCalmV2
                        ? CalmTokens.card
                        : ReceiptTokens.softYellow,
                    borderRadius: context.isCalmV2
                        ? BorderRadius.circular(CalmTokens.radiusSm)
                        : null,
                    boxShadow: context.isCalmV2 ? CalmTokens.cardShadow : null,
                    border: context.isCalmV2
                        ? null
                        : Border.all(
                            color: ReceiptTokens.ink,
                            width: ReceiptTokens.actionThinBorderWidth,
                          ),
                  ),
                  child: Text(
                    formattedTime,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ReceiptTokens.ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: ReceiptTokens.containerGap,
              runSpacing: ReceiptTokens.containerGap,
              children: [
                _TimeUnitStepper(
                  valueText: formattedHour,
                  decrementKey: const ValueKey('jalali-picker-hour-dec'),
                  incrementKey: const ValueKey('jalali-picker-hour-inc'),
                  decrementLabel: 'کاهش ساعت',
                  incrementLabel: 'افزایش ساعت',
                  onDecrement: canDecrementHour ? onDecrementHour : null,
                  onIncrement: canIncrementHour ? onIncrementHour : null,
                ),
                const Text(
                  ':',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ReceiptTokens.ink,
                  ),
                ),
                _TimeUnitStepper(
                  valueText: formattedMinute,
                  decrementKey: const ValueKey('jalali-picker-minute-dec'),
                  incrementKey: const ValueKey('jalali-picker-minute-inc'),
                  decrementLabel: 'کاهش دقیقه',
                  incrementLabel: 'افزایش دقیقه',
                  onDecrement: canDecrementMinute ? onDecrementMinute : null,
                  onIncrement: canIncrementMinute ? onIncrementMinute : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeUnitStepper extends StatelessWidget {
  const _TimeUnitStepper({
    required this.valueText,
    required this.decrementKey,
    required this.incrementKey,
    required this.decrementLabel,
    required this.incrementLabel,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String valueText;
  final Key decrementKey;
  final Key incrementKey;
  final String decrementLabel;
  final String incrementLabel;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReceiptIconButton(
          key: decrementKey,
          icon: Icons.remove,
          semanticLabel: decrementLabel,
          onPressed: onDecrement,
        ),
        Container(
          constraints: const BoxConstraints(
            minWidth: ReceiptTokens.minTouchTarget,
            minHeight: ReceiptTokens.minTouchTarget,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: context.isCalmV2
                ? CalmTokens.card
                : ReceiptTokens.softYellow,
            borderRadius: context.isCalmV2
                ? BorderRadius.circular(CalmTokens.radiusSm)
                : null,
            border: context.isCalmV2
                ? null
                : const Border(
                    top: BorderSide(
                      color: ReceiptTokens.ink,
                      width: ReceiptTokens.actionThinBorderWidth,
                    ),
                    bottom: BorderSide(
                      color: ReceiptTokens.ink,
                      width: ReceiptTokens.actionThinBorderWidth,
                    ),
                  ),
          ),
          child: Text(
            valueText,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: ReceiptTokens.ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        ReceiptIconButton(
          key: incrementKey,
          icon: Icons.add,
          semanticLabel: incrementLabel,
          onPressed: onIncrement,
        ),
      ],
    );
  }
}

class _JalaliPickerSheetRoute extends ModalBottomSheetRoute<DateTime> {
  _JalaliPickerSheetRoute({
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    required this.openerFocus,
    required bool calm,
  }) : super(
         isScrollControlled: true,
         backgroundColor: calm ? CalmTokens.card : ReceiptTokens.paper,
         elevation: 0,
         shape: RoundedRectangleBorder(
           borderRadius: calm
               ? const BorderRadius.vertical(
                   top: Radius.circular(CalmTokens.radiusSheet),
                 )
               : BorderRadius.zero,
         ),
         clipBehavior: Clip.hardEdge,
         modalBarrierColor: calm
             ? CalmTokens.scrim
             : ReceiptTokens.desk.withValues(alpha: 0.75),
         isDismissible: true,
         enableDrag: true,
         showDragHandle: false,
         useSafeArea: true,
       );

  final FocusNode? openerFocus;

  @override
  TraversalEdgeBehavior? get traversalEdgeBehavior =>
      TraversalEdgeBehavior.closedLoop;

  @override
  bool didPop(DateTime? result) {
    final popped = super.didPop(result);
    if (popped && openerFocus != null) {
      final focus = openerFocus!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (focus.context != null &&
            focus.canRequestFocus &&
            FocusManager.instance.primaryFocus != focus) {
          focus.requestFocus();
        }
      });
    }
    return popped;
  }
}
