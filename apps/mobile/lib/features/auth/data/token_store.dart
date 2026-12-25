import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persisted guest/user session credentials.
class DeviceSession {
  const DeviceSession({
    required this.deviceId,
    this.userId,
    required this.accessToken,
    required this.refreshToken,
  });

  final String deviceId;
  final String? userId;
  final String accessToken;
  final String refreshToken;
}

/// Abstract secure token storage so tests run without Android Keystore channels.
abstract interface class TokenStore {
  Future<DeviceSession?> readSession();
  Future<void> saveSession(DeviceSession session);
  Future<void> clear();
}

/// Notifies session-scoped readers after credentials have been removed.
mixin SessionClearEvents {
  final sessionClears = ValueNotifier<int>(0);
}

/// Production TokenStore backed by Android Keystore via FlutterSecureStorage.
class SecureTokenStore with SessionClearEvents implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _kUserId = 'sf_signed_in_user';
  static const _kDeviceId = 'sf_device_id';
  static const _kAccessToken = 'sf_access_token';
  static const _kRefreshToken = 'sf_refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<DeviceSession?> readSession() async {
    final deviceId = await _storage.read(key: _kDeviceId);
    final access = await _storage.read(key: _kAccessToken);
    final refresh = await _storage.read(key: _kRefreshToken);
    if (deviceId == null || access == null || refresh == null) {
      return null;
    }
    return DeviceSession(
      deviceId: deviceId,
      userId: await _storage.read(key: _kUserId),
      accessToken: access,
      refreshToken: refresh,
    );
  }

  @override
  Future<void> saveSession(DeviceSession session) async {
    await _storage.delete(key: _kUserId);
    await _storage.write(key: _kDeviceId, value: session.deviceId);
    await _storage.write(key: _kAccessToken, value: session.accessToken);
    await _storage.write(key: _kRefreshToken, value: session.refreshToken);
    if (session.userId != null) {
      await _storage.write(key: _kUserId, value: session.userId);
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _kUserId);
    await _storage.delete(key: _kDeviceId);
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
    sessionClears.value++;
  }
}

/// In-memory TokenStore for unit and widget tests.
class InMemoryTokenStore with SessionClearEvents implements TokenStore {
  DeviceSession? _session;

  @override
  Future<DeviceSession?> readSession() async => _session;

  @override
  Future<void> saveSession(DeviceSession session) async {
    _session = session;
  }

  @override
  Future<void> clear() async {
    _session = null;
    sessionClears.value++;
  }
}
