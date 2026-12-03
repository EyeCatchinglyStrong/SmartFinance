import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/auth/data/guest_auth_service.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';

class _FakeAdapter implements HttpClientAdapter {
  String? lastNonce;
  Map<String, dynamic>? registerPayload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/v1/devices/challenge') {
      lastNonce = 'q8Zp3m0cJ2v1bXkR8tW4yA123456';
      return ResponseBody.fromString(
        jsonEncode({
          'nonce': lastNonce,
          'expires_at': '2026-12-03T18:00:00Z',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (options.path == '/v1/devices/register') {
      registerPayload = Map<String, dynamic>.from(options.data as Map);
      return ResponseBody.fromString(
        jsonEncode({
          'device_id': '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b',
          'tokens': {
            'access_token': 'eyJhbGciOiJFZERTQSJ9.synthetic.sig',
            'token_type': 'Bearer',
            'expires_in': 900,
            'refresh_token': 'rt_synthetic',
          },
        }),
        201,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString('not found', 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('GuestAuthService signs challenge nonce with Ed25519 and stores session',
      () async {
    final adapter = _FakeAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://demo.smartfinance.ir'))
      ..httpClientAdapter = adapter;
    final store = InMemoryTokenStore();
    final svc = GuestAuthService(dio: dio, tokenStore: store);

    final session = await svc.registerGuest();

    expect(session.deviceId, '0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b');
    expect(session.accessToken, 'eyJhbGciOiJFZERTQSJ9.synthetic.sig');
    expect((await store.readSession())?.deviceId, session.deviceId);

    // Verify the Ed25519 signature over the challenge nonce cryptographically.
    final payload = adapter.registerPayload!;
    expect(payload['platform'], 'android');
    expect(payload['nonce'], adapter.lastNonce);

    final pubBytes = base64Url.decode(
      base64Url.normalize(payload['public_key'] as String),
    );
    final sigBytes = base64Url.decode(
      base64Url.normalize(payload['signature'] as String),
    );
    final ok = await Ed25519().verify(
      utf8.encode(adapter.lastNonce!),
      signature: Signature(
        sigBytes,
        publicKey: SimplePublicKey(pubBytes, type: KeyPairType.ed25519),
      ),
    );
    expect(ok, isTrue);
  });
}
