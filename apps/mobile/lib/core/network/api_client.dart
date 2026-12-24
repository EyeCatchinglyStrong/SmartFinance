import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/token_store.dart';
import '../config/app_config.dart';
import 'outbound_audit_interceptor.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

const _kRetriedKey = '_sf_auth_retried';

bool _isPublicAuthPath(String path) =>
    path == '/v1/devices/challenge' ||
    path == '/v1/devices/register' ||
    path == '/v1/auth/token/refresh';

/// Builds the configured [Dio] client for `core-api` (INV-4) with bearer token
/// injection and single-flight 401 refresh-token rotation.
Dio buildCoreDio({
  required TokenStore tokenStore,
  String? baseUrl,
  HttpClientAdapter? httpClientAdapter,
  OutboundAuditSink? outboundAuditSink,
}) {
  final effectiveBaseUrl = baseUrl ?? AppConfig.coreApiBaseUrl;
  final baseOptions = BaseOptions(
    baseUrl: effectiveBaseUrl,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 12),
    headers: const <String, Object>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  );

  final dio = Dio(baseOptions);
  if (httpClientAdapter != null) {
    dio.httpClientAdapter = httpClientAdapter;
  }

  final refreshDio = Dio(baseOptions);
  if (httpClientAdapter != null) {
    refreshDio.httpClientAdapter = httpClientAdapter;
  }

  if (outboundAuditSink != null) {
    final mainAudit = OutboundAuditInterceptor(sink: outboundAuditSink);
    final refreshAudit = OutboundAuditInterceptor(sink: outboundAuditSink);
    dio.httpClientAdapter = mainAudit.wrap(dio.httpClientAdapter);
    refreshDio.httpClientAdapter = refreshAudit.wrap(
      refreshDio.httpClientAdapter,
    );
    // Register before auth handling so the original 401 is recorded before
    // auth starts refresh and retry transport attempts.
    dio.interceptors.add(mainAudit);
    refreshDio.interceptors.add(refreshAudit);
  }

  Future<DeviceSession?>? inflightRefresh;

  Future<DeviceSession?> refreshSessionSingleFlight() {
    if (inflightRefresh != null) {
      return inflightRefresh!;
    }
    final completer = Completer<DeviceSession?>();
    inflightRefresh = completer.future;

    () async {
      try {
        final current = await tokenStore.readSession();
        if (current == null || current.refreshToken.isEmpty) {
          completer.complete(null);
          return;
        }
        final resp = await refreshDio.post<Map<String, dynamic>>(
          '/v1/auth/token/refresh',
          data: <String, Object>{'refresh_token': current.refreshToken},
        );
        final body = resp.data;
        final access = body?['access_token'] as String?;
        final refresh = body?['refresh_token'] as String?;
        if (access == null ||
            access.isEmpty ||
            refresh == null ||
            refresh.isEmpty) {
          await tokenStore.clear();
          completer.complete(null);
          return;
        }
        final updated = DeviceSession(
          deviceId: current.deviceId,
          userId: current.userId,
          accessToken: access,
          refreshToken: refresh,
        );
        await tokenStore.saveSession(updated);
        completer.complete(updated);
      } catch (_) {
        await tokenStore.clear();
        completer.complete(null);
      } finally {
        inflightRefresh = null;
      }
    }();

    return completer.future;
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final session = await tokenStore.readSession();
        if (session != null &&
            session.accessToken.isNotEmpty &&
            !options.headers.containsKey('Authorization')) {
          options.headers['Authorization'] = 'Bearer ${session.accessToken}';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        final req = err.requestOptions;
        final status = err.response?.statusCode;
        final alreadyRetried = req.extra[_kRetriedKey] == true;
        if (status != 401 || alreadyRetried || _isPublicAuthPath(req.path)) {
          handler.next(err);
          return;
        }

        final refreshed = await refreshSessionSingleFlight();
        if (refreshed == null) {
          handler.next(err);
          return;
        }

        final retryHeaders = Map<String, dynamic>.from(req.headers)
          ..['Authorization'] = 'Bearer ${refreshed.accessToken}';
        final retryExtra = Map<String, dynamic>.from(req.extra)
          ..[_kRetriedKey] = true;

        try {
          final response = await dio.fetch<dynamic>(
            req.copyWith(headers: retryHeaders, extra: retryExtra),
          );
          handler.resolve(response);
        } on DioException catch (retryErr) {
          handler.next(retryErr);
        }
      },
    ),
  );
  return dio;
}

final dioProvider = Provider<Dio>((ref) {
  final store = ref.watch(tokenStoreProvider);
  return buildCoreDio(tokenStore: store);
});
