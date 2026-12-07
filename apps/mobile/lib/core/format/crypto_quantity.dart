import 'digits.dart';

/// Formats a raw base-10 crypto quantity [balanceRaw] with [decimals] precision
/// using string arithmetic only and Persian digits.
String formatCryptoQuantity(
  String balanceRaw,
  int decimals, {
  int maxFraction = 8,
}) {
  if (!RegExp(r'^[0-9]+$').hasMatch(balanceRaw)) {
    throw ArgumentError.value(
      balanceRaw,
      'balanceRaw',
      'must be a non-empty ASCII digit string',
    );
  }
  RangeError.checkNotNegative(decimals, 'decimals');
  RangeError.checkNotNegative(maxFraction, 'maxFraction');

  final normalized = balanceRaw.replaceFirst(RegExp(r'^0+'), '');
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

  if (RegExp(r'[1-9]').hasMatch(fraction)) {
    return toPersianDigits('$whole.$fraction');
  }
  if (whole != '0') {
    return toPersianDigits('$whole.0');
  }
  return toPersianDigits('0');
}
