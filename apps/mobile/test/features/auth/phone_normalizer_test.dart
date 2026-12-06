import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/auth/data/phone_normalizer.dart';

void main() {
  test('normalizes ASCII, Persian, Arabic-Indic, +98, and 0098 formats', () {
    const expected = '+989123456789';
    expect(PhoneNormalizer.normalizeToE164('09123456789'), expected);
    expect(PhoneNormalizer.normalizeToE164('۰۹۱۲۳۴۵۶۷۸۹'), expected);
    expect(PhoneNormalizer.normalizeToE164('٠٩١٢٣٤٥٦٧٨٩'), expected);
    expect(PhoneNormalizer.normalizeToE164('+98 912 345 6789'), expected);
    expect(PhoneNormalizer.normalizeToE164('00989123456789'), expected);
    expect(PhoneNormalizer.normalizeToE164('912-345-6789'), expected);
    expect(PhoneNormalizer.normalizeToE164('989123456789'), expected);
  });

  test('rejects landlines, short, long, and non-Iranian numbers', () {
    expect(PhoneNormalizer.normalizeToE164('02188776655'), isNull);
    expect(PhoneNormalizer.normalizeToE164('0912345678'), isNull);
    expect(PhoneNormalizer.normalizeToE164('091234567890'), isNull);
    expect(PhoneNormalizer.normalizeToE164('+14155552671'), isNull);
    expect(PhoneNormalizer.normalizeToE164(''), isNull);
  });

  test('formats valid number as Persian grouped display string', () {
    expect(
      PhoneNormalizer.formatDisplay('+989123456789'),
      '۰۹۱۲ ۳۴۵ ۶۷۸۹',
    );
    expect(
      PhoneNormalizer.formatDisplay('09123456789'),
      '۰۹۱۲ ۳۴۵ ۶۷۸۹',
    );
  });
}
