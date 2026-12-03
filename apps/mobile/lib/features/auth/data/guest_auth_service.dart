import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import 'token_store.dart';

/// Registers an anonymous guest device via POST /v1/devices/challenge and
/// POST /v1/devices/register using an on-device Ed25519 keypair (005, #856).
class GuestAuthService {
  GuestAuthService({
    required Dio dio,
    required TokenStore tokenStore,
  })  : _dio = dio,
        _tokenStore = tokenStore;

  final Dio _dio;
  final TokenStore _tokenStore;

  Future<DeviceSession> registerGuest() async {
    final existing = await _tokenStore.readSession();
    if (existing != null) {
      return existing;
    }

    final challengeResp = await _dio.post<Map<String, dynamic>>(
      '/v1/devices/challenge',
    );
    final nonce = challengeResp.data?['nonce'] as String?;
    if (nonce == null || nonce.isEmpty) {
      throw const FormatException('Missing nonce from /v1/devices/challenge');
    }

    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final pubKey = await keyPair.extractPublicKey();
    final signature = await algorithm.sign(
      utf8.encode(nonce),
      keyPair: keyPair,
    );

    final registerResp = await _dio.post<Map<String, dynamic>>(
      '/v1/devices/register',
      data: <String, Object>{
        'public_key': _b64UrlNoPad(pubKey.bytes),
        'nonce': nonce,
        'signature': _b64UrlNoPad(signature.bytes),
        'platform': 'android',
        'app_version': AppConfig.appVersion,
      },
    );

    final body = registerResp.data;
    final deviceId = body?['device_id'] as String?;
    final tokens = body?['tokens'] as Map<String, dynamic>?;
    final accessToken = tokens?['access_token'] as String?;
    final refreshToken = tokens?['refresh_token'] as String?;
    if (deviceId == null || accessToken == null || refreshToken == null) {
      throw const FormatException('Invalid response from /v1/devices/register');
    }

    final session = DeviceSession(
      deviceId: deviceId,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _tokenStore.saveSession(session);
    return session;
  }

  static String _b64UrlNoPad(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}

final guestAuthServiceProvider = Provider<GuestAuthService>(
  (ref) => GuestAuthService(
    dio: ref.watch(dioProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  ),
);
