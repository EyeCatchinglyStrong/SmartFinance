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

  test('017 account and device deletion endpoints match openapi.yaml', () async {
    adapter.enqueueJson(null, statusCode: 204);
    await client.deleteMe();
    expect(adapter.lastRequest?.method, 'DELETE');
    expect(adapter.lastRequest?.path, '/v1/me');

    adapter.enqueueJson(null, statusCode: 204);
    await client.deleteMyDevice(deleteLinkedUser: true);
    expect(adapter.lastRequest?.method, 'DELETE');
    expect(adapter.lastRequest?.path, '/v1/devices/me');
    expect(adapter.lastRequest?.queryParameters['delete_linked_user'], isTrue);
  });

  test('016 sync & dashboard summary endpoints serialize/deserialize per openapi.yaml',
      () async {
    adapter.enqueueJson(<String, Object?>{
      'has_replica': true,
      'record_count': 2412,
      'last_push_at': '2026-11-15T15:00:00Z',
      'syncing_devices_30d': 1,
      'server_cursor': '98231',
    });
    final status = await client.getSyncStatus();
    expect(adapter.lastRequest?.method, 'GET');
    expect(adapter.lastRequest?.path, '/v1/sync/status');
    expect(status.hasReplica, isTrue);
    expect(status.recordCount, 2412);
    expect(status.serverCursor, '98231');

    adapter.enqueueJson(<String, Object>{
      'results': <Object>[
        <String, Object>{
          'id': '0193c000-0000-7000-8000-000000000101',
          'status': 'applied',
          'server_seq': '98232',
        },
      ],
      'server_cursor': '98232',
    });
    final pushResp = await client.syncPush(
      SyncPushRequest(
        deviceId: '0193a1b2-0000-7000-8000-00000000d001',
        records: <SyncRecordDto>[
          SyncRecordDto(
            table: 'transactions',
            id: '0193c000-0000-7000-8000-000000000101',
            version: 3,
            updatedAt: DateTime.parse('2026-11-15T14:59:00Z'),
            fields: const <String, Object?>{'amount_minor': '2840000'},
          ),
        ],
      ),
      idempotencyKey: 'sync-key-1',
    );
    expect(adapter.lastRequest?.method, 'POST');
    expect(adapter.lastRequest?.path, '/v1/sync/push');
    expect(adapter.lastRequest?.headers['Idempotency-Key'], 'sync-key-1');
    expect(pushResp.results.single.status, 'applied');

    adapter.enqueueJson(<String, Object>{
      'records': <Object>[
        <String, Object?>{
          'table': 'budgets',
          'id': '0193c000-0000-7000-8000-000000000201',
          'version': 1,
          'updated_at': '2026-11-14T10:00:00Z',
          'deleted_at': null,
          'server_seq': '98101',
          'fields': <String, Object?>{'limit_amount_minor': '10000000'},
        },
      ],
      'next_cursor': '98101',
      'has_more': false,
    });
    final pullResp = await client.syncPull(cursor: '98100', limit: 100);
    expect(adapter.lastRequest?.path, '/v1/sync/pull');
    expect(adapter.lastRequest?.queryParameters['cursor'], '98100');
    expect(pullResp.records.single.serverSeq, '98101');
    expect(pullResp.hasMore, isFalse);

    adapter.enqueueJson(null, statusCode: 204);
    await client.deleteSyncReplica();
    expect(adapter.lastRequest?.method, 'DELETE');
    expect(adapter.lastRequest?.path, '/v1/sync/replica');

    adapter.enqueueJson(<String, Object>{
      'month': 140308,
      'currency': 'IRR',
      'income_minor': '85000000',
      'expense_minor': '51400000',
      'categories': <Object>[
        <String, Object>{
          'category_id': 'food.groceries',
          'expense_minor': '19532000',
          'count': 41,
        },
      ],
    });
    final summary = await client.getDashboardSummary(140308);
    expect(adapter.lastRequest?.path, '/v1/dashboard/summary');
    expect(summary.incomeMinor, 85000000);
    expect(summary.expenseMinor, 51400000);
    expect(summary.categories.single.expenseMinor, 19532000);
  });

  test('013 spaces endpoints serialize/deserialize per openapi.yaml', () async {
    adapter.enqueueJson(<String, Object>{
      'total_balance_minor': '1850000',
      'spaces': <Object>[
        <String, Object>{
          'id': '0193b000-0000-7000-8000-000000000001',
          'name': 'سفر شمال',
          'member_count': 4,
          'my_balance_minor': '2100000',
          'total_spent_minor': '12400000',
          'updated_at': '2026-11-15T10:00:00Z',
        },
      ],
    });
    final list = await client.listSpaces();
    expect(adapter.lastRequest?.path, '/v1/spaces');
    expect(list.totalBalanceMinor, 1850000);
    expect(list.spaces.single.myBalanceMinor, 2100000);

    adapter.enqueueJson(
      <String, Object?>{
        'id': '0193b000-0000-7000-8000-000000000001',
        'name': 'سفر شمال',
        'my_member_id': 'm1',
        'my_role': 'owner',
        'invite_code': '7KQ2M9XA',
        'invite_expires_at': '2026-11-22T10:00:00Z',
        'currency': 'IRR',
        'total_spent_minor': '0',
        'members': <Object>[],
        'expenses': <String, Object?>{'items': <Object>[], 'next_cursor': null},
      },
      statusCode: 201,
    );
    final created = await client.createSpace(
      const CreateSpaceRequest(name: 'سفر شمال', myNickname: 'شما'),
      idempotencyKey: 'space-create-1',
    );
    expect(adapter.lastRequest?.method, 'POST');
    expect(adapter.lastRequest?.path, '/v1/spaces');
    expect(created.inviteCode, '7KQ2M9XA');

    adapter.enqueueJson(<String, Object>{
      'transfers': <Object>[
        <String, Object>{
          'from_member_id': 'm3',
          'to_member_id': 'm1',
          'amount_minor': '1200000',
        },
      ],
    });
    final plan = await client.getSettlementPlan(
      '0193b000-0000-7000-8000-000000000001',
    );
    expect(adapter.lastRequest?.path,
        '/v1/spaces/0193b000-0000-7000-8000-000000000001/settlement-plan');
    expect(plan.transfers.single.amountMinor, 1200000);

    adapter.enqueueJson(<String, Object>{
      'id': 's1',
      'status': 'confirmed',
    });
    final confirmed = await client.confirmSettlement(
      '0193b000-0000-7000-8000-000000000001',
      's1',
    );
    expect(adapter.lastRequest?.method, 'POST');
    expect(confirmed['status'], 'confirmed');
  });

  test('018 admin & skeleton endpoints serialize/deserialize per openapi.yaml',
      () async {
    adapter.enqueueJson(<String, Object>{
      'access_token': 'adm-tok',
      'expires_in': 600,
      'must_change_password': false,
    });
    final session = await client.adminLogin(
      const AdminLoginRequest(
        email: 'operator@example.com',
        password: 'correct horse battery staple',
        totp: '492039',
      ),
    );
    expect(adapter.lastRequest?.path, '/admin/v1/auth/login');
    expect(session.accessToken, 'adm-tok');

    adapter.enqueueJson(<String, Object>{
      'bundle_version': 42,
      'bundle_sha256': '8f2c410b',
      'key_id': 'catalog-2026a',
      'templates': <Object>[
        <String, Object>{
          'template_id': 'saman_debit_v2',
          'bank_id': 'bank-saman',
          'version': '2.1',
          'match_rate_bp': 9980,
          'fixtures_passing': 48,
          'open_proposals': 0,
          'needs_review': false,
        },
      ],
    });
    final templates = await client.adminListTemplates();
    expect(adapter.lastRequest?.path, '/admin/v1/templates');
    expect(templates.bundleVersion, 42);
    expect(templates.templates.single.matchRateBp, 9980);

    adapter.enqueueJson(<String, Object>{'accepted': 2}, statusCode: 202);
    final accepted = await client.submitSkeletons(
      const <Map<String, Object?>>[
        <String, Object?>{'bank_id': 'bank-saman', 'skeleton': 'برداشت <AMT>'},
      ],
    );
    expect(adapter.lastRequest?.path, '/v1/catalog/skeletons');
    expect(accepted, 2);
  });
}
