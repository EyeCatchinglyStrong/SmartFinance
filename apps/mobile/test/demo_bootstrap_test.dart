import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/config/app_config.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';

class _FakeBootstrapAdapter implements HttpClientAdapter {
  int challengeCalls = 0;
  int registerCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/v1/devices/challenge') {
      challengeCalls++;
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'nonce': 'demo-nonce-123456',
          'expires_at': '2026-12-04T12:00:00Z',
        }),
        200,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    }
    if (options.path == '/v1/devices/register') {
      registerCalls++;
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'device_id': '0193a1b2-0000-7000-8000-0000000000aa',
          'tokens': <String, Object>{
            'access_token': 'demo-arash-access-token',
            'token_type': 'Bearer',
            'expires_in': 900,
            'refresh_token': 'rt_demo_arash',
          },
        }),
        201,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    }
    return ResponseBody.fromString('not found', 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('AppConfig.demoMode defaults to false', () {
    expect(AppConfig.demoMode, isFalse);
  });

  testWidgets(
      'DEMO_MODE=true skips S01 onboarding, registers device, and lands on S02 /dashboard',
      (tester) async {
    final adapter = _FakeBootstrapAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://demo.smartfinance.ir'))
      ..httpClientAdapter = adapter;
    final tokenStore = InMemoryTokenStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          dioProvider.overrideWithValue(dio),
        ],
        child: const SmartFinanceApp(demoMode: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('شروع به عنوان مهمان'), findsNothing);
    expect(find.byKey(const ValueKey('receipt-tab-dashboard')), findsOneWidget);
    expect(find.text('خلاصه ماهانه و کارت‌ها (S02)'), findsOneWidget);
    expect(adapter.challengeCalls, 1);
    expect(adapter.registerCalls, 1);

    final session = await tokenStore.readSession();
    expect(session, isNotNull);
    expect(session!.deviceId, '0193a1b2-0000-7000-8000-0000000000aa');
    expect(session.accessToken, 'demo-arash-access-token');
  });
}
