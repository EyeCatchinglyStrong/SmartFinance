/// Normalizes and formats Iranian mobile phone numbers (005/T030, FR-010).
abstract final class PhoneNormalizer {
  static const Map<String, String> _digitMap = <String, String>{
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };

  static const List<String> _persianDigits = <String>[
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];

  static final RegExp _e164IranMobile = RegExp(r'^\+989[0-9]{9}$');

  /// Converts Persian/Arabic-Indic digits to ASCII and strips formatting chars.
  static String toAsciiDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_digitMap[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Normalizes an Iranian mobile number into `+989xxxxxxxxx` E.164 format,
  /// or returns `null` if the input is not a valid Iranian mobile number.
  static String? normalizeToE164(String input) {
    final ascii = toAsciiDigits(input).trim();
    if (ascii.isEmpty) return null;

    final hasPlus = ascii.startsWith('+');
    final digitsOnly = ascii.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;

    String candidate;
    if (hasPlus) {
      // +989123456789
      if (!digitsOnly.startsWith('989') || digitsOnly.length != 12) {
        return null;
      }
      candidate = '+$digitsOnly';
    } else if (digitsOnly.startsWith('0098')) {
      final rest = digitsOnly.substring(4);
      if (!rest.startsWith('9') || rest.length != 10) return null;
      candidate = '+98$rest';
    } else if (digitsOnly.startsWith('98') && digitsOnly.length == 12) {
      if (digitsOnly[2] != '9') return null;
      candidate = '+$digitsOnly';
    } else if (digitsOnly.startsWith('09') && digitsOnly.length == 11) {
      candidate = '+98${digitsOnly.substring(1)}';
    } else if (digitsOnly.startsWith('9') && digitsOnly.length == 10) {
      candidate = '+98$digitsOnly';
    } else {
      return null;
    }

    return _e164IranMobile.hasMatch(candidate) ? candidate : null;
  }

  /// Formats a valid Iranian mobile number as `۰۹۱۲ ۳۴۵ ۶۷۸۹` for display.
  static String formatDisplay(String input) {
    final e164 = normalizeToE164(input);
    if (e164 == null) return input;
    final local = '0${e164.substring(3)}'; // 09123456789
    final grouped =
        '${local.substring(0, 4)} ${local.substring(4, 7)} ${local.substring(7)}';
    return toPersianDigits(grouped);
  }

  /// Converts ASCII digits in [input] to Persian digits.
  static String toPersianDigits(String input) {
    final buf = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buf.write(_persianDigits[rune - 0x30]);
      } else {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }
}
