import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Hashes and verifies user app-lock PINs using salted Argon2id (005/T039, FR-020).
class PinHasher {
  PinHasher({
    this.memoryKiB = 4096,
    this.iterations = 2,
    this.parallelism = 1,
    this.hashLength = 32,
    Random? random,
  }) : _random = random ?? Random.secure();

  final int memoryKiB;
  final int iterations;
  final int parallelism;
  final int hashLength;
  final Random _random;

  Future<String> hashPin(String pin) async {
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    final algo = Argon2id(
      parallelism: parallelism,
      memory: memoryKiB,
      iterations: iterations,
      hashLength: hashLength,
    );
    final secretKey = await algo.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final hashBytes = await secretKey.extractBytes();
    final saltB64 = base64Url.encode(salt);
    final hashB64 = base64Url.encode(hashBytes);
    return 'argon2id\$m=$memoryKiB,t=$iterations,p=$parallelism\$$saltB64\$$hashB64';
  }

  Future<bool> verifyPin(String pin, String encodedHash) async {
    final parts = encodedHash.split('\$');
    if (parts.length != 4 || parts[0] != 'argon2id') {
      return false;
    }

    final params = _parseParams(parts[1]);
    if (params == null) return false;

    final List<int> salt;
    final List<int> expected;
    try {
      salt = base64Url.decode(parts[2]);
      expected = base64Url.decode(parts[3]);
    } on FormatException {
      return false;
    }

    final algo = Argon2id(
      parallelism: params.parallelism,
      memory: params.memoryKiB,
      iterations: params.iterations,
      hashLength: expected.length,
    );
    final secretKey = await algo.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final actual = await secretKey.extractBytes();
    return _constantTimeEquals(actual, expected);
  }

  static _ArgonParams? _parseParams(String raw) {
    int? m;
    int? t;
    int? p;
    for (final kv in raw.split(',')) {
      final pair = kv.split('=');
      if (pair.length != 2) return null;
      final val = int.tryParse(pair[1]);
      if (val == null || val <= 0) return null;
      switch (pair[0]) {
        case 'm':
          m = val;
        case 't':
          t = val;
        case 'p':
          p = val;
      }
    }
    if (m == null || t == null || p == null) return null;
    return _ArgonParams(memoryKiB: m, iterations: t, parallelism: p);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

class _ArgonParams {
  const _ArgonParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  final int memoryKiB;
  final int iterations;
  final int parallelism;
}
