import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/data/voice_label_repository.dart';

/// Every row, phrase and id here is synthetic.
void main() {
  final now = DateTime.utc(2026, 12, 8, 12);

  LedgerTransaction row({
    required String id,
    required int amountMinor,
    String merchant = '',
    String categoryId = 'other.uncategorized',
    ClassificationLevel level = ClassificationLevel.embedding,
    TransactionDirection direction = TransactionDirection.debit,
    Duration age = const Duration(days: 3),
    bool isInternalTransfer = false,
    String note = '',
  }) {
    return LedgerTransaction(
      id: id,
      accountId: 'acc-1',
      accountTitle: 'کارت آزمایشی',
      merchant: merchant,
      categoryId: categoryId,
      categoryLabelFa: 'آزمون',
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
      note: note,
    );
  }

  /// A dio whose adapter answers from [handler] instead of the network.
  ///
  /// The request body is a real FormData, so the multipart encoding is
  /// exercised rather than mocked away.
  ({CoreApiClient api, List<RequestOptions> sent}) client(
    Future<ResponseBody> Function(RequestOptions options) handler,
  ) {
    final sent = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://core.invalid'));
    dio.httpClientAdapter = _StubAdapter((options) {
      sent.add(options);
      return handler(options);
    });
    return (api: CoreApiClient(dio), sent: sent);
  }

  Future<ResponseBody> json(Map<String, Object?> body, {int status = 200}) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  VoiceLabelRepository repo(CoreApiClient api) => VoiceLabelRepository(
        api: api,
        taxonomyVersion: 3,
        clock: () => now,
      );

  group('the shortlist that leaves the device', () {
    test('is capped at 25 rows', () {
      final rows = <LedgerTransaction>[
        for (var i = 0; i < 40; i++)
          row(id: 'tx-$i', amountMinor: 100000 + i, age: Duration(days: i % 30)),
      ];
      final c = client((_) => json(<String, Object?>{}));
      final shortlist = repo(c.api).buildShortlist(rows, now: now);
      expect(shortlist, hasLength(VoiceLabelRepository.maxCandidates));
    });

    test('drops internal transfers and rows outside the window', () {
      final rows = <LedgerTransaction>[
        row(id: 'keep', amountMinor: 1235000),
        row(id: 'transfer', amountMinor: 500000, isInternalTransfer: true),
        row(
          id: 'transfer-direction',
          amountMinor: 500000,
          direction: TransactionDirection.transfer,
        ),
        row(id: 'ancient', amountMinor: 500000, age: const Duration(days: 200)),
      ];
      final c = client((_) => json(<String, Object?>{}));
      final ids =
          repo(c.api).buildShortlist(rows, now: now).map((tx) => tx.id).toList();
      expect(ids, <String>['keep']);
    });

    test('puts unlabelled rows first, newest first within a group', () {
      final rows = <LedgerTransaction>[
        row(
          id: 'user-labelled',
          amountMinor: 100,
          merchant: 'اسنپ',
          categoryId: 'transport.ride_hailing',
          level: ClassificationLevel.manual,
          age: const Duration(days: 1),
        ),
        row(id: 'older-unlabelled', amountMinor: 200, age: const Duration(days: 9)),
        row(id: 'newer-unlabelled', amountMinor: 300, age: const Duration(days: 2)),
      ];
      final c = client((_) => json(<String, Object?>{}));
      final ids =
          repo(c.api).buildShortlist(rows, now: now).map((tx) => tx.id).toList();
      expect(ids, <String>['newer-unlabelled', 'older-unlabelled', 'user-labelled']);
    });
  });

  group('the server path', () {
    test('sends a multipart body and maps the answer onto local rows', () async {
      final unlabelled = row(id: 'tx-1', amountMinor: 1235000, note: 'سفر');
      late RequestOptions seen;
      final c = client((options) {
        seen = options;
        return json(<String, Object?>{
          'transcript': 'صد و بیست اسنپ',
          'outcome': 'matched',
          'proposals': <Object>[
            <String, Object?>{
              'row_id': 'tx-1',
              'merchant_key': 'snapp',
              'merchant_display_fa': 'اسنپ',
              'category_id': 'transport.ride_hailing',
              'confidence': 0.93,
              'replaces_user_label': false,
              'reason_fa': 'نزدیک‌ترین تراکنش بدون برچسب',
            },
          ],
          'spoken_amount_minor': '1200000',
          'spoken_merchant_text': 'اسنپ',
          'level': 'llm',
          'stt_model_id': 'groq.whisper-large-v3',
          'model_id': 'gpt-4o-mini',
          'prompt_version': 'voice_label@1.2.0',
        });
      });

      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[unlabelled],
        transcript: 'صد و بیست اسنپ',
      );

      expect(seen.path, '/v1/voice/label');
      expect(seen.data, isA<FormData>());
      final form = seen.data as FormData;
      expect(form.files.map((f) => f.key), contains('request'));

      expect(result.origin, VoiceLabelOrigin.server);
      expect(result.isMatched, isTrue);
      expect(result.suggestions, hasLength(1));
      expect(result.suggestions.single.transaction.id, 'tx-1');
      expect(result.suggestions.single.categoryId, 'transport.ride_hailing');
      expect(result.suggestions.single.confidence, 0.93);
      // Money arrives as a decimal string and stays an int (INV-7).
      expect(result.spokenAmountMinor, 1200000);
      expect(result.sttModelId, 'groq.whisper-large-v3');
      expect(result.promptVersion, 'voice_label@1.2.0');
    });

    test('sends the audio part when a recording is given', () async {
      late RequestOptions seen;
      final c = client((options) {
        seen = options;
        return json(<String, Object?>{
          'transcript': '',
          'outcome': 'not_found',
          'proposals': <Object>[],
        });
      });

      await repo(c.api).resolve(
        transactions: <LedgerTransaction>[row(id: 'tx-1', amountMinor: 1235000)],
        audio: const VoiceAudioUpload(
          bytes: <int>[1, 2, 3],
          mimeType: 'audio/m4a',
        ),
      );

      final form = seen.data as FormData;
      expect(form.files.map((f) => f.key), containsAll(<String>['request', 'audio']));
    });

    test('drops a proposal for a row it never sent', () async {
      final c = client((_) => json(<String, Object?>{
            'transcript': 'یه چیزی',
            'outcome': 'matched',
            'proposals': <Object>[
              <String, Object?>{'row_id': 'tx-not-ours', 'category_id': 'food.cafe'},
            ],
          }));

      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[row(id: 'tx-1', amountMinor: 1235000)],
        transcript: 'یه چیزی',
      );

      // Nothing to confirm, so the outcome is downgraded rather than shown.
      expect(result.suggestions, isEmpty);
      expect(result.outcome, 'not_found');
    });

    test('a row the user labelled is flagged even when the server forgets', () async {
      final userLabelled = row(
        id: 'tx-1',
        amountMinor: 1235000,
        merchant: 'اسنپ',
        categoryId: 'transport.ride_hailing',
        level: ClassificationLevel.manual,
      );
      final c = client((_) => json(<String, Object?>{
            'transcript': 'اسنپ',
            'outcome': 'matched',
            'proposals': <Object>[
              <String, Object?>{
                'row_id': 'tx-1',
                'category_id': 'transport.ride_hailing',
                'replaces_user_label': false,
              },
            ],
          }));

      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[userLabelled],
        transcript: 'اسنپ',
      );
      expect(result.suggestions.single.replacesUserLabel, isTrue);
    });
  });

  group('what goes over the wire', () {
    /// The JSON part of a request that carried no recording.
    Map<String, dynamic> sentJson(RequestOptions options) {
      final body = options.extra['body'] as String;
      return jsonDecode(body.substring(body.indexOf('{'), body.lastIndexOf('}') + 1))
          as Map<String, dynamic>;
    }

    Future<RequestOptions> sentFor(
      LedgerTransaction tx, {
      String transcript = '۱۲۰ اسنپ',
      DateTime Function()? clock,
    }) async {
      final c = client((_) => json(<String, Object?>{'outcome': 'not_found'}));
      await VoiceLabelRepository(
        api: c.api,
        taxonomyVersion: 3,
        clock: clock ?? () => now,
      ).resolve(transactions: <LedgerTransaction>[tx], transcript: transcript);
      return c.sent.single;
    }

    test('the device clock carries its offset, or core refuses it', () async {
      // DateTime.now() is local, and a local toIso8601String has no offset.
      final local = DateTime(2026, 12, 8, 15, 30);
      final sent = sentJson(await sentFor(
        row(id: 'tx-1', amountMinor: 1235000),
        clock: () => local,
      ));
      expect(sent['now'], matches(RegExp(r'(Z|[+-]\d\d:\d\d)$')));
      expect(DateTime.parse(sent['now'] as String).isAtSameMomentAs(local), isTrue);
    });

    test('merchant, note and transcript are scrubbed on the device', () async {
      final sent = await sentFor(
        row(
          id: 'tx-1',
          amountMinor: 1235000,
          merchant: 'انتقال به ۶۰۳۷-۹۹۱۲-۳۴۵۶-۷۸۹۳',
          note: 'تماس با ۰۹۱۲۱۲۳۴۵۶۷',
        ),
        transcript: '۱۲۰ به کارت ۶۰۳۷۹۹۱۲۳۴۵۶۷۸۹۳',
      );
      final request = sentJson(sent);
      final candidate = (request['candidates'] as List<dynamic>).single as Map<String, dynamic>;
      expect(candidate['merchant_display'], 'انتقال به [redacted]');
      expect(candidate['note'], 'تماس با [redacted]');
      expect(request['transcript'], startsWith('120 به کارت [redacted]'));
      expect(sent.extra['body'], isNot(anyOf(contains('6037'), contains('912123'), contains('۶۰۳۷'))));
    });

    test('long text is cut to the contract limits, not refused', () async {
      final request = sentJson(await sentFor(
        row(id: 'tx-1', amountMinor: 1235000, merchant: 'م' * 200, note: 'ی' * 500),
        transcript: 'اسنپ ' * 200,
      ));
      final candidate = (request['candidates'] as List<dynamic>).single as Map<String, dynamic>;
      expect((candidate['merchant_display'] as String).runes, hasLength(120));
      expect((candidate['note'] as String).runes, hasLength(120));
      expect((request['transcript'] as String).runes.length, lessThanOrEqualTo(300));
    });

    test('the app waits longer than core allows a voice call', () async {
      final sent = await sentFor(row(id: 'tx-1', amountMinor: 1235000));
      expect(sent.receiveTimeout, greaterThan(const Duration(seconds: 25)));
    });
  });

  group('the on-device fallback', () {
    test('answers from the local ledger when core-api fails', () async {
      final unlabelled = row(id: 'tx-1', amountMinor: 1235000);
      final c = client((_) async => throw const SocketLikeFailure());

      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[unlabelled],
        transcript: '۱۲۰ اسنپ',
      );

      expect(result.origin, VoiceLabelOrigin.onDevice);
      expect(result.isMatched, isTrue);
      expect(result.suggestions.single.transaction.id, 'tx-1');
      // The local path has no catalog, so it names the row but not a category.
      expect(result.suggestions.single.categoryId, isEmpty);
      expect(result.level, 'none');
    });

    test('falls back on a 503 as well as on an outage', () async {
      final c = client((_) => json(<String, Object?>{}, status: 503));
      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[row(id: 'tx-1', amountMinor: 1235000)],
        transcript: '۱۲۰ اسنپ',
      );
      expect(result.origin, VoiceLabelOrigin.onDevice);
      expect(result.isMatched, isTrue);
    });

    test('reports not_understood for a recording it cannot transcribe', () async {
      final c = client((_) async => throw const SocketLikeFailure());
      final result = await repo(c.api).resolve(
        transactions: <LedgerTransaction>[row(id: 'tx-1', amountMinor: 1235000)],
        audio: const VoiceAudioUpload(bytes: <int>[1], mimeType: 'audio/m4a'),
      );
      // There is no speech recognition on the device, so with no transcript
      // there is nothing to match: say so rather than guess.
      expect(result.origin, VoiceLabelOrigin.onDevice);
      expect(result.outcome, 'not_understood');
      expect(result.suggestions, isEmpty);
    });

    test('an empty ledger never reaches the network', () async {
      final c = client((_) => json(<String, Object?>{}));
      final result = await repo(c.api).resolve(
        transactions: const <LedgerTransaction>[],
        transcript: '۱۲۰ اسنپ',
      );
      expect(c.sent, isEmpty);
      expect(result.origin, VoiceLabelOrigin.onDevice);
      expect(result.outcome, 'not_found');
    });
  });
}

/// Stands in for a transport failure without depending on dart:io in a test.
class SocketLikeFailure implements Exception {
  const SocketLikeFailure();
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Read the body so the multipart encoding actually runs and can be checked.
    if (requestStream != null) {
      final bytes = await requestStream.expand((chunk) => chunk).toList();
      options.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}
