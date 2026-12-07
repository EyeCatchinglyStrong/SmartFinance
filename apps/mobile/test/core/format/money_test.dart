import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/money/money_format.dart';

void main() {
  test('formats receipt money with trailing sign and truncates toman', () {
    expect(
      formatMoney(-2840000, mode: CurrencyMode.toman, withUnit: false),
      '۲۸۴,۰۰۰-',
    );
    expect(
      formatMoney(
        85000000,
        mode: CurrencyMode.toman,
        sign: MoneySign.credit,
        withUnit: false,
      ),
      '۸,۵۰۰,۰۰۰+',
    );
    expect(formatMoney(-1, mode: CurrencyMode.toman, withUnit: false), '۰-');
  });
  test('formats signed int64 minimum without overflow', () {
    expect(
      formatMoney(
        -9223372036854775807 - 1,
        mode: CurrencyMode.rial,
        withUnit: false,
      ),
      '۹,۲۲۳,۳۷۲,۰۳۶,۸۵۴,۷۷۵,۸۰۸-',
    );
  });
  test('matches shared 001 vectors exactly', () {
    final vectors = (jsonDecode(
      File('../../testdata/money-format-vectors.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    for (final vector in vectors) {
      final minor = int.parse(vector['rials'] as String);
      expect(
        formatFoundationMoney(minor, toman: true),
        vector['toman_display_fa'],
      );
      expect(
        formatFoundationMoney(minor, toman: false),
        vector['rial_display_fa'],
      );
    }
  });
}
