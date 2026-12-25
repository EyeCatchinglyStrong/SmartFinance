import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/digits.dart';
import '../../../core/format/money.dart';
import '../../../core/l10n/format_labels.dart';
import '../../../core/settings/currency_mode_provider.dart';
import '../../../core/theme/receipt_tokens.dart';
import 'numeric_keypad.dart';

/// Controller for [AmountField] holding typed `int? minor` in Rials and
/// projecting formatted display text in the active [CurrencyMode].
class AmountFieldController extends ChangeNotifier {
  AmountFieldController({
    int? initialMinor,
    CurrencyMode mode = CurrencyMode.rial,
  }) : _mode = mode,
       _minor = _validateMinor(initialMinor),
       _textController = TextEditingController() {
    _syncTextFromMinor(cursorToEnd: true);
  }

  static final BigInt _maxSignedInt64 = BigInt.parse('9223372036854775807');

  static int? _validateMinor(int? value) {
    if (value != null && value < 0) {
      throw ArgumentError.value(value, 'minor', 'Amount must be non-negative');
    }
    return value;
  }

  final TextEditingController _textController;
  CurrencyMode _mode;
  int? _minor;
  bool _overflowRejected = false;

  /// Canonical amount in Rial minor units, or `null` when empty.
  int? get minor => _minor;

  set minor(int? value) {
    final validated = _validateMinor(value);
    if (_minor == validated && !_overflowRejected) return;
    _minor = validated;
    _overflowRejected = false;
    _syncTextFromMinor(cursorToEnd: true);
    notifyListeners();
  }

  /// Active currency input/display mode.
  CurrencyMode get mode => _mode;

  set mode(CurrencyMode value) {
    if (_mode == value) return;
    _mode = value;
    _overflowRejected = false;
    _syncTextFromMinor(cursorToEnd: true);
    notifyListeners();
  }

  /// Derived grouped display text projection.
  String get text => _textController.text;

  /// Underlying [TextEditingController] for widget binding and selection checks.
  TextEditingController get textController => _textController;

  /// Whether the most recent user edit exceeded signed int64 bounds and was rejected.
  bool get overflowRejected => _overflowRejected;

  /// Clears the field (`minor` becomes `null`).
  void clear() {
    if (_minor == null && _textController.text.isEmpty && !_overflowRejected) {
      return;
    }
    _minor = null;
    _overflowRejected = false;
    _textController.value = const TextEditingValue(
      text: '',
      selection: TextSelection.collapsed(offset: 0),
    );
    notifyListeners();
  }

  /// Appends a single decimal digit (`0..9`) respecting int64 overflow limits.
  void appendDigit(int digit) {
    RangeError.checkValueInInterval(digit, 0, 9, 'digit');
    final current = _currentDisplayDigits();
    _applyDisplayDigits('$current$digit');
  }

  /// Appends `'000'` to the current display digits, or sets `0` when empty.
  void appendTripleZero() {
    final current = _currentDisplayDigits();
    if (current.isEmpty || current == '0') {
      _applyDisplayDigits('0');
      return;
    }
    _applyDisplayDigits('${current}000');
  }

  /// Removes the trailing digit in the active display mode.
  void backspace() {
    final current = _currentDisplayDigits();
    if (current.isEmpty) return;
    if (current.length <= 1) {
      clear();
      return;
    }
    _applyDisplayDigits(current.substring(0, current.length - 1));
  }

  /// Applies a [NumericKey] action from [NumericKeypad].
  void applyNumericKey(NumericKey key) {
    switch (key) {
      case NumericDigitKey(:final digit):
        appendDigit(digit);
      case NumericTripleZeroKey():
        appendTripleZero();
      case NumericDeleteKey():
        backspace();
      case NumericBiometricKey():
        break;
    }
  }

  String _currentDisplayDigits() {
    final value = _minor;
    if (value == null) return '';
    final big = BigInt.from(value);
    final shown = _mode == CurrencyMode.toman ? big ~/ BigInt.from(10) : big;
    return shown.toString();
  }

  void _applyDisplayDigits(String rawDigits) {
    final parsed = _parseCheckedMinor(rawDigits, _mode);
    if (parsed.overflow) {
      if (!_overflowRejected) {
        _overflowRejected = true;
        notifyListeners();
      }
      return;
    }
    _minor = parsed.minor;
    _overflowRejected = false;
    _syncTextFromMinor(cursorToEnd: true);
    notifyListeners();
  }

  void _syncModeSilently(CurrencyMode nextMode) {
    if (_mode == nextMode) return;
    _mode = nextMode;
    _overflowRejected = false;
    _syncTextFromMinor(cursorToEnd: true);
  }

  void _syncTextFromMinor({required bool cursorToEnd}) {
    final formatted = _projectText(_minor, _mode);
    final offset = cursorToEnd
        ? formatted.length
        : _textController.selection.extentOffset.clamp(0, formatted.length);
    _textController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  static String _projectText(int? minor, CurrencyMode mode) {
    if (minor == null) return '';
    return formatMoney(
      minor,
      mode: mode,
      sign: MoneySign.neutral,
      withUnit: false,
    );
  }

  static ({int? minor, bool overflow, BigInt entered}) _parseCheckedMinor(
    String rawDigits,
    CurrencyMode mode,
  ) {
    if (rawDigits.isEmpty) {
      return (minor: null, overflow: false, entered: BigInt.zero);
    }
    final entered = BigInt.parse(rawDigits);
    final rials = mode == CurrencyMode.toman
        ? entered * BigInt.from(10)
        : entered;
    if (rials > _maxSignedInt64) {
      return (minor: null, overflow: true, entered: entered);
    }
    return (minor: rials.toInt(), overflow: false, entered: entered);
  }

  TextEditingValue _handleUserEdit(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final extent = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, newValue.text.length)
        : newValue.text.length;
    final digitsBeforeCursor = extractAsciiDigits(
      newValue.text.substring(0, extent),
    ).length;

    final rawDigits = extractAsciiDigits(newValue.text);
    if (rawDigits.isEmpty) {
      final changed = _minor != null || _overflowRejected;
      _minor = null;
      _overflowRejected = false;
      if (changed) notifyListeners();
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final parsed = _parseCheckedMinor(rawDigits, _mode);
    if (parsed.overflow) {
      if (!_overflowRejected) {
        _overflowRejected = true;
        notifyListeners();
      }
      return oldValue;
    }

    final enteredStr = parsed.entered.toString();
    final leadingZerosStripped = rawDigits.length - enteredStr.length;
    final targetDigitsBeforeCursor = (digitsBeforeCursor - leadingZerosStripped)
        .clamp(0, enteredStr.length);

    final formatted = _projectText(parsed.minor, _mode);
    final nextOffset = _offsetAfterDigitCount(
      formatted,
      targetDigitsBeforeCursor,
    );

    final changed = _minor != parsed.minor || _overflowRejected;
    _minor = parsed.minor;
    _overflowRejected = false;
    if (changed) notifyListeners();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
  }

  static int _offsetAfterDigitCount(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      final unit = formatted.codeUnitAt(i);
      final isDigit =
          (unit >= 0x06F0 && unit <= 0x06F9) ||
          (unit >= 0x0030 && unit <= 0x0039);
      if (isDigit) {
        seen++;
        if (seen == digitCount) return i + 1;
      }
    }
    return formatted.length;
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }
}

class _AmountInputFormatter extends TextInputFormatter {
  const _AmountInputFormatter(this.controller);

  final AmountFieldController controller;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => controller._handleUserEdit(oldValue, newValue);
}

/// Monetary input field backed by signed integer Rials ([AmountFieldController])
/// with Persian/Latin digit normalization, cursor preservation, and equivalent caption.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    this.controller,
    this.currencyMode,
    this.label,
    this.helper,
    this.error,
    this.hint,
    this.enabled = true,
    this.readOnly = false,
    this.showEquivalent = true,
    this.focusNode,
    this.onChanged,
  });

  final AmountFieldController? controller;
  final CurrencyMode? currencyMode;
  final String? label;
  final String? helper;
  final String? error;
  final String? hint;
  final bool enabled;
  final bool readOnly;
  final bool showEquivalent;
  final FocusNode? focusNode;
  final ValueChanged<int?>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (currencyMode != null) {
      return _buildBody(currencyMode);
    }

    final hasProviderScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
        null;
    if (hasProviderScope) {
      return Consumer(
        builder: (context, ref, _) =>
            _buildBody(ref.watch(currencyModeProvider)),
      );
    }

    return _buildBody(null);
  }

  Widget _buildBody(CurrencyMode? resolvedMode) => _AmountFieldBody(
    controller: controller,
    currencyMode: resolvedMode,
    label: label,
    helper: helper,
    error: error,
    hint: hint,
    enabled: enabled,
    readOnly: readOnly,
    showEquivalent: showEquivalent,
    focusNode: focusNode,
    onChanged: onChanged,
  );
}

class _AmountFieldBody extends StatefulWidget {
  const _AmountFieldBody({
    required this.controller,
    required this.currencyMode,
    required this.label,
    required this.helper,
    required this.error,
    required this.hint,
    required this.enabled,
    required this.readOnly,
    required this.showEquivalent,
    required this.focusNode,
    required this.onChanged,
  });

  final AmountFieldController? controller;
  final CurrencyMode? currencyMode;
  final String? label;
  final String? helper;
  final String? error;
  final String? hint;
  final bool enabled;
  final bool readOnly;
  final bool showEquivalent;
  final FocusNode? focusNode;
  final ValueChanged<int?>? onChanged;

  @override
  State<_AmountFieldBody> createState() => _AmountFieldBodyState();
}

class _AmountFieldBodyState extends State<_AmountFieldBody> {
  AmountFieldController? _ownedController;
  FocusNode? _ownedFocusNode;
  int? _lastNotifiedMinor;

  AmountFieldController get _controller =>
      widget.controller ??
      (_ownedController ??= AmountFieldController(
        mode: widget.currencyMode ?? CurrencyMode.rial,
      ));

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownedFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    if (widget.currencyMode != null) {
      _controller._syncModeSilently(widget.currencyMode!);
    }
    _lastNotifiedMinor = _controller.minor;
    _controller.addListener(_handleControllerChanged);
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(_AmountFieldBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownedController)?.removeListener(
        _handleControllerChanged,
      );
      _controller.addListener(_handleControllerChanged);
      _lastNotifiedMinor = _controller.minor;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(
        _handleFocusChange,
      );
      _focusNode.addListener(_handleFocusChange);
    }
    if (widget.currencyMode != null &&
        (oldWidget.currencyMode != widget.currencyMode ||
            oldWidget.controller != widget.controller)) {
      _controller._syncModeSilently(widget.currencyMode!);
    }
  }

  @override
  void dispose() {
    (widget.controller ?? _ownedController)?.removeListener(
      _handleControllerChanged,
    );
    (widget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocusChange);
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  void _handleControllerChanged() {
    final nextMinor = _controller.minor;
    if (nextMinor != _lastNotifiedMinor) {
      _lastNotifiedMinor = nextMinor;
      widget.onChanged?.call(nextMinor);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final focused = widget.enabled && _focusNode.hasFocus;
    final mode = widget.currencyMode ?? _controller.mode;
    final minor = _controller.minor;

    final borderColor = !widget.enabled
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

    final backgroundColor = !widget.enabled
        ? ReceiptTokens.ink.withValues(alpha: 0.04)
        : hasError
        ? ReceiptTokens.redTint.withValues(alpha: 0.25)
        : focused
        ? ReceiptTokens.softYellow.withValues(alpha: 0.25)
        : ReceiptTokens.paper;

    final unitLabel = mode == CurrencyMode.rial
        ? FormatLabels.rial
        : FormatLabels.toman;

    final oppositeMode = mode == CurrencyMode.rial
        ? CurrencyMode.toman
        : CurrencyMode.rial;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: widget.enabled
                  ? ReceiptTokens.ink
                  : ReceiptTokens.fadedInk.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: ReceiptTokens.inputLabelGap),
        ],
        Container(
          constraints: const BoxConstraints(
            minHeight: ReceiptTokens.minTouchTarget,
          ),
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
          padding: const EdgeInsets.symmetric(
            horizontal: ReceiptTokens.inputHorizontalPadding,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller.textController,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  readOnly: widget.readOnly,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                  inputFormatters: [_AmountInputFormatter(_controller)],
                  cursorColor: context.isCalmV2
                      ? CalmTokens.primary
                      : ReceiptTokens.ink,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: widget.enabled
                        ? ReceiptTokens.ink
                        : ReceiptTokens.fadedInk,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isDense: true,
                    constraints: const BoxConstraints(
                      minHeight: ReceiptTokens.minTouchTarget,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: ReceiptTokens.inputVerticalPadding,
                    ),
                    hintText: widget.hint,
                    hintStyle: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: ReceiptTokens.fadedInk.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: ReceiptTokens.inputAdornmentGap),
              Text(
                unitLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReceiptTokens.fadedInk,
                ),
              ),
            ],
          ),
        ),
        if (widget.showEquivalent && minor != null) ...[
          const SizedBox(height: ReceiptTokens.inputHelperGap),
          Text(
            'معادل: ${formatMoney(minor, mode: oppositeMode, sign: MoneySign.neutral, withUnit: true)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: ReceiptTokens.fadedInk,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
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
