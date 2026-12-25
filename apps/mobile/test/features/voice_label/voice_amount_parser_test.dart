import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/voice_label/domain/voice_amount_parser.dart';
import 'package:smartfinance/features/voice_label/domain/voice_utterance.dart';

/// All transcripts here are synthetic: invented merchants and amounts, no real
/// SMS text, card numbers, IBANs, names, or balances.
void main() {
  ParsedVoiceLabel ok(String transcript) {
    final result = VoiceAmountParser.parse(transcript);
    expect(
      result,
      isA<ParsedVoiceLabel>(),
      reason: 'expected a parse for "$transcript", got $result',
    );
    return result as ParsedVoiceLabel;
  }

  VoiceParseError failure(String transcript) {
    final result = VoiceAmountParser.parse(transcript);
    expect(
      result,
      isA<VoiceParseFailure>(),
      reason: 'expected a failure for "$transcript", got $result',
    );
    return (result as VoiceParseFailure).error;
  }

  group('amount', () {
    // Spoken amount -> Rial minor units. A bare number under 1000 means
    // thousands of Toman, which is how people actually say it.
    const cases = <String, int>{
      '۱۲۰ اسنپ': 1200000,
      '120 snapp': 1200000,
      '۱۲۰ تا اسنپ': 1200000,
      'صد و بیست اسنپ': 1200000,
      'صد و بیست هزار تومان اسنپ': 1200000,
      '۱۲۰ هزار تومان اسنپ': 1200000,
      '۱۲۰ هزار اسنپ': 1200000,
      '۱۲۳۵۰۰ تومان اسنپ': 1235000,
      '123,500 تومان اسنپ': 1235000,
      '۱۲۳ ۵۰۰ تومان اسنپ': 1235000,
      '۱۲۳۵۰۰ اسنپ': 1235000,
      'دو میلیون تومان دیجی‌کالا': 20000000,
      'دو میلیون و پانصد هزار تومان دیجی‌کالا': 25000000,
      '۱۲۰۰۰۰ ریال تاکسی': 120000,
      'نه هزار تومان نان': 90000,
      'پنجاه تومان شیر': 500000,
      'سیصد و پنجاه هزار تومان قبض برق': 3500000,
      '۱۵ اسنپ': 150000,
      'یک میلیون تومان اجاره': 10000000,
      '۲٫۵ اسنپ': 25000,
    };

    cases.forEach((transcript, expected) {
      test('"$transcript" -> $expected minor', () {
        final parsed = ok(transcript);
        expect(parsed.amountMinor, expected);
        expect(parsed.currency, 'IRR');
      });
    });

    test('currency is always IRR and the amount is never negative', () {
      final parsed = ok('۱۲۰ اسنپ');
      expect(parsed.currency, 'IRR');
      expect(parsed.amountMinor, greaterThan(0));
    });
  });

  group('merchant token', () {
    const cases = <String, String>{
      '۱۲۰ اسنپ': 'اسنپ',
      '120 snapp': 'snapp',
      '۱۲۰ تا اسنپ': 'اسنپ',
      'صد و بیست هزار تومان اسنپ': 'اسنپ',
      '۱۲۰ برای اسنپ بزن': 'اسنپ',
      '۱۲۰ بابت تاکسی اینترنتی بود': 'تاکسی اینترنتی',
      'اسنپ ۱۲۰': 'اسنپ',
      'سیصد و پنجاه هزار تومان قبض برق': 'قبض برق',
    };

    cases.forEach((transcript, expected) {
      test('"$transcript" -> "$expected"', () {
        expect(ok(transcript).merchantToken, expected);
      });
    });

    test('digits never leak into the merchant token', () {
      expect(ok('۱۲۳ ۵۰۰ تومان اسنپ').merchantToken, 'اسنپ');
    });
  });

  group('scale', () {
    test('a bare small number is thousands of Toman', () {
      expect(ok('۱۲۰ اسنپ').scale, SpokenScale.thousandsOfToman);
    });

    test('an explicit توман is Toman', () {
      expect(ok('۱۲۳۵۰۰ تومان اسنپ').scale, SpokenScale.toman);
    });

    test('an explicit ریال is Rial', () {
      expect(ok('۱۲۰۰۰۰ ریال تاکسی').scale, SpokenScale.rial);
    });

    test('a multiplier word means Toman', () {
      expect(ok('۱۲۰ هزار اسنپ').scale, SpokenScale.toman);
    });
  });

  group('failures', () {
    test('no number at all', () {
      expect(failure('اسنپ'), VoiceParseError.missingAmount);
      expect(failure(''), VoiceParseError.missingAmount);
      expect(failure('   '), VoiceParseError.missingAmount);
      expect(failure('برای اسنپ بزن'), VoiceParseError.missingAmount);
    });

    test('no merchant left after the number and the unit words', () {
      expect(failure('۱۲۰'), VoiceParseError.missingMerchant);
      expect(failure('صد و بیست هزار تومان'), VoiceParseError.missingMerchant);
      expect(failure('۱۲۰ تا بزن'), VoiceParseError.missingMerchant);
    });

    test('an amount past the guard is rejected, not wrapped', () {
      expect(
        failure('۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹ تومان اسنپ'),
        VoiceParseError.amountOutOfRange,
      );
      expect(
        failure('هزار میلیارد میلیارد تومان اسنپ'),
        VoiceParseError.amountOutOfRange,
      );
    });

    test('a zero amount is rejected', () {
      expect(failure('صفر تومان اسنپ'), VoiceParseError.missingAmount);
    });

    test('arbitrary Persian text never throws', () {
      const noise = [
        'سلام حال شما چطور است',
        'و و و',
        'تومان',
        '؟!؟!',
        'اسنپ اسنپ اسنپ',
      ];
      for (final text in noise) {
        expect(() => VoiceAmountParser.parse(text), returnsNormally);
      }
    });
  });
}
