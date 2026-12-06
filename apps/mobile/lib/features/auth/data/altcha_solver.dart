import 'dart:convert';
import 'dart:isolate';

import 'package:cryptography/cryptography.dart';

/// Solves an ALTCHA SHA-256 proof-of-work challenge in an isolate (005/T032, T035).
abstract final class AltchaSolver {
  /// Finds `number` in `[0, maxNumber]` where `hex(sha256(salt + number)) == challenge`,
  /// and returns the base64-encoded JSON solution payload.
  static Future<String> solve({
    required String algorithm,
    required String challenge,
    required int maxNumber,
    required String salt,
    required String signature,
  }) async {
    if (algorithm.toUpperCase() != 'SHA-256') {
      throw UnsupportedError('Unsupported ALTCHA algorithm: $algorithm');
    }
    return Isolate.run(() async {
      final sha = Sha256();
      final target = challenge.toLowerCase();
      for (var n = 0; n <= maxNumber; n++) {
        final hash = await sha.hash(utf8.encode('$salt$n'));
        final hex = _toHex(hash.bytes);
        if (hex == target) {
          final payload = jsonEncode(<String, Object>{
            'algorithm': algorithm,
            'challenge': challenge,
            'number': n,
            'salt': salt,
            'signature': signature,
          });
          return base64.encode(utf8.encode(payload));
        }
      }
      throw StateError('ALTCHA solution not found within maxNumber=$maxNumber');
    });
  }

  static String _toHex(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }
}
