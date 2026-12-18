import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';
import 'package:smartfinance/features/auth/presentation/login_page.dart';
import 'package:smartfinance/features/dashboard/dashboard_page.dart';

class _LoginFakeAdapter implements HttpClientAdapter {
  int sendOtpCalls = 0;
  int verifyOtpCalls = 0;
  String? lastChannel;
  String? lastPhone;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/v1/auth/captcha') {
      const salt = 'test-salt?expires=1999999999';
      final hash = await Sha256().hash(utf8.encode('${salt}7'));
      final challenge = hash.bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'algorithm': 'SHA-256',
          'challenge': challenge,
          'maxnumber': 20,
          'salt': salt,
          'signature': 'sig',
        }),
        200,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    }
    if (options.path == '/v1/auth/otp/send') {
      sendOtpCalls++;
      final data = Map<String, dynamic>.from(options.data as Map);
      lastChannel = data['channel'] as String?;
      lastPhone = data['phone'] as String?;
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'expires_in': 120,
          'resend_after': 60,
          'channel': lastChannel ?? 'sms',
        }),
        202,
        headers: const <String, List<String>>{
          Headers.contentTypeHeader: <String>['application/json'],
        },
      );
    }
    if (options.path == '/v1/auth/otp/verify') {
      verifyOtpCalls++;
      return ResponseBody.fromString(
        jsonEncode(<String, Object>{
          'user': <String, Object>{
            'id': '0193a1b2-0000-7000-8000-000000000099',
            'masked_phone': '0912***6789',
            'role': 'user',
            'linked_devices': 1,
          },
          'tokens': <String, Object>{
            'access_token': 'user-jwt-token',
            'token_type': 'Bearer',
            'expires_in': 900,
            'refresh_token': 'user-refresh-token',
          },
          'is_new_user': true,
        }),
        200,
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
  testWidgets(
    'LoginPage validates phone, toggles channel, sends & verifies OTP to /dashboard',
    (tester) async {
      final adapter = _LoginFakeAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://demo.smartfinance.ir'))
        ..httpClientAdapter = adapter;
      final store = InMemoryTokenStore();
      await store.saveSession(
        const DeviceSession(
          deviceId: 'dev-1',
          accessToken: 'guest-jwt',
          refreshToken: 'guest-ref',
        ),
      );

      final router = buildAppRouter(initialLocation: '/login');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStoreProvider.overrideWithValue(store),
            dioProvider.overrideWithValue(dio),
            captchaSolverProvider.overrideWithValue(
              (c) async => 'solved-captcha',
            ),
          ],
          child: SmartFinanceApp(
            router: router,
            demoMode: false,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final phoneField = tester.widget<TextField>(
        find.byKey(const Key('login_phone_field')),
      );
      final border = phoneField.decoration!.border! as OutlineInputBorder;
      expect(border.borderRadius, BorderRadius.circular(CalmTokens.radiusRow));

      // Send button disabled initially
      ElevatedButton sendBtn() => tester.widget<ElevatedButton>(
        find.byKey(const Key('login_send_otp_button')),
      );
      expect(sendBtn().onPressed, isNull);

      // Invalid landline keeps send disabled
      await tester.enterText(
        find.byKey(const Key('login_phone_field')),
        '02188776655',
      );
      await tester.pump();
      expect(sendBtn().onPressed, isNull);

      // Valid Persian mobile enables send; toggle channel to bale
      await tester.enterText(
        find.byKey(const Key('login_phone_field')),
        '۰۹۱۲۳۴۵۶۷۸۹',
      );
      await tester.tap(find.text('بله'));
      await tester.pump();
      expect(sendBtn().onPressed, isNotNull);

      // Send OTP
      await tester.tap(find.byKey(const Key('login_send_otp_button')));
      await tester.pumpAndSettle();
      expect(adapter.sendOtpCalls, 1);
      expect(adapter.lastChannel, 'bale');
      expect(adapter.lastPhone, '+989123456789');
      expect(find.byKey(const Key('login_otp_field')), findsOneWidget);

      // Verify OTP with Persian digits ۴۸۲۱۳
      await tester.enterText(find.byKey(const Key('login_otp_field')), '۴۸۲۱۳');
      await tester.tap(find.byKey(const Key('login_verify_otp_button')));
      await tester.pumpAndSettle();

      expect(adapter.verifyOtpCalls, 1);
      expect((await store.readSession())?.accessToken, 'user-jwt-token');
      expect(find.byType(DashboardPage), findsOneWidget);
    },
  );

  testWidgets('LoginPage guest bypass goes to /dashboard with zero OTP calls', (
    tester,
  ) async {
    final adapter = _LoginFakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://demo.smartfinance.ir'))
      ..httpClientAdapter = adapter;
    final store = InMemoryTokenStore();
    final router = buildAppRouter(initialLocation: '/login');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
          dioProvider.overrideWithValue(dio),
        ],
        child: SmartFinanceApp(router: router, demoMode: false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_guest_bypass_button')));
    await tester.pumpAndSettle();

    expect(adapter.sendOtpCalls, 0);
    expect(find.text('[ داشبورد ]'), findsOneWidget);
  });
}
