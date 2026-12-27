import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/data/merchant_resolver.dart';
import 'package:smartfinance/features/voice_label/data/voice_label_apply.dart';
import 'package:smartfinance/features/voice_label/domain/voice_amount_parser.dart';
import 'package:smartfinance/features/voice_label/domain/voice_label_matcher.dart';
import 'package:smartfinance/features/voice_label/domain/voice_utterance.dart';

/// End-to-end over everything below the UI: transcript in, labelled row out.
///
/// The transcript stands in for what the on-device recogniser produces; the
/// recogniser itself is the one piece this test does not drive, because it is a
/// platform plugin and its screen is still waiting on design approval.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.body);

  final Object body;
  final List<String> requestedPaths = [];
  final List<String> bodies = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedPaths.add(options.path);
    bodies.add(options.data == null ? '' : jsonEncode(options.data));
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: const {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RecordingFeedbackSink implements VoiceFeedbackSink {
  final List<FeedbackRequest> sent = [];

  @override
  Future<void> submit(
    FeedbackRequest request, {
    required String idempotencyKey,
  }) async =>
      sent.add(request);
}

void main() {
  test('«۱۲۰ اسنپ» labels the ۱۲۳٫۵۰۰ row in the seeded ledger', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(ledgerProvider.notifier);

    // The seeded ledger holds exactly one unlabelled ۱۲۳٫۵۰۰ تومان debit, and
    // also an already-labelled اسنپ debit of ۱۱۵٫۰۰۰ that sits closer to
    // nothing but the spoken number.
    final before = container.read(ledgerProvider).transactions;
    final target = before.firstWhere((t) => t.amountMinor == 1235000);
    expect(target.merchant, isEmpty);
    expect(target.categoryId, 'other.uncategorized');
    expect(before.any((t) => t.amountMinor == 1150000 && t.merchant == 'اسنپ'),
        isTrue);

    // 1. The recogniser's transcript becomes an amount and a merchant token.
    final parsed = VoiceAmountParser.parse('۱۲۰ اسنپ');
    expect(parsed, isA<ParsedVoiceLabel>());
    final utterance = parsed as ParsedVoiceLabel;
    expect(utterance.amountMinor, 1200000);
    expect(utterance.currency, 'IRR');
    expect(utterance.merchantToken, 'اسنپ');

    // 2. The amount resolves to one row — the unlabelled one.
    final match = VoiceLabelMatcher.match(
      parsed: utterance,
      transactions: before,
      now: DateTime.now(),
    );
    expect(match, isA<VoiceLabelMatched>());
    final matched = match as VoiceLabelMatched;
    expect(matched.transaction.id, target.id);
    expect(matched.replacesUserLabel, isFalse);
    expect(matched.labelState, LabelState.unlabelled);

    // 3. The merchant token — and nothing else — resolves through core-api.
    final adapter = _StubAdapter({
      'filter': {
        'category_ids': ['transport.ride_hailing'],
        'merchants': [
          {
            'merchant_key': 'snapp',
            'display_name_fa': 'اسنپ',
            'score': 0.97,
            'category_id': 'transport.ride_hailing',
          },
        ],
        'direction': 'debit',
        'text_terms': <String>[],
      },
      'explanation_fa': 'حمل‌ونقل',
      'confidence': 0.93,
      'model_id': 'multilingual-e5-small-v1',
      'prompt_version': 'search.v1',
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    final resolution = await MerchantResolver(dio)
        .resolve(utterance.merchantToken, localTransactions: before);
    expect(resolution.source, MerchantResolutionSource.interpret);
    expect(resolution.displayName, 'اسنپ');
    expect(resolution.categoryId, 'transport.ride_hailing');

    // 4. The user confirms, and the label is written on the device.
    final feedback = _RecordingFeedbackSink();
    final undo = await VoiceLabelApply(feedback: feedback).confirm(
      transaction: matched.transaction,
      resolution: resolution,
      write: notifier.updateTransaction,
      contributionConsent: true,
    );

    final labelled = container.read(ledgerProvider).findById(target.id)!;
    expect(labelled.merchant, 'اسنپ');
    expect(labelled.categoryId, 'transport.ride_hailing');
    expect(labelled.level, ClassificationLevel.manual);
    expect(labelled.confidencePercent, 100);
    expect(labelled.amountMinor, 1235000);
    expect(labelled.occurredAt, target.occurredAt);
    expect(labelled.accountId, target.accountId);

    // The already-labelled اسنپ row was not touched.
    final untouched = container
        .read(ledgerProvider)
        .transactions
        .firstWhere((t) => t.amountMinor == 1150000);
    expect(untouched.level, ClassificationLevel.dictionary);

    // Nothing was created or deleted.
    expect(container.read(ledgerProvider).transactions.length, before.length);

    // 5. Only the two permitted requests left the device, and only the token.
    expect(adapter.requestedPaths, ['/v1/search/interpret']);
    expect(adapter.bodies.single.contains('1235000'), isFalse);
    expect(adapter.bodies.single.contains('1200000'), isFalse);
    expect(adapter.bodies.single.contains(target.id), isFalse);
    expect(feedback.sent.single.toCategoryId, 'transport.ride_hailing');
    expect(feedback.sent.single.toJson().containsKey('amount_minor'), isFalse);

    // 6. Undo puts the row back exactly as it was.
    undo();
    final restored = container.read(ledgerProvider).findById(target.id)!;
    expect(restored.merchant, isEmpty);
    expect(restored.categoryId, 'other.uncategorized');
    expect(restored.level, ClassificationLevel.embedding);
    expect(restored.confidencePercent, 41);
  });

  test('offline, the same transcript still labels the row from local merchants',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(ledgerProvider.notifier);
    final before = container.read(ledgerProvider).transactions;
    final target = before.firstWhere((t) => t.amountMinor == 1235000);

    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _OfflineAdapter();

    final utterance = VoiceAmountParser.parse('۱۲۰ اسنپ') as ParsedVoiceLabel;
    final matched = VoiceLabelMatcher.match(
      parsed: utterance,
      transactions: before,
      now: DateTime.now(),
    ) as VoiceLabelMatched;
    final resolution = await MerchantResolver(dio)
        .resolve(utterance.merchantToken, localTransactions: before);

    expect(resolution.source, MerchantResolutionSource.localLedger);
    expect(resolution.displayName, 'اسنپ');
    expect(resolution.categoryId, 'transport');

    await VoiceLabelApply(feedback: _RecordingFeedbackSink()).confirm(
      transaction: matched.transaction,
      resolution: resolution,
      write: notifier.updateTransaction,
      contributionConsent: false,
    );

    final labelled = container.read(ledgerProvider).findById(target.id)!;
    expect(labelled.merchant, 'اسنپ');
    expect(labelled.categoryId, 'transport');
    expect(labelled.modelId, VoiceLabelApply.localModelId);
  });
}

class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}
