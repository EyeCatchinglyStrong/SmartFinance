import '../../ledger/domain/money_format.dart';
import 'voice_utterance.dart';

/// Turns a recognised Persian phrase like «۱۲۰ اسنپ» into an amount in Rial
/// minor units plus a merchant token.
///
/// Everything here is integer arithmetic. No `double` appears in this file, in
/// its result type, or in its tests (INV-7). The parser is pure: same string in,
/// same result out, no clock, no network, no plugin.
abstract final class VoiceAmountParser {
  /// Hard ceiling on the parsed amount, in minor units. Anything above it is a
  /// mis-recognition, and refusing it keeps the int64 arithmetic below from ever
  /// needing to wrap.
  static const int maxAmountMinor = 1000000000000000; // 10^15

  /// Rials per Toman.
  static const int _rialsPerToman = 10;

  /// A bare number under this is read as thousands of Toman.
  static const int _thousandsConventionCeiling = 1000;

  static const Map<String, int> _values = {
    'صفر': 0,
    'یک': 1,
    'دو': 2,
    'سه': 3,
    'چهار': 4,
    'پنج': 5,
    'شش': 6,
    'شیش': 6,
    'هفت': 7,
    'هشت': 8,
    'نه': 9,
    'ده': 10,
    'یازده': 11,
    'دوازده': 12,
    'سیزده': 13,
    'چهارده': 14,
    'پانزده': 15,
    'پونزده': 15,
    'شانزده': 16,
    'شونزده': 16,
    'هفده': 17,
    'هیفده': 17,
    'هجده': 18,
    'هیجده': 18,
    'نوزده': 19,
    'بیست': 20,
    'سی': 30,
    'چهل': 40,
    'پنجاه': 50,
    'شصت': 60,
    'هفتاد': 70,
    'هشتاد': 80,
    'نود': 90,
    'صد': 100,
    'یکصد': 100,
    'دویست': 200,
    'سیصد': 300,
    'چهارصد': 400,
    'پانصد': 500,
    'پونصد': 500,
    'ششصد': 600,
    'شیشصد': 600,
    'هفتصد': 700,
    'هشتصد': 800,
    'نهصد': 900,
  };

  static const Map<String, int> _multipliers = {
    'هزار': 1000,
    'میلیون': 1000000,
    'ملیون': 1000000,
    'میلیارد': 1000000000,
    'ملیارد': 1000000000,
  };

  /// Said outright, these fix the unit.
  static const Set<String> _tomanWords = {'تومان', 'تومن', 'توman'};
  static const Set<String> _rialWords = {'ریال'};

  /// Words people put around the two facts that carry no meaning here.
  static const Set<String> _fillers = {
    'و',
    'تا',
    'برای',
    'بابت',
    'بزن',
    'ثبت',
    'کن',
    'بود',
    'بوده',
    'شد',
    'رو',
    'را',
    'از',
    'به',
    'خرج',
    'هزینه',
    'پرداخت',
    'دادم',
    'کردم',
    'زدم',
    'هم',
    'یه',
  };

  /// Parses [transcript]. Never throws.
  static VoiceParseResult parse(String transcript) {
    final tokens = _tokenize(transcript);

    var total = 0;
    var current = 0;
    var maxMultiplier = 0;
    var sawDigitsOrWords = false;
    var sawMultiplier = false;
    var fraction = ''; // digits after a decimal separator, scaled integrally
    String? unit;
    var overflowed = false;
    final leftovers = <String>[];

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];

      if (_tomanWords.contains(token)) {
        unit ??= 'toman';
        continue;
      }
      if (_rialWords.contains(token)) {
        unit ??= 'rial';
        continue;
      }

      final multiplier = _multipliers[token];
      if (multiplier != null) {
        if (current == 0) current = 1;
        final combined = total + current;
        if (multiplier >= maxMultiplier) {
          // «هزار میلیارد»: the bigger unit scales everything said so far.
          total = _mul(combined, multiplier, () => overflowed = true);
        } else {
          total = _add(total, _mul(current, multiplier, () => overflowed = true),
              () => overflowed = true);
        }
        current = 0;
        maxMultiplier = multiplier;
        sawMultiplier = true;
        sawDigitsOrWords = true;
        continue;
      }

      final word = _values[token];
      if (word != null) {
        current = _add(current, word, () => overflowed = true);
        sawDigitsOrWords = true;
        continue;
      }

      final digits = _digitsOf(token);
      if (digits != null) {
        // A pause heard inside a grouped number: «۱۲۳ ۵۰۰» is one amount.
        var whole = digits.whole;
        while (i + 1 < tokens.length) {
          final next = _digitsOf(tokens[i + 1]);
          if (next == null || next.fraction.isNotEmpty || next.whole.length != 3) {
            break;
          }
          whole = '$whole${next.whole}';
          i++;
        }
        final value = int.tryParse(whole);
        if (value == null) {
          overflowed = true;
        } else {
          current = _add(current, value, () => overflowed = true);
        }
        if (digits.fraction.isNotEmpty) fraction = digits.fraction;
        sawDigitsOrWords = true;
        continue;
      }

      if (_fillers.contains(token)) continue;
      leftovers.add(token);
    }

    final value = _add(total, current, () => overflowed = true);

    if (overflowed || value > maxAmountMinor) {
      return VoiceParseFailure(VoiceParseError.amountOutOfRange,
          transcript: transcript);
    }
    if (!sawDigitsOrWords || value == 0) {
      return VoiceParseFailure(VoiceParseError.missingAmount,
          transcript: transcript);
    }

    final merchantToken = leftovers.join(' ').trim();
    if (merchantToken.isEmpty) {
      return VoiceParseFailure(VoiceParseError.missingMerchant,
          transcript: transcript);
    }

    // Unit resolution. A bare number under 1000 — and «پنجاه تومان», which is
    // the same thing said with the unit word — means thousands of Toman.
    final SpokenScale scale;
    final int unitMinor; // minor units per 1 of the spoken number
    if (unit == 'rial') {
      scale = SpokenScale.rial;
      unitMinor = 1;
    } else if (!sawMultiplier && value < _thousandsConventionCeiling) {
      scale = SpokenScale.thousandsOfToman;
      unitMinor = 1000 * _rialsPerToman;
    } else {
      scale = SpokenScale.toman;
      unitMinor = _rialsPerToman;
    }

    var amountMinor = _mul(value, unitMinor, () => overflowed = true);
    if (fraction.isNotEmpty) {
      // «۲٫۵» with an implied unit of a thousand Toman is 2,500 Toman. Scaled
      // with integer division so no float ever touches money.
      final fractionDigits = int.tryParse(fraction) ?? 0;
      var divisor = 1;
      for (var i = 0; i < fraction.length; i++) {
        divisor *= 10;
      }
      amountMinor = _add(
        amountMinor,
        _mul(unitMinor, fractionDigits, () => overflowed = true) ~/ divisor,
        () => overflowed = true,
      );
    }

    if (overflowed || amountMinor <= 0 || amountMinor > maxAmountMinor) {
      return VoiceParseFailure(VoiceParseError.amountOutOfRange,
          transcript: transcript);
    }

    return ParsedVoiceLabel(
      amountMinor: amountMinor,
      merchantToken: merchantToken,
      scale: scale,
      transcript: transcript,
    );
  }

  static int _add(int a, int b, void Function() onOverflow) {
    if (a > maxAmountMinor || b > maxAmountMinor) {
      onOverflow();
      return maxAmountMinor + 1;
    }
    final sum = a + b;
    if (sum < a) {
      onOverflow();
      return maxAmountMinor + 1;
    }
    return sum;
  }

  static int _mul(int a, int b, void Function() onOverflow) {
    if (a == 0 || b == 0) return 0;
    if (a > maxAmountMinor ~/ b) {
      onOverflow();
      return maxAmountMinor + 1;
    }
    return a * b;
  }

  static List<String> _tokenize(String transcript) {
    // Persian/Arabic digits to ASCII, ZWNJ to space, ی/ک unified, lowercased.
    var text = MoneyFormat.normalizeSearchText(transcript);
    text = text
        .replaceAll('٫', '.') // Persian decimal separator
        .replaceAll('٬', '') // Persian thousands separator
        .replaceAll('،', ' ') // Persian comma
        .replaceAll('‏', ' ')
        .replaceAll('‎', ' ');
    text = text.replaceAll(RegExp(r'(?<=\d)[,٬](?=\d)'), '');
    // Glued forms the recognizer produces: «۱۲۰هزار», «هزارتومان».
    text = text
        .replaceAll(RegExp(r'(?<=\d)(?=[^\d\s.])'), ' ')
        .replaceAll(RegExp(r'(?<=[^\d\s.])(?=\d)'), ' ')
        .replaceAll('هزارتومان', 'هزار تومان')
        .replaceAll('هزارتومن', 'هزار تومن');
    text = text.replaceAll(RegExp(r'[^\w\s.؀-ۿ]'), ' ');
    return text
        .split(RegExp(r'\s+'))
        .map((t) => t.replaceAll(RegExp(r'^\.+|\.+$'), ''))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static _Digits? _digitsOf(String token) {
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(token)) return null;
    final dot = token.indexOf('.');
    if (dot < 0) return _Digits(token, '');
    return _Digits(token.substring(0, dot), token.substring(dot + 1));
  }
}

final class _Digits {
  const _Digits(this.whole, this.fraction);

  final String whole;
  final String fraction;
}
