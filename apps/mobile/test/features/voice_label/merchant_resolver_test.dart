import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/voice_label/data/merchant_resolver.dart';

/// Synthetic merchants and amounts throughout.
class _FakeAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  String? lastBody;
  Object? nextBody;
  int nextStatusCode = 200;
  Duration delay = Duration.zero;
  bool throwConnectionError = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    lastBody = options.data == null ? null : jsonEncode(options.data);
    if (throwConnectionError) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return ResponseBody.fromString(
      nextBody == null ? '' : jsonEncode(nextBody),
      nextStatusCode,
      headers: const {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late MerchantResolver resolver;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    resolver = MerchantResolver(dio, timeout: const Duration(milliseconds: 200));
  });

  LedgerTransaction row({
    required String merchant,
    required String categoryId,
    required String categoryLabelFa,
  }) {
    return LedgerTransaction(
      id: 'tx-${merchant.hashCode}',
      accountId: 'acc-1',
      accountTitle: 'کارت آزمایشی',
      merchant: merchant,
      categoryId: categoryId,
      categoryLabelFa: categoryLabelFa,
      direction: TransactionDirection.debit,
      amountMinor: 1150000,
      occurredAt: DateTime.utc(2026, 12, 1),
      jalaliDayLabel: 'آزمون',
      jalaliDateText: 'آزمون',
      timeText: '۱۰:۰۰',
      source: TransactionSource.sms,
      level: ClassificationLevel.dictionary,
      modelId: 'test',
      promptVersion: 'test',
      confidencePercent: 90,
    );
  }

  Map<String, Object?> interpretBody({
    List<Map<String, Object?>> merchants = const [],
    List<String> categoryIds = const [],
  }) {
    return {
      'filter': {
        'category_ids': categoryIds,
        'merchants': merchants,
        'direction': 'debit',
        'text_terms': <String>[],
      },
      'explanation_fa': 'اسنپ',
      'confidence': 0.91,
      'model_id': 'multilingual-e5-small-v1',
      'prompt_version': 'search.v1',
    };
  }

  group('resolving through /v1/search/interpret', () {
    test('uses the top merchant with its key, name, and category', () async {
      adapter.nextBody = interpretBody(
        merchants: [
          {
            'merchant_key': 'snapp',
            'display_name_fa': 'اسنپ',
            'score': 0.97,
            'category_id': 'transport.ride_hailing',
          },
          {
            'merchant_key': 'snappfood',
            'display_name_fa': 'اسنپ فود',
            'score': 0.91,
            'category_id': 'food.delivery',
          },
        ],
        categoryIds: ['transport.ride_hailing'],
      );

      final resolution = await resolver.resolve('اسنپ', localTransactions: const []);

      expect(resolution.source, MerchantResolutionSource.interpret);
      expect(resolution.merchantKey, 'snapp');
      expect(resolution.displayName, 'اسنپ');
      expect(resolution.categoryId, 'transport.ride_hailing');
      expect(resolution.modelId, 'multilingual-e5-small-v1');
      expect(resolution.promptVersion, 'search.v1');
    });

    test('calls the core-api endpoint, never the AI service', () async {
      adapter.nextBody = interpretBody(
        merchants: [
          {
            'merchant_key': 'snapp',
            'display_name_fa': 'اسنپ',
            'score': 0.97,
            'category_id': 'transport.ride_hailing',
          },
        ],
      );
      await resolver.resolve('اسنپ', localTransactions: const []);
      expect(adapter.lastRequest!.path, '/v1/search/interpret');
      expect(adapter.lastRequest!.method, 'POST');
    });

    test('sends the token only — no amount, row, account, or date', () async {
      adapter.nextBody = interpretBody();
      await resolver.resolve('اسنپ', localTransactions: const []);

      final body = jsonDecode(adapter.lastBody!) as Map<String, dynamic>;
      expect(body.keys.toSet(),
          {'query', 'locale', 'today_jalali', 'taxonomy_version'});
      expect(body['query'], 'اسنپ');
      final serialized = adapter.lastBody!;
      expect(serialized.contains('1235000'), isFalse);
      expect(serialized.contains('amount'), isFalse);
      expect(serialized.contains('transaction'), isFalse);
    });

    test('scrubs a card number, an IBAN, and a phone number out of the token',
        () async {
      adapter.nextBody = interpretBody();
      await resolver.resolve(
        'کافه 6037 9977 1234 5678 IR820540102680020817909002 09123456789',
        localTransactions: const [],
      );
      final body = jsonDecode(adapter.lastBody!) as Map<String, dynamic>;
      final query = body['query'] as String;
      expect(query.contains('6037'), isFalse);
      expect(query.contains('IR82'), isFalse);
      expect(query.contains('0912'), isFalse);
      expect(query, contains('کافه'));
    });

    test('a merchant with no category still resolves its name', () async {
      adapter.nextBody = interpretBody(
        merchants: [
          {'merchant_key': 'unknown', 'display_name_fa': 'فروشگاه آزمون', 'score': 0.93},
        ],
      );
      final resolution =
          await resolver.resolve('فروشگاه آزمون', localTransactions: const []);
      expect(resolution.source, MerchantResolutionSource.interpret);
      expect(resolution.displayName, 'فروشگاه آزمون');
      expect(resolution.categoryId, isEmpty);
    });
  });

  group('falling back without the network', () {
    final ledger = [
      row(
        merchant: 'اسنپ',
        categoryId: 'transport.ride_hailing',
        categoryLabelFa: 'حمل‌ونقل',
      ),
      row(
        merchant: 'کافه آزمون',
        categoryId: 'food.cafe',
        categoryLabelFa: 'کافه',
      ),
    ];

    test('an empty merchant list falls back to the local ledger', () async {
      adapter.nextBody = interpretBody();
      final resolution =
          await resolver.resolve('اسنپ', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.localLedger);
      expect(resolution.displayName, 'اسنپ');
      expect(resolution.categoryId, 'transport.ride_hailing');
      expect(resolution.categoryLabelFa, 'حمل‌ونقل');
    });

    test('a 503 falls back to the local ledger', () async {
      adapter.nextStatusCode = 503;
      adapter.nextBody = {'title': 'unavailable'};
      final resolution =
          await resolver.resolve('کافه آزمون', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.localLedger);
      expect(resolution.categoryId, 'food.cafe');
    });

    test('being offline falls back to the local ledger', () async {
      adapter.throwConnectionError = true;
      final resolution =
          await resolver.resolve('اسنپ', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.localLedger);
      expect(resolution.categoryId, 'transport.ride_hailing');
    });

    test('a slow server times out and falls back', () async {
      adapter.delay = const Duration(seconds: 2);
      adapter.nextBody = interpretBody();
      final resolution =
          await resolver.resolve('اسنپ', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.localLedger);
    }, timeout: const Timeout(Duration(seconds: 10)));

    test('a partial spoken name matches a ledger merchant', () async {
      adapter.throwConnectionError = true;
      final resolution =
          await resolver.resolve('کافه', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.localLedger);
      expect(resolution.displayName, 'کافه آزمون');
    });

    test('nothing anywhere leaves the token as the merchant and no category',
        () async {
      adapter.throwConnectionError = true;
      final resolution = await resolver
          .resolve('نانوایی ناشناس', localTransactions: ledger);
      expect(resolution.source, MerchantResolutionSource.unresolved);
      expect(resolution.displayName, 'نانوایی ناشناس');
      expect(resolution.categoryId, isEmpty);
      expect(resolution.merchantKey, isEmpty);
    });

    test('a one-character token never reaches the network', () async {
      adapter.nextBody = interpretBody();
      final resolution = await resolver.resolve('ا', localTransactions: ledger);
      expect(adapter.lastRequest, isNull);
      expect(resolution.source, MerchantResolutionSource.unresolved);
    });
  });
}
