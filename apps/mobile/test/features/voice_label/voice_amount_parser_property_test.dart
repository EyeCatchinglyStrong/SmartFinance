import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/voice_label/domain/voice_amount_parser.dart';
import 'package:smartfinance/features/voice_label/domain/voice_utterance.dart';

/// Property tests for the utterance parser. Amounts are generated, not taken
/// from anywhere real, so no synthetic-data rule is at risk here.
///
/// The parser's inverse — rendering an integer amount back into the forms a
/// Persian speaker (and an on-device recogniser) produces — lives in this file
/// so that the property is a genuine round trip and not the parser checking
/// itself.
void main() {
  const rialsPerToman = 10;
  // Fixed seed: a failure is reproducible instead of showing up once in CI.
  final random = Random(20261208);

  int nextToman(int maxToman) => 1 + random.nextInt(maxToman);

  group('round trip', () {
    test('digits + تومان round-trips for amounts of 1000 Toman and up', () {
      for (var i = 0; i < 400; i++) {
        final toman = 1000 + nextToman(999999000);
        for (final rendered in [
          '$toman تومان اسنپ',
          '${_toPersianDigits('$toman')} تومان اسنپ',
          '$toman تومن اسنپ',
        ]) {
          final result = VoiceAmountParser.parse(rendered);
          expect(result, isA<ParsedVoiceLabel>(), reason: rendered);
          expect(
            (result as ParsedVoiceLabel).amountMinor,
            toman * rialsPerToman,
            reason: rendered,
          );
        }
      }
    });

    test('digits + ریال round-trips exactly', () {
      for (var i = 0; i < 300; i++) {
        final rial = 1 + random.nextInt(1000000000);
        final rendered = '${_toPersianDigits('$rial')} ریال اسنپ';
        final result = VoiceAmountParser.parse(rendered);
        expect(result, isA<ParsedVoiceLabel>(), reason: rendered);
        expect((result as ParsedVoiceLabel).amountMinor, rial, reason: rendered);
      }
    });

    test('«N هزار تومان» round-trips for whole thousands', () {
      for (var i = 0; i < 300; i++) {
        final thousands = 1 + random.nextInt(999999);
        final rendered = '$thousands هزار تومان اسنپ';
        final result = VoiceAmountParser.parse(rendered);
        expect(result, isA<ParsedVoiceLabel>(), reason: rendered);
        expect(
          (result as ParsedVoiceLabel).amountMinor,
          thousands * 1000 * rialsPerToman,
          reason: rendered,
        );
      }
    });

    test('the word form round-trips for 1..999 thousands of Toman', () {
      for (var thousands = 1; thousands <= 999; thousands++) {
        final rendered = '${_spellPersian(thousands)} هزار تومان اسنپ';
        final result = VoiceAmountParser.parse(rendered);
        expect(result, isA<ParsedVoiceLabel>(), reason: rendered);
        expect(
          (result as ParsedVoiceLabel).amountMinor,
          thousands * 1000 * rialsPerToman,
          reason: rendered,
        );
      }
    });

    test('a bare number under 1000 is always thousands of Toman', () {
      for (var spoken = 1; spoken <= 999; spoken++) {
        for (final rendered in [
          '$spoken اسنپ',
          '${_toPersianDigits('$spoken')} اسنپ',
          '${_spellPersian(spoken)} اسنپ',
        ]) {
          final result = VoiceAmountParser.parse(rendered);
          expect(result, isA<ParsedVoiceLabel>(), reason: rendered);
          final parsed = result as ParsedVoiceLabel;
          expect(parsed.amountMinor, spoken * 1000 * rialsPerToman,
              reason: rendered);
          expect(parsed.scale, SpokenScale.thousandsOfToman, reason: rendered);
        }
      }
    });

    test('the digit and word forms of the same amount agree', () {
      for (var thousands = 1; thousands <= 999; thousands++) {
        final digits = VoiceAmountParser.parse('$thousands هزار تومان اسنپ');
        final words =
            VoiceAmountParser.parse('${_spellPersian(thousands)} هزار تومان اسنپ');
        expect((digits as ParsedVoiceLabel).amountMinor,
            (words as ParsedVoiceLabel).amountMinor);
      }
    });
  });

  group('invariants over arbitrary input', () {
    test('never throws, never returns a non-positive or out-of-range amount',
        () {
      const alphabet = [
        'اسنپ', 'تومان', 'ریال', 'هزار', 'میلیون', 'میلیارد', 'و', 'صد',
        'بیست', 'سه', 'نیم', '۱۲۰', '0', '00', '9999999999999999999999',
        '۱۲٫۵', '-۵', '٫', '،', '؟', 'snapp', 'cafe', '  ', 'صفر',
      ];
      for (var i = 0; i < 3000; i++) {
        final words = <String>[];
        final length = random.nextInt(8);
        for (var w = 0; w < length; w++) {
          words.add(alphabet[random.nextInt(alphabet.length)]);
        }
        final transcript = words.join(' ');

        expect(() => VoiceAmountParser.parse(transcript), returnsNormally,
            reason: transcript);
        final result = VoiceAmountParser.parse(transcript);
        if (result is ParsedVoiceLabel) {
          expect(result.amountMinor, greaterThan(0), reason: transcript);
          expect(result.amountMinor,
              lessThanOrEqualTo(VoiceAmountParser.maxAmountMinor),
              reason: transcript);
          expect(result.currency, 'IRR', reason: transcript);
          expect(result.merchantToken.trim(), isNotEmpty, reason: transcript);
          expect(RegExp(r'\d').hasMatch(result.merchantToken), isFalse,
              reason: transcript);
        }
      }
    });

    test('a bigger spoken number never yields a smaller amount', () {
      var previous = 0;
      for (var toman = 1000; toman < 2000000; toman += 977) {
        final result = VoiceAmountParser.parse('$toman تومان اسنپ');
        final amount = (result as ParsedVoiceLabel).amountMinor;
        expect(amount, greaterThanOrEqualTo(previous));
        previous = amount;
      }
    });

    test('a number far past the guard is refused rather than wrapped', () {
      for (final tail in ['میلیارد میلیارد', 'میلیارد میلیارد میلیارد']) {
        final result = VoiceAmountParser.parse('هزار $tail تومان اسنپ');
        expect(result, isA<VoiceParseFailure>());
        expect((result as VoiceParseFailure).error,
            VoiceParseError.amountOutOfRange);
      }
    });
  });
}

const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

String _toPersianDigits(String ascii) {
  final buf = StringBuffer();
  for (var i = 0; i < ascii.length; i++) {
    final code = ascii.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      buf.write(_persianDigits[code - 48]);
    } else {
      buf.writeCharCode(code);
    }
  }
  return buf.toString();
}

const _ones = [
  '', 'یک', 'دو', 'سه', 'چهار', 'پنج', 'شش', 'هفت', 'هشت', 'نه',
];
const _teens = [
  'ده', 'یازده', 'دوازده', 'سیزده', 'چهارده', 'پانزده', 'شانزده', 'هفده',
  'هجده', 'نوزده',
];
const _tens = [
  '', '', 'بیست', 'سی', 'چهل', 'پنجاه', 'شصت', 'هفتاد', 'هشتاد', 'نود',
];
const _hundreds = [
  '', 'صد', 'دویست', 'سیصد', 'چهارصد', 'پانصد', 'ششصد', 'هفتصد', 'هشتصد',
  'نهصد',
];

/// Spells 1..999 the way it is said, joined by «و».
String _spellPersian(int value) {
  assert(value >= 1 && value <= 999);
  final parts = <String>[];
  final hundreds = value ~/ 100;
  final remainder = value % 100;
  if (hundreds > 0) parts.add(_hundreds[hundreds]);
  if (remainder >= 10 && remainder <= 19) {
    parts.add(_teens[remainder - 10]);
  } else {
    final tens = remainder ~/ 10;
    final ones = remainder % 10;
    if (tens > 0) parts.add(_tens[tens]);
    if (ones > 0) parts.add(_ones[ones]);
  }
  return parts.join(' و ');
}
