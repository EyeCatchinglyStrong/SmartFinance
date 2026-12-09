import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/domain/voice_amount_parser.dart';
import 'package:smartfinance/features/voice_label/domain/voice_label_matcher.dart';
import 'package:smartfinance/features/voice_label/domain/voice_utterance.dart';

/// NFR-001: parse + match stay well under 50 ms on a 5,000-row ledger, so the
/// confirmation sheet can open on the same frame the transcript arrives.
void main() {
  test('parse + match over 5,000 synthetic rows stays under 50 ms', () {
    final random = Random(7);
    final now = DateTime.utc(2026, 12, 8);
    final rows = List<LedgerTransaction>.generate(5000, (i) {
      return LedgerTransaction(
        id: 'tx-$i',
        accountId: 'acc-${i % 4}',
        accountTitle: 'کارت آزمایشی',
        merchant: i.isEven ? '' : 'فروشنده $i',
        categoryId: i.isEven ? 'other.uncategorized' : 'food.cafe',
        categoryLabelFa: i.isEven ? 'دسته‌بندی‌نشده' : 'کافه',
        direction: TransactionDirection.debit,
        amountMinor: 10000 + random.nextInt(50000000),
        occurredAt: now.subtract(Duration(hours: random.nextInt(24 * 120))),
        jalaliDayLabel: 'آزمون',
        jalaliDateText: 'آزمون',
        timeText: '۱۰:۰۰',
        source: TransactionSource.sms,
        level: ClassificationLevel.embedding,
        modelId: 'test',
        promptVersion: 'test',
        confidencePercent: 50,
      );
    });

    final stopwatch = Stopwatch()..start();
    for (var run = 0; run < 20; run++) {
      final parsed = VoiceAmountParser.parse('۱۲۰ اسنپ') as ParsedVoiceLabel;
      VoiceLabelMatcher.match(
        parsed: parsed,
        transactions: rows,
        now: now,
      );
    }
    stopwatch.stop();

    final perRunMicros = stopwatch.elapsedMicroseconds ~/ 20;
    expect(
      perRunMicros,
      lessThan(50000),
      reason: 'parse + match took $perRunMicros µs per run',
    );
  });
}
