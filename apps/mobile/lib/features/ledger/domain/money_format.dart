import 'ledger_models.dart';

/// Pure-integer money and Persian text formatting helpers (INV-7: zero floats).
abstract final class MoneyFormat {
  static const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  /// Converts ASCII digits in [input] to Persian numerals.
  static String toPersianDigits(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buf.write(_persianDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  /// Normalizes Persian/Arabic variants (ي/ی, ك/ک, ZWNJ, Persian/Arabic digits)
  /// into a canonical lowercase form for local search matching.
  static String normalizeSearchText(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      switch (ch) {
        case 'ي':
        case 'ى':
          buf.write('ی');
        case 'ك':
          buf.write('ک');
        case '\u200c': // ZWNJ
          buf.write(' ');
        case '۰':
        case '٠':
          buf.write('0');
        case '۱':
        case '١':
          buf.write('1');
        case '۲':
        case '٢':
          buf.write('2');
        case '۳':
        case '٣':
          buf.write('3');
        case '۴':
        case '٤':
          buf.write('4');
        case '۵':
        case '٥':
          buf.write('5');
        case '۶':
        case '٦':
          buf.write('6');
        case '۷':
        case '٧':
          buf.write('7');
        case '۸':
        case '٨':
          buf.write('8');
        case '۹':
        case '٩':
          buf.write('9');
        default:
          buf.write(ch.toLowerCase());
      }
    }
    return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Formats an integer value with comma thousand separators and Persian digits.
  static String formatGroupedInt(int value) {
    final absStr = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < absStr.length; i++) {
      final remaining = absStr.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write(',');
      }
      buf.write(absStr[i]);
    }
    return toPersianDigits(buf.toString());
  }

  /// Formats [amountMinor] (Rials `int`) as Tomans (`amountMinor ~/ 10`),
  /// with optional sign based on [direction].
  static String formatTomans(
    int amountMinor, {
    TransactionDirection? direction,
    bool includeUnit = true,
  }) {
    final tomans = amountMinor ~/ 10;
    final formatted = formatGroupedInt(tomans);
    final sign = switch (direction) {
      TransactionDirection.debit => '-',
      TransactionDirection.credit => '+',
      TransactionDirection.transfer || null => '',
    };
    final numberPart = sign.isEmpty ? formatted : '$formatted$sign';
    return includeUnit ? '$numberPart تومان' : numberPart;
  }

  /// Formats [amountMinor] (Rials `int`) directly in Rials.
  static String formatRials(
    int amountMinor, {
    TransactionDirection? direction,
    bool includeUnit = true,
  }) {
    final formatted = formatGroupedInt(amountMinor);
    final sign = switch (direction) {
      TransactionDirection.debit => '-',
      TransactionDirection.credit => '+',
      TransactionDirection.transfer || null => '',
    };
    final numberPart = sign.isEmpty ? formatted : '$formatted$sign';
    return includeUnit ? '$numberPart ریال' : numberPart;
  }
}
