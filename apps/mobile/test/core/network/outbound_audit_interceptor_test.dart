import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/outbound_audit_interceptor.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;
  int? sentBytes;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sentBytes = requestStream == null
        ? 0
        : await requestStream.fold<int>(
            0,
            (total, chunk) => total + chunk.length,
          );
    final response = await reply(options);
    response.headers.putIfAbsent(
      Headers.contentTypeHeader,
      () => <String>['application/json'],
    );
    return response;
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'records structural paths only and sanitizes route, values and keys',
    () async {
      final rows = <OutboundAuditRecord>[];
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..interceptors.add(
          OutboundAuditInterceptor(
            sink: (row) async => rows.add(row),
            now: () => DateTime.utc(2026, 12, 13),
          ),
        )
        ..httpClientAdapter = _Adapter(
          (_) async => ResponseBody.fromString('{}', 200),
        );

      await dio.post(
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
        'secret-space-id',
        'caller_secret',
      ]) {
        expect(output, isNot(contains(secret)));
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

  test('unknown route uses constant fallback and failures without response keep null status', () async {
    final rows = <OutboundAuditRecord>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..interceptors.add(
        OutboundAuditInterceptor(sink: (row) async => rows.add(row)),
      )
      ..httpClientAdapter = _Adapter(
        (_) async => throw DioException(
          requestOptions: RequestOptions(path: '/not-known/secret-id'),
          message: 'synthetic transport failure',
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
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..interceptors.add(
        OutboundAuditInterceptor(sink: (_) async => throw StateError('sink')),
      )
      ..httpClientAdapter = _Adapter(
        (_) async => ResponseBody.fromString('{"ok":true}', 200),
      );
    final response = await dio.get<Map<String, dynamic>>(
      '/v1/catalog/taxonomy',
    );
    expect(response.data?['ok'], isTrue);
  });

  test(
    'synchronously throwing sink and clock cannot affect request result',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..interceptors.add(
          OutboundAuditInterceptor(
            sink: (_) => throw StateError('synchronous sink failure'),
            now: () => throw StateError('clock failure'),
          ),
        )
        ..httpClientAdapter = _Adapter(
          (_) async => ResponseBody.fromString('{"ok":true}', 200),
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
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
        ..interceptors.add(
          OutboundAuditInterceptor(sink: (row) async => rows.add(row)),
        )
        ..httpClientAdapter = adapter;
      final body = Uint8List.fromList([0, 1, 2, 255]);

      await dio.post('/v1/classify', data: body);

      expect(adapter.sentBytes, body.length);
      expect(rows.single.requestBytes, adapter.sentBytes);
    },
  );
}
