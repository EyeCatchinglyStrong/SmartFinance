import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstract storage for the device's persistent Ed25519 keypair seed (005/T031, T034).
abstract interface class DeviceKeyStore {
  Future<String?> readPrivateKeyBase64();
  Future<void> writePrivateKeyBase64(String value);
  Future<void> clear();
}

class SecureDeviceKeyStore implements DeviceKeyStore {
  SecureDeviceKeyStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _kDeviceEd25519Seed = 'sf_device_ed25519_seed_b64';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readPrivateKeyBase64() =>
      _storage.read(key: _kDeviceEd25519Seed);

  @override
  Future<void> writePrivateKeyBase64(String value) =>
      _storage.write(key: _kDeviceEd25519Seed, value: value);

  @override
  Future<void> clear() => _storage.delete(key: _kDeviceEd25519Seed);
}

class InMemoryDeviceKeyStore implements DeviceKeyStore {
  String? _seed;

  @override
  Future<String?> readPrivateKeyBase64() async => _seed;

  @override
  Future<void> writePrivateKeyBase64(String value) async {
    _seed = value;
  }

  @override
  Future<void> clear() async {
    _seed = null;
  }
}

/// Manages the device's persistent Ed25519 keypair and challenge signing (005/T031, T034).
class DeviceIdentity {
  DeviceIdentity({
    required DeviceKeyStore keyStore,
  }) : _keyStore = keyStore;

  final DeviceKeyStore _keyStore;
  final Ed25519 _algorithm = Ed25519();
  SimpleKeyPair? _cachedKeyPair;

  /// Returns the existing Ed25519 keypair or generates & persists one once.
  Future<SimpleKeyPair> getOrCreateKeyPair() async {
    if (_cachedKeyPair != null) {
      return _cachedKeyPair!;
    }
    final stored = await _keyStore.readPrivateKeyBase64();
    if (stored != null && stored.isNotEmpty) {
      final seed = base64Url.decode(base64Url.normalize(stored));
      final kp = await _algorithm.newKeyPairFromSeed(seed);
      _cachedKeyPair = kp;
      return kp;
    }

    final generated = await _algorithm.newKeyPair();
    final seed = await generated.extractPrivateKeyBytes();
    await _keyStore.writePrivateKeyBase64(
      base64Url.encode(seed).replaceAll('=', ''),
    );
    _cachedKeyPair = generated;
    return generated;
  }

  /// Returns the base64url (unpadded) 32-byte Ed25519 public key.
  Future<String> publicKeyBase64Url() async {
    final kp = await getOrCreateKeyPair();
    final pub = await kp.extractPublicKey();
    return base64Url.encode(pub.bytes).replaceAll('=', '');
  }

  /// Signs a challenge nonce with the persistent Ed25519 private key.
  Future<String> signNonceBase64Url(String nonce) async {
    final kp = await getOrCreateKeyPair();
    final sig = await _algorithm.sign(utf8.encode(nonce), keyPair: kp);
    return base64Url.encode(sig.bytes).replaceAll('=', '');
  }
}
