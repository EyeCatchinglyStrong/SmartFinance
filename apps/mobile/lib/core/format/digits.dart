String toPersianDigits(String value) => value.replaceAllMapped(
  RegExp(r'[0-9]'),
  (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)),
);

/// Normalizes Persian (`۰-۹`) and Arabic-Indic (`٠-٩`) numerals to ASCII `0-9`.
String toAsciiDigits(String value) {
  final buffer = StringBuffer();
  for (final unit in value.codeUnits) {
    if (unit >= 0x06F0 && unit <= 0x06F9) {
      buffer.writeCharCode(0x0030 + (unit - 0x06F0));
    } else if (unit >= 0x0660 && unit <= 0x0669) {
      buffer.writeCharCode(0x0030 + (unit - 0x0660));
    } else {
      buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}

/// Extracts only digits from [value], normalized to ASCII `0-9`.
String extractAsciiDigits(String value) {
  final buffer = StringBuffer();
  for (final unit in value.codeUnits) {
    if (unit >= 0x0030 && unit <= 0x0039) {
      buffer.writeCharCode(unit);
    } else if (unit >= 0x06F0 && unit <= 0x06F9) {
      buffer.writeCharCode(0x0030 + (unit - 0x06F0));
    } else if (unit >= 0x0660 && unit <= 0x0669) {
      buffer.writeCharCode(0x0030 + (unit - 0x0660));
    }
  }
  return buffer.toString();
}
