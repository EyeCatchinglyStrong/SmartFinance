import '../money/money_format.dart';
import '../l10n/format_labels.dart';
import 'digits.dart';

enum CurrencyMode { rial, toman }

enum MoneySign { auto, debit, credit, neutral }

String formatMoney(
  int minor, {
  required CurrencyMode mode,
  MoneySign sign = MoneySign.auto,
  bool withUnit = true,
}) {
  final grouped = formatFoundationMoney(
    minor,
    toman: mode == CurrencyMode.toman,
  );
  final unsigned = grouped.startsWith('-') ? grouped.substring(1) : grouped;
  final amount = toPersianDigits(unsigned.replaceAll('٬', ','));
  final suffix = switch (sign) {
    MoneySign.auto => minor < 0 ? '-' : '',
    MoneySign.debit => '-',
    MoneySign.credit => '+',
    MoneySign.neutral => '',
  };
  final unit = mode == CurrencyMode.rial
      ? FormatLabels.rial
      : FormatLabels.toman;
  final signed = '$amount$suffix';
  return withUnit ? '$signed $unit' : signed;
}
