import 'ledger_models.dart';

/// Pure-integer money and Persian text formatting helpers (INV-7: zero floats).
abstract final class MoneyFormat {
  static const _persianDigits = [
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

  static final _amountQueryPattern = RegExp(
    r'^([0-9][0-9,٬،\s]*)(?:[.٫/]([0-9]+))?\s*(هزار|میلیون|ملیون|میلیارد)?\s*(تومان|تومن|ریال)?$',
  );
  static final _maxInt64 = BigInt.parse('9223372036854775807');

  /// Parses normalized local search input into exact Rial candidates.
  static List<int>? searchAmountCandidates(String normalizedText) {
    final match = _amountQueryPattern.firstMatch(normalizedText);
    if (match == null) return null;
    final wholeDigits = match[1]!.replaceAll(RegExp(r'[,٬،\s]'), '');
    final fracDigits = match[2];
    final scaleWord = match[3];
    final unitWord = match[4];
    if (fracDigits != null && scaleWord == null) return null;
    final whole = BigInt.tryParse(wholeDigits);
    if (whole == null) return null;

    final scale = switch (scaleWord) {
      'هزار' => BigInt.from(1000),
      'میلیون' || 'ملیون' => BigInt.from(1000000),
      'میلیارد' => BigInt.from(1000000000),
      _ => BigInt.one,
    };

    var base = whole * scale;
    if (fracDigits != null) {
      final fracValue = BigInt.tryParse(fracDigits);
      if (fracValue == null) return null;
      final divisor = BigInt.from(10).pow(fracDigits.length);
      final scaledFrac = fracValue * scale;
      if (scaledFrac % divisor != BigInt.zero) return null;
      base += scaledFrac ~/ divisor;
    }

    final candidates = <BigInt>[
      if (unitWord == 'ریال') base,
      if (unitWord == 'تومان' || unitWord == 'تومن') base * BigInt.from(10),
      if (unitWord == null) ...[base, base * BigInt.from(10)],
    ];

    final valid = <int>[
      for (final value in candidates)
        if (value >= BigInt.zero && value <= _maxInt64) value.toInt(),
    ];
    return valid.isEmpty ? null : valid.toSet().toList(growable: false);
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
