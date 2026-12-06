import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

class _RecordingHttpAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  late int nextStatusCode;
  Object? nextBody;
  Map<String, List<String>> nextHeaders = const <String, List<String>>{
    Headers.contentTypeHeader: <String>['application/json'],
  };

  void enqueueJson(
    Object? body, {
    int statusCode = 200,
    Map<String, List<String>>? headers,
  }) {
    nextBody = body;
    nextStatusCode = statusCode;
    nextHeaders = <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
      ...?headers,
    };
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    final payload = nextBody == null ? '' : jsonEncode(nextBody);
    return ResponseBody.fromString(
      payload,
      nextStatusCode,
      headers: nextHeaders,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingHttpAdapter adapter;
  late CoreApiClient client;

  setUp(() {
    adapter = _RecordingHttpAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://demo.smartfinance.ir'))
      ..httpClientAdapter = adapter;
    client = CoreApiClient(dio);
  });

  test('auth & device endpoints serialize/deserialize per openapi.yaml',
      () async {
    adapter.enqueueJson(<String, Object>{
      'nonce': 'abc123',
      'expires_at': '2026-12-04T12:00:00Z',
    });
    final challenge = await client.createDeviceChallenge();
    expect(adapter.lastRequest?.method, 'POST');
    expect(adapter.lastRequest?.path, '/v1/devices/challenge');
    expect(challenge.nonce, 'abc123');

    adapter.enqueueJson(
      <String, Object>{
        'device_id': '0193a1b2-0000-7000-8000-000000000001',
        'tokens': <String, Object>{
          'access_token': 'acc-1',
          'token_type': 'Bearer',
          'expires_in': 900,
          'refresh_token': 'ref-1',
        },
      },
      statusCode: 201,
    );
    final reg = await client.registerDevice(
      const RegisterDeviceRequest(
        publicKey: 'pk',
        nonce: 'abc123',
        signature: 'sig',
        platform: 'android',
        appVersion: '0.1.0',
      ),
    );
    expect(adapter.lastRequest?.path, '/v1/devices/register');
    expect(reg.deviceId, '0193a1b2-0000-7000-8000-000000000001');
    expect(reg.tokens.accessToken, 'acc-1');

    adapter.enqueueJson(<String, Object>{
      'access_token': 'acc-2',
      'token_type': 'Bearer',
      'expires_in': 900,
      'refresh_token': 'ref-2',
    });
    final refreshed = await client.refreshToken('ref-1');
    expect(adapter.lastRequest?.path, '/v1/auth/token/refresh');
    expect(refreshed.refreshToken, 'ref-2');

    adapter.enqueueJson(
      <String, Object>{
        'expires_in': 120,
        'resend_after': 60,
        'channel': 'sms',
      },
      statusCode: 202,
    );
    final otpSend = await client.sendOtp(
      const SendOtpRequest(
        phone: '+989123456789',
        channel: 'sms',
        captcha: 'fake-captcha',
      ),
    );
    expect(adapter.lastRequest?.path, '/v1/auth/otp/send');
    expect(otpSend.expiresIn, 120);
    expect(otpSend.channel, 'sms');

    adapter.enqueueJson(<String, Object>{
      'user': <String, Object>{
        'id': '0193a1b2-0000-7000-8000-000000000099',
        'masked_phone': '0912***6789',
        'role': 'user',
        'linked_devices': 1,
      },
      'tokens': <String, Object>{
        'access_token': 'user-acc',
        'token_type': 'Bearer',
        'expires_in': 900,
        'refresh_token': 'user-ref',
      },
      'is_new_user': true,
    });
    final otpVerify = await client.verifyOtp(
      const VerifyOtpRequest(phone: '+989123456789', code: '48213'),
    );
    expect(adapter.lastRequest?.path, '/v1/auth/otp/verify');
    expect(otpVerify.user.role, 'user');
    expect(otpVerify.isNewUser, isTrue);

    adapter.enqueueJson(<String, Object>{
      'algorithm': 'SHA-256',
      'challenge': 'abc',
      'maxnumber': 100000,
      'salt': 's1?expires=1762441500',
      'signature': 'sig',
    });
    final captcha = await client.getCaptcha();
    expect(adapter.lastRequest?.path, '/v1/auth/captcha');
    expect(captcha.maxNumber, 100000);

    adapter.enqueueJson(<String, Object>{
      'id': '0193a1b2-0000-7000-8000-000000000099',
      'masked_phone': '0912***6789',
      'role': 'user',
      'linked_devices': 1,
    });
    final me = await client.getMe();
    expect(adapter.lastRequest?.path, '/v1/me');
    expect(me.maskedPhone, '0912***6789');

    adapter.enqueueJson(null, statusCode: 204);
    await client.logout();
    expect(adapter.lastRequest?.path, '/v1/auth/logout');
  });

  test('catalog endpoints handle 200 ETag and 304 Not Modified', () async {
    adapter.enqueueJson(
      <String, Object>{
        'taxonomy_version': 1,
        'id_mapping': <Object>[],
        'categories': <Object>[
          <String, Object?>{
            'id': 'food.groceries',
            'parent_id': 'food',
            'label_fa': 'خوراک و سوپرمارکت',
            'label_en': 'Groceries',
            'icon': 'local_grocery_store',
            'color_token': 'stamp-green',
            'kind': 'expense',
            'sort_order': 0,
          },
        ],
      },
      headers: <String, List<String>>{
        'etag': <String>['"tax-v1"'],
      },
    );
    final tax = await client.getTaxonomy(ifNoneMatch: '"tax-v0"');
    expect(adapter.lastRequest?.headers['If-None-Match'], '"tax-v0"');
    expect(tax?.taxonomyVersion, 1);
    expect(tax?.etag, '"tax-v1"');
    expect(tax?.categories.single.id, 'food.groceries');

    adapter.enqueueJson(null, statusCode: 304);
    expect(await client.getTaxonomy(ifNoneMatch: '"tax-v1"'), isNull);

    adapter.enqueueJson(<String, Object>{
      'bundle_version': 2,
      'taxonomy_version': 1,
      'key_id': 'catalog-2026-a',
      'signature': 'sig',
      'published_at': '2026-11-20T08:00:00Z',
      'bundle': 'eyJidW5kbGVfdmVyc2lvbiI6Mn0',
    });
    final bundle = await client.getTemplateBundle(since: 1);
    expect(adapter.lastRequest?.queryParameters['since'], 1);
    expect(bundle?.bundleVersion, 2);

    adapter.enqueueJson(<String, Object?>{
      'dictionary_version': 5,
      'next_page_token': null,
      'entries': <Object>[
        <String, Object>{
          'merchant_key': 'اسنپ فود',
          'display_name_fa': 'اسنپ‌فود',
          'category_id': 'food.delivery',
          'aliases': <String>['snappfood'],
          'removed': false,
        },
      ],
    });
    final dict = await client.getMerchantDictionary(since: 4);
    expect(dict?.dictionaryVersion, 5);
    expect(dict?.entries.single.categoryId, 'food.delivery');
  });

  test('classify, feedback, and search interpret preserve provenance & int64',
      () async {
    adapter.enqueueJson(<String, Object>{
      'predictions': <Object>[
        <String, Object>{
          'item_id': 'a1',
          'category_id': 'food.groceries',
          'confidence': 0.91,
          'level': 'retrieval',
          'model_id': 'multilingual-e5-small@onnx-v1',
          'prompt_version': '',
          'alternatives': <Object>[
            <String, Object>{'category_id': 'shopping.online', 'confidence': 0.06},
          ],
        },
      ],
    });
    final classifyResp = await client.classify(
      const ClassifyRequest(
        taxonomyVersion: 1,
        items: <ClassifyItemDto>[
          ClassifyItemDto(
            itemId: 'a1',
            merchantText: 'هایپراستار ارم',
            merchantKey: 'هایپراستار ارم',
            direction: 'debit',
            amountBucket: 5,
            bankId: 'bank-saman',
            txnType: 'purchase',
          ),
        ],
      ),
      idempotencyKey: 'idem-cls-1',
    );
    expect(adapter.lastRequest?.headers['Idempotency-Key'], 'idem-cls-1');
    expect(classifyResp.predictions.single.level, 'retrieval');
    expect(classifyResp.predictions.single.confidence, 0.91);

    adapter.enqueueJson(null, statusCode: 202);
    await client.submitFeedback(
      const FeedbackRequest(
        merchantText: 'کافه ونوس',
        merchantKey: 'کافه ونوس',
        fromCategoryId: 'food.groceries',
        toCategoryId: 'food.cafe',
        fromLevel: 'llm',
        modelRef: 'gpt-4o-mini/classify.v3',
        taxonomyVersion: 1,
      ),
      idempotencyKey: 'idem-fb-1',
    );
    expect(adapter.lastRequest?.path, '/v1/feedback');
    expect(adapter.lastRequest?.headers['Idempotency-Key'], 'idem-fb-1');

    adapter.enqueueJson(<String, Object>{
      'filter': <String, Object>{
        'category_ids': <String>['food.cafe'],
        'merchants': <Object>[],
        'direction': 'debit',
        'jalali_from': '1405-07-01',
        'jalali_to': '1405-07-30',
        'amount_min_minor': '2000000',
        'amount_max_minor': '0',
        'text_terms': <String>['قهوه'],
      },
      'explanation_fa': 'کافه و رستوران، مهر ۱۴۰۵',
      'confidence': 0.86,
      'model_id': 'gpt-4o-mini',
      'prompt_version': 'search.v1',
    });
    final searchResp = await client.interpretSearch(
      const InterpretRequest(
        query: 'قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان',
        todayJalali: '1405-08-15',
        taxonomyVersion: 1,
      ),
    );
    expect(searchResp.filter.amountMinMinor, 2000000);
    expect(searchResp.filter.amountMinMinor, isA<int>());
    expect(searchResp.filter.categoryIds, <String>['food.cafe']);
  });

  test('crypto balances and prices parse int64 minor units and stale header',
      () async {
    adapter.enqueueJson(
      <String, Object>{
        'results': <Object>[
          <String, Object>{
            'index': 0,
            'status': 'ok',
            'is_stale': false,
            'fetched_at': '2026-11-06T15:00:00Z',
            'assets': <Object>[
              <String, Object?>{
                'symbol': 'USDT',
                'contract_address': 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t',
                'balance_raw': '371000000',
                'decimals': 6,
              },
            ],
          },
        ],
      },
      headers: <String, List<String>>{
        'x-cache-stale': <String>['true'],
      },
    );
    final balResp = await client.getCryptoBalances(
      const <CryptoWalletRefDto>[
        CryptoWalletRefDto(
          chain: 'tron',
          network: 'tron',
          address: 'T9yD14Nj9j7xAB4dbGeiX9h8unkKHxuWwb',
        ),
      ],
    );
    expect(adapter.lastRequest?.path, '/v1/crypto/balances');
    expect(balResp.cacheStaleHeader, isTrue);
    expect(balResp.results.single.assets.single.symbol, 'USDT');

    adapter.enqueueJson(<String, Object>{
      'usdt_irr_minor': '6725000',
      'is_stale': false,
      'priced_at': '2026-11-06T15:00:00Z',
      'prices': <Object>[
        <String, Object>{
          'symbol': 'USDT',
          'usd_cents': '100',
          'irr_minor': '6725000',
          'change_24h_bp': 0,
        },
      ],
    });
    final priceResp = await client.getCryptoPrices(const <String>['BTC', 'USDT']);
    expect(adapter.lastRequest?.path, '/v1/crypto/prices');
    expect(adapter.lastRequest?.queryParameters['symbols'], 'BTC,USDT');
    expect(priceResp.usdtIrrMinor, 6725000);
    expect(priceResp.prices.single.irrMinor, isA<int>());
  });
}
