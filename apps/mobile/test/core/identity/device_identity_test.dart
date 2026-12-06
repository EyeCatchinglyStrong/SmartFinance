import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/identity/device_identity.dart';

void main() {
  test('DeviceIdentity generates keypair once, persists it, and signs nonces',
      () async {
    final store = InMemoryDeviceKeyStore();
    final id1 = DeviceIdentity(keyStore: store);

    final pub1 = await id1.publicKeyBase64Url();
    final sig1 = await id1.signNonceBase64Url('nonce-abc');

    // Re-creating DeviceIdentity from same store yields identical public key.
    final id2 = DeviceIdentity(keyStore: store);
    final pub2 = await id2.publicKeyBase64Url();
    expect(pub2, pub1);

    final pubBytes = base64Url.decode(base64Url.normalize(pub1));
    final sigBytes = base64Url.decode(base64Url.normalize(sig1));
    final ok = await Ed25519().verify(
      utf8.encode('nonce-abc'),
      signature: Signature(
        sigBytes,
        publicKey: SimplePublicKey(pubBytes, type: KeyPairType.ed25519),
      ),
    );
    expect(ok, isTrue);
  });
}
