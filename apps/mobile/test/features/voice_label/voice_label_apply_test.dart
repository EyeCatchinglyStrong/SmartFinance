import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/data/merchant_resolver.dart';
import 'package:smartfinance/features/voice_label/data/voice_label_apply.dart';

/// Synthetic rows and merchants only.
class _RecordingFeedbackSink implements VoiceFeedbackSink {
  final List<FeedbackRequest> sent = [];
  final List<String> keys = [];
  bool shouldThrow = false;

  @override
  Future<void> submit(
    FeedbackRequest request, {
    required String idempotencyKey,
  }) async {
    if (shouldThrow) throw StateError('feedback is down');
    sent.add(request);
    keys.add(idempotencyKey);
  }
}

void main() {
  late _RecordingFeedbackSink feedback;
  late VoiceLabelApply apply;

  setUp(() {
    feedback = _RecordingFeedbackSink();
    apply = VoiceLabelApply(feedback: feedback);
  });

  LedgerTransaction unlabelledRow({
    ClassificationLevel level = ClassificationLevel.embedding,
  }) =>
      LedgerTransaction(
        id: 'tx-1',
        accountId: 'acc-1',
        accountTitle: 'کارت آزمایشی',
        merchant: '',
        categoryId: 'other.uncategorized',
        categoryLabelFa: 'دسته‌بندی‌نشده',
        direction: TransactionDirection.debit,
        amountMinor: 1235000,
        occurredAt: DateTime.utc(2026, 12, 5, 8, 20),
        jalaliDayLabel: '۳ روز پیش',
        jalaliDateText: '۳ روز پیش',
        timeText: '۰۸:۲۰',
        source: TransactionSource.sms,
        level: level,
        modelId: 'multilingual-e5-small',
        promptVersion: 'cascade.v1',
        confidencePercent: 41,
      );

  const resolved = MerchantResolution(
    displayName: 'اسنپ',
    merchantKey: 'snapp',
    categoryId: 'transport.ride_hailing',
    categoryLabelFa: 'حمل‌ونقل',
    source: MerchantResolutionSource.interpret,
    modelId: 'multilingual-e5-small-v1',
    promptVersion: 'search.v1',
  );

  group('the local write', () {
    test('sets the merchant, category, level, and confidence', () {
      final before = unlabelledRow();
      final after = VoiceLabelApply.label(before, resolved);

      expect(after.merchant, 'اسنپ');
      expect(after.categoryId, 'transport.ride_hailing');
      expect(after.categoryLabelFa, 'حمل‌ونقل');
      expect(after.level, ClassificationLevel.manual);
      expect(after.confidencePercent, 100);
    });

    test('leaves the amount, direction, account, and time untouched', () {
      final before = unlabelledRow();
      final after = VoiceLabelApply.label(before, resolved);

      expect(after.id, before.id);
      expect(after.amountMinor, before.amountMinor);
      expect(after.direction, before.direction);
      expect(after.accountId, before.accountId);
      expect(after.occurredAt, before.occurredAt);
      expect(after.timeText, before.timeText);
      expect(after.source, before.source);
    });

    test('records which model helped resolve the merchant (INV-6)', () {
      final after = VoiceLabelApply.label(unlabelledRow(), resolved);
      expect(after.modelId, 'multilingual-e5-small-v1');
      expect(after.promptVersion, 'search.v1');
    });

    test('a locally resolved merchant records the on-device provenance', () {
      const local = MerchantResolution(
        displayName: 'اسنپ',
        merchantKey: '',
        categoryId: 'transport.ride_hailing',
        categoryLabelFa: 'حمل‌ونقل',
        source: MerchantResolutionSource.localLedger,
      );
      final after = VoiceLabelApply.label(unlabelledRow(), local);
      expect(after.modelId, VoiceLabelApply.localModelId);
      expect(after.promptVersion, VoiceLabelApply.localPromptVersion);
    });

    test('an unresolved category leaves the row category alone', () {
      final before = unlabelledRow();
      final after = VoiceLabelApply.label(
        before,
        const MerchantResolution.unresolved('نانوایی ناشناس'),
      );
      expect(after.merchant, 'نانوایی ناشناس');
      expect(after.categoryId, before.categoryId);
      expect(after.categoryLabelFa, before.categoryLabelFa);
    });

    test('undo restores merchant, category, level, and confidence', () async {
      final before = unlabelledRow();
      final written = <LedgerTransaction>[];

      final undo = await apply.confirm(
        transaction: before,
        resolution: resolved,
        write: written.add,
        contributionConsent: false,
      );
      expect(written.single.merchant, 'اسنپ');

      undo();
      expect(written.length, 2);
      final restored = written.last;
      expect(restored.merchant, before.merchant);
      expect(restored.categoryId, before.categoryId);
      expect(restored.categoryLabelFa, before.categoryLabelFa);
      expect(restored.level, before.level);
      expect(restored.confidencePercent, before.confidencePercent);
      expect(restored.modelId, before.modelId);
    });
  });

  group('the feedback vote', () {
    test('is sent once, with consent, carrying the correction only', () async {
      await apply.confirm(
        transaction: unlabelledRow(),
        resolution: resolved,
        write: (_) {},
        contributionConsent: true,
      );

      expect(feedback.sent.length, 1);
      final request = feedback.sent.single;
      expect(request.merchantText, 'اسنپ');
      expect(request.merchantKey, 'snapp');
      expect(request.fromCategoryId, 'other.uncategorized');
      expect(request.toCategoryId, 'transport.ride_hailing');
      expect(request.fromLevel, 'retrieval');
      expect(request.taxonomyVersion, 1);

      final body = request.toJson();
      expect(body.containsKey('amount_minor'), isFalse);
      expect(body.containsKey('transaction_id'), isFalse);
      expect(body.containsKey('occurred_at'), isFalse);
      expect(body.containsKey('account_id'), isFalse);
    });

    test('a merchant from the local ledger is scrubbed before it is sent', () async {
      const local = MerchantResolution(
        displayName: 'انتقال به ۶۰۳۷-۹۹۱۲-۳۴۵۶-۷۸۹۳',
        merchantKey: '',
        categoryId: 'transfer.to_person',
        categoryLabelFa: 'انتقال',
        source: MerchantResolutionSource.localLedger,
      );
      LedgerTransaction? written;
      await apply.confirm(
        transaction: unlabelledRow(),
        resolution: local,
        write: (tx) => written = tx,
        contributionConsent: true,
      );

      final request = feedback.sent.single;
      expect(request.merchantText, 'انتقال به [redacted]');
      expect(request.merchantKey, 'انتقال به [redacted]');
      // The user's own copy on the device keeps the full text.
      expect(written!.merchant, local.displayName);
    });

    test('names the level the way the ledger and the server do', () async {
      const names = <ClassificationLevel, String?>{
        // The ledger folds 'none' and 'cache' into this one, so which of the
        // two it was is not known and is left out.
        ClassificationLevel.unclassified: null,
        ClassificationLevel.userRule: 'user_rule',
        ClassificationLevel.deterministic: 'deterministic',
        ClassificationLevel.dictionary: 'dictionary',
        ClassificationLevel.embedding: 'retrieval',
        ClassificationLevel.llm: 'llm',
        ClassificationLevel.manual: 'manual',
      };
      expect(names.keys.toSet(), ClassificationLevel.values.toSet());

      for (final entry in names.entries) {
        feedback.sent.clear();
        await apply.confirm(
          transaction: unlabelledRow(level: entry.key),
          resolution: resolved,
          write: (_) {},
          contributionConsent: true,
        );
        expect(feedback.sent.single.fromLevel, entry.value);
      }
    });

    test('carries a stable Idempotency-Key so a retry cannot double-vote',
        () async {
      final row = unlabelledRow();
      await apply.confirm(
        transaction: row,
        resolution: resolved,
        write: (_) {},
        contributionConsent: true,
      );
      await apply.confirm(
        transaction: row,
        resolution: resolved,
        write: (_) {},
        contributionConsent: true,
      );
      expect(feedback.keys.first, feedback.keys.last);
      expect(feedback.keys.first.length, lessThanOrEqualTo(64));
    });

    test('is not sent without consent', () async {
      await apply.confirm(
        transaction: unlabelledRow(),
        resolution: resolved,
        write: (_) {},
        contributionConsent: false,
      );
      expect(feedback.sent, isEmpty);
    });

    test('is not sent when there is no category to report', () async {
      await apply.confirm(
        transaction: unlabelledRow(),
        resolution: const MerchantResolution.unresolved('نانوایی ناشناس'),
        write: (_) {},
        contributionConsent: true,
      );
      expect(feedback.sent, isEmpty);
    });

    test('a failure never affects the local write', () async {
      feedback.shouldThrow = true;
      final written = <LedgerTransaction>[];

      final undo = await apply.confirm(
        transaction: unlabelledRow(),
        resolution: resolved,
        write: written.add,
        contributionConsent: true,
      );

      expect(written.single.merchant, 'اسنپ');
      expect(undo, isNotNull);
    });
  });
}
