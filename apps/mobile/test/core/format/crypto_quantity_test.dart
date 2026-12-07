import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/crypto_quantity.dart';

void main() {
  test('formats specification examples without floating point', () {
    expect(formatCryptoQuantity('3420000', 8), '۰.۰۳۴۲۰۰۰۰');
    expect(formatCryptoQuantity('371000000', 6), '۳۷۱.۰');
    expect(formatCryptoQuantity('0', 18), '۰');
    expect(formatCryptoQuantity('3420000', 8, maxFraction: 4), '۰.۰۳۴۲');
  });

  test('handles maxFraction: 0 and decimals: 0', () {
    expect(formatCryptoQuantity('371000000', 6, maxFraction: 0), '۳۷۱');
    expect(formatCryptoQuantity('3420000', 8, maxFraction: 0), '۰');
    expect(formatCryptoQuantity('123456', 2, maxFraction: 0), '۱۲۳۴');
    expect(formatCryptoQuantity('371', 0), '۳۷۱');
    expect(formatCryptoQuantity('0', 0), '۰');
  });

  test('normalizes leading zeros including multi-zero zero value', () {
    expect(formatCryptoQuantity('00003420000', 8), '۰.۰۳۴۲۰۰۰۰');
    expect(formatCryptoQuantity('00371000000', 6), '۳۷۱.۰');
    expect(formatCryptoQuantity('0000', 18), '۰');
  });

  test('formats values larger than signed 64-bit integer accurately', () {
    expect(
      formatCryptoQuantity('12345678901234567890123456', 18),
      '۱۲۳۴۵۶۷۸.۹۰۱۲۳۴۵۶',
    );
    expect(formatCryptoQuantity('100000000000000000000', 18), '۱۰۰.۰');
    expect(
      formatCryptoQuantity('99999999999999999999999999', 6, maxFraction: 2),
      '۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹۹.۹۹',
    );
  });

  test('formats tiny nonzero raw balance truncated to all zeros as zero', () {
    expect(formatCryptoQuantity('1', 18), '۰');
    expect(formatCryptoQuantity('1', 18, maxFraction: 8), '۰');
    expect(
      formatCryptoQuantity('1', 18, maxFraction: 18),
      '۰.۰۰۰۰۰۰۰۰۰۰۰۰۰۰۰۰۰۱',
    );
  });

  test('validates nonnegative precision and digit-only balanceRaw', () {
    expect(() => formatCryptoQuantity('100', -1), throwsArgumentError);
    expect(
      () => formatCryptoQuantity('100', 6, maxFraction: -1),
      throwsArgumentError,
    );
    expect(() => formatCryptoQuantity('', 6), throwsArgumentError);
    expect(() => formatCryptoQuantity('-100', 6), throwsArgumentError);
    expect(() => formatCryptoQuantity('1.5', 6), throwsArgumentError);
    expect(() => formatCryptoQuantity('12a', 6), throwsArgumentError);
  });
}
