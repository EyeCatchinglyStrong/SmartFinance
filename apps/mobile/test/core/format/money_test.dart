import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/money.dart';
import 'package:smartfinance/core/l10n/format_labels.dart';
import 'package:smartfinance/core/money/money_format.dart';

String _normalizeFoundationDisplay(String foundationDisplay) {
  final commaGrouped = foundationDisplay.replaceAll('٬', ',');
  if (commaGrouped.startsWith('-')) {
    return '${commaGrouped.substring(1)}-';
  }
  return commaGrouped;
}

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

  test('formats neutral transfers without sign', () {
    expect(
      formatMoney(500000, mode: CurrencyMode.toman, sign: MoneySign.neutral),
      '۵۰,۰۰۰ ${FormatLabels.toman}',
    );
    expect(
      formatMoney(-500000, mode: CurrencyMode.toman, sign: MoneySign.neutral),
      '۵۰,۰۰۰ ${FormatLabels.toman}',
    );
    expect(
      formatMoney(
        500000,
        mode: CurrencyMode.rial,
        sign: MoneySign.neutral,
        withUnit: false,
      ),
      '۵۰۰,۰۰۰',
    );
    expect(
      formatMoney(0, mode: CurrencyMode.rial, sign: MoneySign.neutral),
      '۰ ${FormatLabels.rial}',
    );
  });

  test('formats signed int64 minimum and maximum without overflow', () {
    const int64Max = 9223372036854775807;
    const int64Min = -9223372036854775807 - 1;

    expect(
      formatMoney(int64Max, mode: CurrencyMode.rial, withUnit: false),
      '۹,۲۲۳,۳۷۲,۰۳۶,۸۵۴,۷۷۵,۸۰۷',
    );
    expect(
      formatMoney(int64Max, mode: CurrencyMode.toman),
      '۹۲۲,۳۳۷,۲۰۳,۶۸۵,۴۷۷,۵۸۰ ${FormatLabels.toman}',
    );
    expect(
      formatMoney(int64Min, mode: CurrencyMode.rial, withUnit: false),
      '۹,۲۲۳,۳۷۲,۰۳۶,۸۵۴,۷۷۵,۸۰۸-',
    );
    expect(
      formatMoney(int64Min, mode: CurrencyMode.toman),
      '۹۲۲,۳۳۷,۲۰۳,۶۸۵,۴۷۷,۵۸۰- ${FormatLabels.toman}',
    );
  });

  test('truncates Rial and Toman at one and ten Rials toward zero', () {
    expect(formatMoney(1, mode: CurrencyMode.rial), '۱ ${FormatLabels.rial}');
    expect(formatMoney(1, mode: CurrencyMode.toman), '۰ ${FormatLabels.toman}');
    expect(formatMoney(-1, mode: CurrencyMode.rial), '۱- ${FormatLabels.rial}');
    expect(
      formatMoney(-1, mode: CurrencyMode.toman),
      '۰- ${FormatLabels.toman}',
    );
    expect(formatMoney(10, mode: CurrencyMode.rial), '۱۰ ${FormatLabels.rial}');
    expect(
      formatMoney(10, mode: CurrencyMode.toman),
      '۱ ${FormatLabels.toman}',
    );
    expect(
      formatMoney(-10, mode: CurrencyMode.rial),
      '۱۰- ${FormatLabels.rial}',
    );
    expect(
      formatMoney(-10, mode: CurrencyMode.toman),
      '۱- ${FormatLabels.toman}',
    );
    expect(
      formatMoney(-15, mode: CurrencyMode.toman),
      '۱- ${FormatLabels.toman}',
    );
  });

  test('preserves trailing-sign convention in mixed-direction rendering', () {
    final forcedDebit = formatMoney(
      2840000,
      mode: CurrencyMode.toman,
      sign: MoneySign.debit,
    );
    final forcedCredit = formatMoney(
      -85000000,
      mode: CurrencyMode.toman,
      sign: MoneySign.credit,
    );
    final autoDebit = formatMoney(-2840000, mode: CurrencyMode.rial);
    final autoCredit = formatMoney(2840000, mode: CurrencyMode.rial);

    expect(forcedDebit, '۲۸۴,۰۰۰- ${FormatLabels.toman}');
    expect(forcedDebit.startsWith('-'), isFalse);
    expect(forcedDebit.endsWith('- ${FormatLabels.toman}'), isTrue);

    expect(forcedCredit, '۸,۵۰۰,۰۰۰+ ${FormatLabels.toman}');
    expect(forcedCredit.startsWith('+'), isFalse);
    expect(forcedCredit.endsWith('+ ${FormatLabels.toman}'), isTrue);

    expect(autoDebit, '۲,۸۴۰,۰۰۰- ${FormatLabels.rial}');
    expect(autoCredit, '۲,۸۴۰,۰۰۰ ${FormatLabels.rial}');
  });

  test('matches shared 001 vectors independently in receipt formatter', () {
    final vectors = (jsonDecode(
      File('../../testdata/money-format-vectors.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    for (final vector in vectors) {
      final minor = int.parse(vector['rials'] as String);
      final expectedToman = _normalizeFoundationDisplay(
        vector['toman_display_fa'] as String,
      );
      final expectedRial = _normalizeFoundationDisplay(
        vector['rial_display_fa'] as String,
      );

      expect(
        formatMoney(minor, mode: CurrencyMode.toman, withUnit: false),
        expectedToman,
      );
      expect(
        formatMoney(minor, mode: CurrencyMode.toman),
        '$expectedToman ${FormatLabels.toman}',
      );
      expect(
        formatMoney(minor, mode: CurrencyMode.rial, withUnit: false),
        expectedRial,
      );
      expect(
        formatMoney(minor, mode: CurrencyMode.rial),
        '$expectedRial ${FormatLabels.rial}',
      );
    }
  });

  test('matches shared 001 vectors in foundation formatter', () {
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

  test('regression: -19 Rials truncates toward zero to -1 Toman', () {
    expect(formatFoundationMoney(-19, toman: true), '-۱');
    expect(formatFoundationMoney(-19, toman: false), '-۱۹');
    expect(formatMoney(-19, mode: CurrencyMode.toman), '۱- ${FormatLabels.toman}');
    expect(formatMoney(-19, mode: CurrencyMode.rial), '۱۹- ${FormatLabels.rial}');
  });
}
