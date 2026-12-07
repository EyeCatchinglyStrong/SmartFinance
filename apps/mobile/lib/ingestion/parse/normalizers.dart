/// Converts Persian and Arabic-Indic decimal digits to ASCII.
String normalizeDigits(String input) =>
    input.replaceAllMapped(RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'), (match) {
      final code = match[0]!.codeUnitAt(0);
      return String.fromCharCode(
        0x30 + code - (code >= 0x06F0 ? 0x06F0 : 0x0660),
      );
    });
