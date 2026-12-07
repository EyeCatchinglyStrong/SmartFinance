import 'normalizers.dart';

class FallbackTransaction {
  const FallbackTransaction({
    required this.amountMinor,
    required this.direction,
    required this.type,
  });

  final int amountMinor;
  final String direction;
  final String type;
}

class FallbackParser {
  const FallbackParser({this.ignorePatterns = const []});

  final List<RegExp> ignorePatterns;

  static final _ignore = RegExp(
    r'(رمز\s*(?:پویا|یکبار[ \u200c-]*مصرف)|کد\s*(?:تأیید|تایید|ورود)|\bOTP\b|تبلیغات|جشنواره\s*خرید|شانس[\u200c ]*برنده)',
    caseSensitive: false,
  );
  static final _transactionWord = RegExp(
    r'واریز|برداشت|خرید|انتقال|کارت[ \u200c-]*به[ \u200c-]*کارت|پرداخت|دریافت|کارمزد|حقوق|برگشت',
  );
  static final _credit = RegExp(
    r'واریز|دریافت|انتقال\s+(?:از|ورودی)|برگشت|حقوق',
  );
  static final _debit = RegExp(
    r'برداشت|خرید|پرداخت|کارمزد|انتقال\s+(?:به|خروجی)',
  );
  static final _transfer = RegExp(r'انتقال|کارت[ \u200c-]*به[ \u200c-]*کارت');
  static final _money = RegExp(
    r'(?<![0-9])([0-9]{1,3}(?:[,٬،][0-9]{3})+|[0-9]+)[ \t\u00a0]*(ریال|تومان)(?![\p{L}])',
    unicode: true,
  );
  static final _balance = RegExp(
    r'(?:مانده|موجودی)(?:\s+قابل\s+برداشت)?\s*[:=]?\s*$',
  );
  static final _max = (BigInt.one << 63) - BigInt.one;

  FallbackTransaction? parse(String body) {
    final text = normalizeDigits(
      body,
    ).replaceAll('ي', 'ی').replaceAll('ك', 'ک');
    if (_ignore.hasMatch(text) ||
        ignorePatterns.any((pattern) => pattern.hasMatch(text))) {
      return null;
    }
    final firstEvent = _transactionWord.firstMatch(text);
    if (firstEvent == null) return null;
    final firstBalance = RegExp(r'مانده|موجودی').firstMatch(text);
    final event = firstBalance != null && firstBalance.start > firstEvent.start
        ? text.substring(0, firstBalance.start)
        : text;
    final credit = _credit.hasMatch(event);
    final debit = _debit.hasMatch(event);
    if (credit == debit) return null;

    var amount = BigInt.zero;
    for (final match in _money.allMatches(text)) {
      final lineStart = match.start == 0
          ? 0
          : text.lastIndexOf('\n', match.start - 1) + 1;
      if (_balance.hasMatch(text.substring(lineStart, match.start))) continue;
      final digits = match[1]!.replaceAll(RegExp(r'[,٬،]'), '');
      final raw = BigInt.parse(digits);
      final rials = match[2] == 'تومان' ? raw * BigInt.from(10) : raw;
      if (rials > amount) amount = rials;
    }
    if (amount <= BigInt.zero || amount > _max) return null;
    final type = switch (event) {
      final value when value.contains('کارمزد') => 'fee',
      final value when value.contains('برگشت') => 'refund',
      final value when credit && value.contains('حقوق') => 'salary',
      final value when _transfer.hasMatch(value) =>
        credit ? 'transfer_in' : 'transfer_out',
      final value
          when debit && (value.contains('خرید') || value.contains('پرداخت')) =>
        'purchase',
      _ => 'other',
    };
    return FallbackTransaction(
      amountMinor: amount.toInt(),
      direction: credit ? 'credit' : 'debit',
      type: type,
    );
  }
}
