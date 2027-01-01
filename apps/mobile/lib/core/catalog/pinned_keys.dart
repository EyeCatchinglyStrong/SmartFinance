import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

const baselinePublicKey = 'WSufVRO8OQYZnVVxajfEnZCS8UeZUBRrjylctH6h87U';

class PinnedKeys {
  const PinnedKeys({
    this.currentId = const String.fromEnvironment('CATALOG_UPDATE_KEY_ID'),
    this.currentKey = const String.fromEnvironment('CATALOG_UPDATE_PUBLIC_KEY'),
    this.nextId = const String.fromEnvironment('CATALOG_NEXT_KEY_ID'),
    this.nextKey = const String.fromEnvironment('CATALOG_NEXT_PUBLIC_KEY'),
    this.debugBuild = kDebugMode,
  });

  final String currentId;
  final String currentKey;
  final String nextId;
  final String nextKey;
  final bool debugBuild;

  String lookup(String id) {
    final development = RegExp(
      r'(^|[-_.])(dev|debug)([-_.]|$)',
      caseSensitive: false,
    );
    if (id.isEmpty || (!debugBuild && development.hasMatch(id))) {
      throw const FormatException('Unsupported catalog signing key');
    }
    if (id == currentId && currentKey.isNotEmpty) return currentKey;
    if (id == nextId && nextKey.isNotEmpty) return nextKey;
    throw const FormatException('Unknown catalog signing key');
  }
}

Future<void> verifyCatalog(
  List<int> bytes,
  String signature,
  String key,
) async {
  final verified = await Ed25519().verify(
    bytes,
    signature: Signature(
      base64Url.decode(base64Url.normalize(signature.trim())),
      publicKey: SimplePublicKey(
        base64Url.decode(base64Url.normalize(key)),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!verified) throw const FormatException('Invalid catalog signature');
}
