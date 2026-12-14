import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/outbound_audit_interceptor.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;
  int? sentBytes;
  final List<int?> sentByteCounts = <int?>[];
  int fetchCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    fetchCount++;
    sentBytes = requestStream == null
        ? 0
        : await requestStream.fold<int>(
            0,
            (total, chunk) => total + chunk.length,
          );
    sentByteCounts.add(sentBytes);
    final response = await reply(options);
    if (!response.headers.containsKey(Headers.contentTypeHeader)) {
      response.headers[Headers.contentTypeHeader] = <String>[
        'application/json',
      ];
    }
    return response;
  }

  @override
  void close({bool force = false}) {}
}

Dio _dioWithAudit({
  required OutboundAuditSink sink,
  required _Adapter adapter,
  DateTime Function()? now,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
  final audit = OutboundAuditInterceptor(sink: sink, now: now);
  dio.interceptors.add(audit);
  dio.httpClientAdapter = audit.wrap(adapter);
  return dio;
}

void main() {
  test(
    'records structural paths only and sanitizes route, values and keys',
    () async {
      final rows = <OutboundAuditRecord>[];
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        now: () => DateTime.utc(2026, 12, 13),
        adapter: _Adapter((_) async => ResponseBody.fromString('{}', 200)),
      );

      final printed = <String>[];
      await runZoned(
        () => dio.post(
          '/v1/classify?token=SECRET_QUERY',
          data: {
            'items': [
              {
                'merchant_key': 'SECRET_MERCHANT',
                'amount_bucket': 812,
                'caller_secret': 'SECRET_VALUE',
              },
              {'merchant_key': 'SECRET_MERCHANT', 'amount_bucket': 100},
            ],
            'caller_dynamic_safe': {'api_key': 'SECRET_KEY'},
          },
          options: Options(
            headers: {
              'Authorization': 'SECRET_AUTH_HEADER',
              'X-Synthetic-Header': 'SECRET_CUSTOM_HEADER',
            },
          ),
        ),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) => printed.add(line),
        ),
      );
      await dio.get('/v1/spaces/secret-space-id?phone=SECRET_PHONE');

      expect(rows, hasLength(2));
      expect(rows.first.method, 'POST');
      expect(rows.first.pathTemplate, '/v1/classify');
      expect(rows.first.fieldPaths, [
        'items[].amount_bucket',
        'items[].merchant_key',
      ]);
      expect(rows.first.requestBytes, greaterThan(0));
      expect(rows.first.responseStatus, 200);
      expect(rows.last.pathTemplate, '/v1/spaces/{id}');
      final output = jsonEncode(rows.map((r) => r.toJson()).toList());
      for (final secret in [
        'SECRET_QUERY',
        'SECRET_MERCHANT',
        'SECRET_VALUE',
        'SECRET_KEY',
        'SECRET_PHONE',
        'SECRET_AUTH_HEADER',
        'SECRET_CUSTOM_HEADER',
        'secret-space-id',
        'caller_secret',
      ]) {
        expect(output, isNot(contains(secret)));
        expect(printed.join('\n'), isNot(contains(secret)));
      }

      await dio.post(
        '/v1/crypto/balances',
        data: {
          'wallets': [
            {
              'chain': 'ethereum',
              'network': 'mainnet',
              'address': 'SYNTHETIC_WALLET_ADDRESS',
              'caller_key': 'SECRET_DYNAMIC_KEY',
            },
          ],
        },
      );
      expect(rows.last.pathTemplate, '/v1/crypto/balances');
      expect(rows.last.fieldPaths, [
        'wallets[].address',
        'wallets[].chain',
        'wallets[].network',
      ]);
      expect(
        jsonEncode(rows.last.toJson()),
        isNot(contains('SYNTHETIC_WALLET_ADDRESS')),
      );
    },
  );

  test('uses structural fields from current request serializers', () async {
    final rows = <OutboundAuditRecord>[];
    final dio = _dioWithAudit(
      sink: (row) async => rows.add(row),
      adapter: _Adapter((_) async => ResponseBody.fromString('{}', 200)),
    );
    final feedback = const FeedbackRequest(
      merchantText: 'SYNTHETIC_MERCHANT_TEXT',
      merchantKey: 'merchant.synthetic',
      fromCategoryId: 'old-category',
      toCategoryId: 'new-category',
      fromLevel: 'synthetic-level',
      modelRef: 'synthetic-model',
      taxonomyVersion: 3,
    );
    final createSpace = const CreateSpaceRequest(
      name: 'SYNTHETIC_SPACE_NAME',
      myNickname: 'SYNTHETIC_NICKNAME',
    );
    final joinSpace = const JoinSpaceRequest(
      inviteCode: 'SYNTHETIC_INVITE_CODE',
      nickname: 'SYNTHETIC_JOIN_NICKNAME',
      claimMemberId: 'SYNTHETIC_MEMBER_ID',
    );

    await dio.post('/v1/feedback', data: feedback.toJson());
    await dio.post('/v1/spaces', data: createSpace.toJson());
    await dio.post('/v1/spaces/join', data: joinSpace.toJson());
    await dio.post(
      '/v1/catalog/skeletons',
      data: <String, Object>{
        'items': <Map<String, Object?>>[
          {'bank_id': 'SYNTHETIC_BANK_ID', 'skeleton': 'SYNTHETIC_PATTERN'},
        ],
      },
    );

    expect(rows[0].fieldPaths, [
      'from_category_id',
      'from_level',
      'merchant_key',
      'merchant_text',
      'model_ref',
      'taxonomy_version',
      'to_category_id',
    ]);
    expect(rows[1].fieldPaths, ['my_nickname', 'name']);
    expect(rows[2].fieldPaths, ['claim_member_id', 'invite_code', 'nickname']);
    expect(rows[3].fieldPaths, ['items[].bank_id', 'items[].skeleton']);
    final serialized = jsonEncode(rows.map((row) => row.toJson()).toList());
    for (final secret in [
      'SYNTHETIC_MERCHANT_TEXT',
      'merchant.synthetic',
      'SYNTHETIC_SPACE_NAME',
      'SYNTHETIC_NICKNAME',
      'SYNTHETIC_INVITE_CODE',
      'SYNTHETIC_MEMBER_ID',
      'SYNTHETIC_BANK_ID',
      'SYNTHETIC_PATTERN',
    ]) {
      expect(serialized, isNot(contains(secret)));
    }
  });

  test(
    'records fixed auth serializer field names and excludes values',
    () async {
      final rows = <OutboundAuditRecord>[];
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        adapter: _Adapter((_) async => ResponseBody.fromString('{}', 200)),
      );

      await dio.post(
        '/v1/devices/register',
        data: {
          'public_key': 'SYNTHETIC_PUBLIC_KEY',
          'nonce': 'SYNTHETIC_NONCE',
          'signature': 'SYNTHETIC_SIGNATURE',
          'platform': 'android',
          'app_version': '0.1.0',
          'dynamic_field': 'SECRET_DYNAMIC',
        },
      );
      await dio.post(
        '/v1/auth/otp/send',
        data: {
          'phone': '+989123456789',
          'channel': 'sms',
          'captcha': 'SYNTHETIC_CAPTCHA',
        },
      );
      await dio.post(
        '/v1/auth/otp/verify',
        data: {'phone': '+989123456789', 'code': '48213'},
      );
      await dio.post(
        '/admin/v1/auth/login',
        data: {
          'email': 'SYNTHETIC_EMAIL',
          'password': 'SYNTHETIC_PASSWORD',
          'totp': 'SYNTHETIC_TOTP',
        },
      );
      await dio.post('/admin/v1/auth/refresh');

      expect(rows.map((row) => row.fieldPaths).toList(), [
        ['app_version', 'nonce', 'platform', 'public_key', 'signature'],
        ['captcha', 'channel', 'phone'],
        ['code', 'phone'],
        ['email', 'password', 'totp'],
        <String>[],
      ]);
      final serialized = jsonEncode(rows.map((row) => row.toJson()).toList());
      for (final secret in [
        'SYNTHETIC_PUBLIC_KEY',
        'SYNTHETIC_NONCE',
        'SYNTHETIC_SIGNATURE',
        'SYNTHETIC_CAPTCHA',
        '+989123456789',
        '48213',
        'SYNTHETIC_EMAIL',
        'SYNTHETIC_PASSWORD',
        'SYNTHETIC_TOTP',
        'SECRET_DYNAMIC',
      ]) {
        expect(serialized, isNot(contains(secret)));
      }
    },
  );

  test(
    'uses Dio encoded content length for form data and custom encoders',
    () async {
      final rows = <OutboundAuditRecord>[];
      final adapter = _Adapter((_) async => ResponseBody.fromString('{}', 200));
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        adapter: adapter,
      );

      final form = FormData.fromMap({'synthetic_field': 'synthetic-value'});
      await dio.post('/v1/classify', data: form);
      await dio.post(
        '/v1/classify',
        data: {'items': 'SYNTHETIC_BODY'},
        options: Options(
          requestEncoder: (data, options) =>
              Uint8List.fromList([3, 5, 8, 13, 21]),
        ),
      );

      expect(rows.map((row) => row.requestBytes), [form.length, 5]);
      expect(adapter.sentByteCounts, [form.length, 5]);
    },
  );

  test(
    'keeps adapter HTTP status through malformed response decoding',
    () async {
      final rows = <OutboundAuditRecord>[];
      final adapter = _Adapter(
        (_) async => ResponseBody.fromString(
          '{ malformed json',
          401,
          headers: const {
            Headers.contentTypeHeader: ['application/json'],
          },
        ),
      );
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        adapter: adapter,
      );

      await expectLater(
        dio.get('/v1/catalog/taxonomy'),
        throwsA(isA<DioException>()),
      );

      expect(rows, hasLength(1));
      expect(rows.single.responseStatus, 401);
    },
  );

  test(
    'does not record a request whose encoder fails before adapter fetch',
    () async {
      final rows = <OutboundAuditRecord>[];
      final adapter = _Adapter((_) async => ResponseBody.fromString('{}', 200));
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        adapter: adapter,
      );

      await expectLater(
        dio.post(
          '/v1/classify',
          data: {'items': 'synthetic'},
          options: Options(
            requestEncoder: (data, options) => throw StateError('reject'),
          ),
        ),
        throwsA(isA<DioException>()),
      );

      expect(adapter.fetchCount, 0);
      expect(rows, isEmpty);
    },
  );

  test('unknown route uses constant fallback and failures without response keep null status', () async {
    final rows = <OutboundAuditRecord>[];
    final dio = _dioWithAudit(
      sink: (row) async => rows.add(row),
      adapter: _Adapter(
        (options) async => throw DioException(
          requestOptions: options,
          message: 'synthetic transport failure',
        ),
      ),
    );
    await expectLater(
      dio.get('/not-known/secret-id'),
      throwsA(isA<DioException>()),
    );
    expect(rows, hasLength(1));
    expect(rows.single.pathTemplate, OutboundAuditInterceptor.unknownRoute);
    expect(rows.single.responseStatus, isNull);
  });

  test('sink failure does not alter successful response', () async {
    final dio = _dioWithAudit(
      sink: (_) async => throw StateError('sink'),
      adapter: _Adapter(
        (_) async => ResponseBody.fromString('{"ok":true}', 200),
      ),
    );
    final response = await dio.get<Map<String, dynamic>>(
      '/v1/catalog/taxonomy',
    );
    expect(response.data?['ok'], isTrue);
  });

  test(
    'synchronously throwing sink and clock cannot affect request result',
    () async {
      final dio = _dioWithAudit(
        sink: (_) => throw StateError('synchronous sink failure'),
        now: () => throw StateError('clock failure'),
        adapter: _Adapter(
          (_) async => ResponseBody.fromString('{"ok":true}', 200),
        ),
      );
      final response = await dio.get<Map<String, dynamic>>(
        '/v1/catalog/taxonomy',
      );
      expect(response.data?['ok'], isTrue);
    },
  );

  test(
    'binary byte count matches the bytes Dio sends to its adapter',
    () async {
      final rows = <OutboundAuditRecord>[];
      final adapter = _Adapter((_) async => ResponseBody.fromString('{}', 200));
      final dio = _dioWithAudit(
        sink: (row) async => rows.add(row),
        adapter: adapter,
      );
      final body = Uint8List.fromList([0, 1, 2, 255]);

      await dio.post('/v1/classify', data: body);

      expect(adapter.sentBytes, body.length);
      expect(rows.single.requestBytes, adapter.sentBytes);
    },
  );
}
