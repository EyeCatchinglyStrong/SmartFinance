import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/core/network/outbound_audit_interceptor.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';

class _AuthTestAdapter implements HttpClientAdapter {
  _AuthTestAdapter({required this.failRefresh});

  final bool failRefresh;
  int refreshCalls = 0;
  final List<String?> seenAuthHeaders = <String?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/v1/auth/token/refresh') {
      refreshCalls++;
      if (failRefresh) {
        return ResponseBody.fromString(
          jsonEncode(<String, Object>{'status': 401}),
          401,
          headers: const <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/problem+json'],
          },
        );
      }
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'access_token': 'fresh-access-token',
          'token_type': 'Bearer',
          'expires_in': 900,
          'refresh_token': 'fresh-refresh-token',
        }),
        200,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    }

    final auth = options.headers['Authorization'] as String?;
    seenAuthHeaders.add(auth);
    if (auth == 'Bearer expired-access-token') {
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{'status': 401}),
        401,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/problem+json'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(<String, Object>{'ok': true}),
      200,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'does not wrap the default transport when audit sink is absent',
    () async {
      final adapter = _AuthTestAdapter(failRefresh: false);
      final dio = buildCoreDio(
        tokenStore: InMemoryTokenStore(),
        baseUrl: 'https://demo.smartfinance.ir',
        httpClientAdapter: adapter,
      );

      expect(identical(dio.httpClientAdapter, adapter), isTrue);
    },
  );

  test('audit sink sees initial 401, refresh and retry exactly once', () async {
    final store = InMemoryTokenStore();
    await store.saveSession(
      const DeviceSession(
        deviceId: 'synthetic-device',
        accessToken: 'expired-access-token',
        refreshToken: 'synthetic-refresh-token',
      ),
    );
    final rows = <OutboundAuditRecord>[];
    final dio = buildCoreDio(
      tokenStore: store,
      baseUrl: 'https://demo.smartfinance.ir',
      httpClientAdapter: _AuthTestAdapter(failRefresh: false),
      outboundAuditSink: (row) async => rows.add(row),
    );

    final response = await dio.get<dynamic>('/v1/catalog/taxonomy');

    expect(response.statusCode, 200);
    expect(rows.map((row) => '${row.method} ${row.pathTemplate}').toList(), [
      'GET /v1/catalog/taxonomy',
      'POST /v1/auth/token/refresh',
      'GET /v1/catalog/taxonomy',
    ]);
    expect(rows.map((row) => row.responseStatus).toList(), [401, 200, 200]);
    expect(rows[1].fieldPaths, ['refresh_token']);
    final serialized = jsonEncode(rows.map((row) => row.toJson()).toList());
    for (final secret in [
      'synthetic-refresh-token',
      'expired-access-token',
      'fresh-access-token',
      'fresh-refresh-token',
    ]) {
      expect(serialized, isNot(contains(secret)));
    }
  });

  test(
    'buildCoreDio performs single-flight refresh on concurrent 401s',
    () async {
      final store = InMemoryTokenStore();
      await store.saveSession(
        const DeviceSession(
          deviceId: 'dev-1',
          accessToken: 'expired-access-token',
          refreshToken: 'old-refresh-token',
        ),
      );
      final adapter = _AuthTestAdapter(failRefresh: false);
      final dio = buildCoreDio(
        tokenStore: store,
        baseUrl: 'https://demo.smartfinance.ir',
        httpClientAdapter: adapter,
      );

      final responses = await Future.wait<Response<dynamic>>([
        dio.get<dynamic>('/v1/catalog/taxonomy'),
        dio.get<dynamic>('/v1/crypto/prices'),
      ]);

      expect(responses[0].statusCode, 200);
      expect(responses[1].statusCode, 200);
      expect(adapter.refreshCalls, 1);

      final updated = await store.readSession();
      expect(updated?.accessToken, 'fresh-access-token');
      expect(updated?.refreshToken, 'fresh-refresh-token');
    },
  );

  test('buildCoreDio clears session when refresh fails', () async {
    final store = InMemoryTokenStore();
    await store.saveSession(
      const DeviceSession(
        deviceId: 'dev-1',
        accessToken: 'expired-access-token',
        refreshToken: 'revoked-refresh-token',
      ),
    );
    final adapter = _AuthTestAdapter(failRefresh: true);
    final dio = buildCoreDio(
      tokenStore: store,
      baseUrl: 'https://demo.smartfinance.ir',
      httpClientAdapter: adapter,
    );

    await expectLater(
      () => dio.get<dynamic>('/v1/catalog/taxonomy'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.refreshCalls, 1);
    expect(await store.readSession(), isNull);
  });
}
