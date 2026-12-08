import 'digits.dart';

final RegExp _asciiDigitsPattern = RegExp(r'^[0-9]+$');
final RegExp _leadingZerosPattern = RegExp(r'^0+');
final RegExp _nonZeroDigitPattern = RegExp(r'[1-9]');

/// Formats a raw base-10 crypto quantity [balanceRaw] with [decimals] precision
/// using string arithmetic only and Persian digits.
String formatCryptoQuantity(
  String balanceRaw,
  int decimals, {
  int maxFraction = 8,
}) {
  if (!_asciiDigitsPattern.hasMatch(balanceRaw)) {
    throw ArgumentError.value(
      balanceRaw,
      'balanceRaw',
      'must be a non-empty ASCII digit string',
    );
  }
  RangeError.checkNotNegative(decimals, 'decimals');
  RangeError.checkNotNegative(maxFraction, 'maxFraction');

  final normalized = balanceRaw.replaceFirst(_leadingZerosPattern, '');
  if (normalized.isEmpty) {
    return toPersianDigits('0');
  }

  final padded = normalized.padLeft(decimals + 1, '0');
  final splitIndex = padded.length - decimals;
  final whole = padded.substring(0, splitIndex);
  if (decimals == 0 || maxFraction == 0) {
    return toPersianDigits(whole);
  }

  final rawFraction = padded.substring(splitIndex);
  final fraction = rawFraction.length > maxFraction
      ? rawFraction.substring(0, maxFraction)
      : rawFraction;

  if (_nonZeroDigitPattern.hasMatch(fraction)) {
    return toPersianDigits('$whole.$fraction');
  }
  if (whole != '0') {
    return toPersianDigits('$whole.0');
  }
  return toPersianDigits('0');
}
