import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/domain/voice_amount_parser.dart';
import 'package:smartfinance/features/voice_label/domain/voice_label_matcher.dart';
import 'package:smartfinance/features/voice_label/domain/voice_utterance.dart';

/// Every row here is synthetic: invented ids, merchants, and amounts.
void main() {
  final now = DateTime.utc(2026, 12, 8, 12);

  LedgerTransaction row({
    required String id,
    required int amountMinor,
    String merchant = '',
    String categoryId = 'other.uncategorized',
    String categoryLabelFa = 'دسته‌بندی‌نشده',
    ClassificationLevel level = ClassificationLevel.embedding,
    TransactionDirection direction = TransactionDirection.debit,
    Duration age = const Duration(days: 3),
    bool isInternalTransfer = false,
  }) {
    return LedgerTransaction(
      id: id,
      accountId: 'acc-1',
      accountTitle: 'کارت آزمایشی',
      merchant: merchant,
      categoryId: categoryId,
      categoryLabelFa: categoryLabelFa,
      direction: direction,
      amountMinor: amountMinor,
      occurredAt: now.subtract(age),
      jalaliDayLabel: 'آزمون',
      jalaliDateText: 'آزمون',
      timeText: '۱۰:۰۰',
      source: TransactionSource.sms,
      level: level,
      modelId: 'test',
      promptVersion: 'test',
      confidencePercent: 70,
      isInternalTransfer: isInternalTransfer,
    );
  }

  ParsedVoiceLabel spoken(String transcript) =>
      VoiceAmountParser.parse(transcript) as ParsedVoiceLabel;

  VoiceLabelMatch matchOf(String transcript, List<LedgerTransaction> rows) =>
      VoiceLabelMatcher.match(
        parsed: spoken(transcript),
        transactions: rows,
        now: now,
      );

  group('the worked example', () {
    test('«۱۲۰ اسنپ» picks the unlabelled ۱۲۳٫۵۰۰ over a labelled ۱۱۵٫۰۰۰', () {
      final unlabelled = row(id: 'tx-unlabelled', amountMinor: 1235000);
      final userLabelled = row(
        id: 'tx-labelled',
        amountMinor: 1150000,
        merchant: 'اسنپ',
        categoryId: 'transport.ride_hailing',
        categoryLabelFa: 'حمل‌ونقل',
        level: ClassificationLevel.userRule,
      );

      final match = matchOf('۱۲۰ اسنپ', [userLabelled, unlabelled]);

      expect(match, isA<VoiceLabelMatched>());
      final matched = match as VoiceLabelMatched;
      expect(matched.transaction.id, 'tx-unlabelled');
      expect(matched.distanceMinor, 35000);
      expect(matched.replacesUserLabel, isFalse);
    });

    test('an AI guess that is closer still loses to an unlabelled row', () {
      final unlabelled = row(id: 'tx-unlabelled', amountMinor: 1260000);
      final aiLabelled = row(
        id: 'tx-ai',
        amountMinor: 1201000,
        merchant: 'اسنپ فود',
        categoryId: 'food.delivery',
        level: ClassificationLevel.llm,
      );

      final match = matchOf('۱۲۰ اسنپ', [aiLabelled, unlabelled]);
      expect((match as VoiceLabelMatched).transaction.id, 'tx-unlabelled');
    });
  });

  group('tolerance window', () {
    test('±10% of the spoken amount is inside, one unit beyond is outside', () {
      // Spoken 120 -> 1,200,000 minor; tolerance 120,000.
      expect(
        (matchOf('۱۲۰ اسنپ', [row(id: 'edge', amountMinor: 1320000)])
                as VoiceLabelMatched)
            .transaction
            .id,
        'edge',
      );
      expect(
        matchOf('۱۲۰ اسنپ', [row(id: 'outside', amountMinor: 1320001)]),
        isA<VoiceLabelNotFound>(),
      );
      expect(
        (matchOf('۱۲۰ اسنپ', [row(id: 'low-edge', amountMinor: 1080000)])
                as VoiceLabelMatched)
            .transaction
            .id,
        'low-edge',
      );
      expect(
        matchOf('۱۲۰ اسنپ', [row(id: 'too-low', amountMinor: 1079999)]),
        isA<VoiceLabelNotFound>(),
      );
    });

    test('small amounts get the ۵٫۰۰۰ تومان floor instead of 10%', () {
      // Spoken 10 -> 100,000 minor; 10% would be 10,000, the floor is 50,000.
      expect(VoiceLabelMatcher.toleranceFor(100000), 50000);
      expect(
        (matchOf('۱۰ تاکسی', [row(id: 'floor', amountMinor: 148000)])
                as VoiceLabelMatched)
            .transaction
            .id,
        'floor',
      );
      expect(
        matchOf('۱۰ تاکسی', [row(id: 'past-floor', amountMinor: 151000)]),
        isA<VoiceLabelNotFound>(),
      );
    });

    test('large amounts get 10%, not the floor', () {
      expect(VoiceLabelMatcher.toleranceFor(20000000), 2000000);
    });
  });

  group('eligibility', () {
    test('internal transfers are never candidates', () {
      final rows = [
        row(
          id: 'transfer',
          amountMinor: 1200000,
          direction: TransactionDirection.transfer,
          isInternalTransfer: true,
        ),
      ];
      expect(matchOf('۱۲۰ اسنپ', rows), isA<VoiceLabelNotFound>());
    });

    test('a transfer-direction row is never a candidate', () {
      final rows = [
        row(
          id: 'transfer-direction',
          amountMinor: 1200000,
          direction: TransactionDirection.transfer,
        ),
      ];
      expect(matchOf('۱۲۰ اسنپ', rows), isA<VoiceLabelNotFound>());
    });

    test('credits are candidates — a refund can need a label too', () {
      final rows = [
        row(
          id: 'credit',
          amountMinor: 1200000,
          direction: TransactionDirection.credit,
        ),
      ];
      expect((matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched).transaction.id,
          'credit');
    });

    test('rows older than 90 days fall out of the window', () {
      expect(
        (matchOf('۱۲۰ اسنپ', [
          row(id: 'just-inside', amountMinor: 1200000, age: const Duration(days: 89)),
        ]) as VoiceLabelMatched)
            .transaction
            .id,
        'just-inside',
      );
      expect(
        matchOf('۱۲۰ اسنپ', [
          row(id: 'too-old', amountMinor: 1200000, age: const Duration(days: 91)),
        ]),
        isA<VoiceLabelNotFound>(),
      );
    });

    test('an empty ledger is not found, and carries the parse back', () {
      final match = matchOf('۱۲۰ اسنپ', const []);
      expect(match, isA<VoiceLabelNotFound>());
      final notFound = match as VoiceLabelNotFound;
      expect(notFound.parsed.amountMinor, 1200000);
      expect(notFound.parsed.merchantToken, 'اسنپ');
    });
  });

  group('ranking', () {
    test('the closer amount wins when the label state is the same', () {
      final rows = [
        row(id: 'far', amountMinor: 1250000),
        row(id: 'near', amountMinor: 1210000),
      ];
      expect((matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched).transaction.id,
          'near');
    });

    test('the more recent row wins when the distance is the same', () {
      final rows = [
        row(id: 'older', amountMinor: 1230000, age: const Duration(days: 40)),
        row(id: 'newer', amountMinor: 1170000, age: const Duration(days: 2)),
      ];
      // Both sit 30,000 away, so only recency separates them — and equal
      // distances are inside the ambiguity band, so the user is asked.
      final match = matchOf('۱۲۰ اسنپ', rows);
      expect(match, isA<VoiceLabelAmbiguous>());
      expect(
        (match as VoiceLabelAmbiguous).candidates.map((c) => c.id).toList(),
        ['newer', 'older'],
      );
    });
  });

  group('ambiguity', () {
    test('two rows within 1% of the spoken amount of each other are ambiguous',
        () {
      // 1% of 1,200,000 is 12,000. Distances 10,000 and 20,000 differ by 10,000.
      final rows = [
        row(id: 'a', amountMinor: 1210000),
        row(id: 'b', amountMinor: 1220000),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows);
      expect(match, isA<VoiceLabelAmbiguous>());
      expect((match as VoiceLabelAmbiguous).candidates.length, 2);
    });

    test('a clearly closer row is not ambiguous', () {
      final rows = [
        row(id: 'a', amountMinor: 1200000),
        row(id: 'b', amountMinor: 1260000),
      ];
      expect((matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched).transaction.id,
          'a');
    });

    test('rows in different label states are never ambiguous with each other',
        () {
      final rows = [
        row(id: 'unlabelled', amountMinor: 1220000),
        row(
          id: 'user',
          amountMinor: 1210000,
          merchant: 'اسنپ',
          categoryId: 'transport.ride_hailing',
          level: ClassificationLevel.manual,
        ),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows);
      expect(match, isA<VoiceLabelMatched>());
      expect((match as VoiceLabelMatched).transaction.id, 'unlabelled');
    });

    test('ambiguous candidates are listed newest first', () {
      final rows = [
        row(id: 'old', amountMinor: 1210000, age: const Duration(days: 30)),
        row(id: 'new', amountMinor: 1210000, age: const Duration(days: 1)),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows) as VoiceLabelAmbiguous;
      expect(match.candidates.map((c) => c.id).toList(), ['new', 'old']);
    });
  });

  group('a label the user set', () {
    test('a userRule winner is flagged so the sheet can warn', () {
      final rows = [
        row(
          id: 'user-labelled',
          amountMinor: 1210000,
          merchant: 'کافه آزمون',
          categoryId: 'food.cafe',
          categoryLabelFa: 'کافه',
          level: ClassificationLevel.userRule,
        ),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched;
      expect(match.replacesUserLabel, isTrue);
      expect(match.labelState, LabelState.userLabelled);
    });

    test('a manual winner is flagged too', () {
      final rows = [
        row(
          id: 'manual',
          amountMinor: 1210000,
          merchant: 'کافه آزمون',
          categoryId: 'food.cafe',
          level: ClassificationLevel.manual,
        ),
      ];
      expect((matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched).replacesUserLabel,
          isTrue);
    });

    test('an AI label is replaceable without the warning', () {
      final rows = [
        row(
          id: 'ai',
          amountMinor: 1210000,
          merchant: 'کافه آزمون',
          categoryId: 'food.cafe',
          level: ClassificationLevel.dictionary,
        ),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched;
      expect(match.replacesUserLabel, isFalse);
      expect(match.labelState, LabelState.aiLabelled);
    });

    test('a user-set level with the fallback category still counts unlabelled',
        () {
      final rows = [
        row(
          id: 'fallback',
          amountMinor: 1210000,
          merchant: '',
          level: ClassificationLevel.manual,
        ),
      ];
      final match = matchOf('۱۲۰ اسنپ', rows) as VoiceLabelMatched;
      expect(match.labelState, LabelState.unlabelled);
      expect(match.replacesUserLabel, isFalse);
    });
  });

  group('purity', () {
    test('matching never mutates the list it was given', () {
      final rows = [
        row(id: 'a', amountMinor: 1250000),
        row(id: 'b', amountMinor: 1210000),
      ];
      final order = rows.map((r) => r.id).toList();
      matchOf('۱۲۰ اسنپ', rows);
      expect(rows.map((r) => r.id).toList(), order);
    });
  });
}
