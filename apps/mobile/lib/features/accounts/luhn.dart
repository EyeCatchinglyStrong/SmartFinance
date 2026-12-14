import '../../core/format/digits.dart';

/// Validates a 16-digit payment card number in memory using the Luhn checksum.
///
/// Persian (`۰-۹`) and Arabic-Indic (`٠-٩`) numerals are normalized to ASCII
/// digits, and spaces or dashes (`-`, `–`, `—`) are ignored as separators.
/// Inputs with wrong length, unsupported characters, or all-zero digits
/// return `false`. Nothing is logged or persisted.
bool isValidCardNumber(String input) {
  final normalized = toAsciiDigits(input);
  final digits = <int>[];
  var allZero = true;

  for (final unit in normalized.codeUnits) {
    if (unit >= 0x30 && unit <= 0x39) {
      final digit = unit - 0x30;
      if (digit != 0) allZero = false;
      digits.add(digit);
      if (digits.length > 16) return false;
    } else if (_isAllowedSeparator(unit)) {
      continue;
    } else {
      return false;
    }
  }

  if (digits.length != 16 || allZero) return false;

  var sum = 0;
  var doubleDigit = false;
  for (var index = digits.length - 1; index >= 0; index--) {
    var value = digits[index];
    if (doubleDigit) {
      value *= 2;
      if (value > 9) value -= 9;
    }
    sum += value;
    doubleDigit = !doubleDigit;
  }

  return sum % 10 == 0;
}

bool _isAllowedSeparator(int codeUnit) =>
    codeUnit == 0x0020 ||
    codeUnit == 0x002D ||
    codeUnit == 0x2013 ||
    codeUnit == 0x2014;
