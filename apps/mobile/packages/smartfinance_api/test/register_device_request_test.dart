import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for RegisterDeviceRequest
void main() {
  final instance = RegisterDeviceRequestBuilder();
  // TODO add properties to the builder and call build()

  group(RegisterDeviceRequest, () {
    // Ed25519 public key, base64url (SPKI DER)
    // String publicKey
    test('to test the property `publicKey`', () async {
      // TODO
    });

    // String nonce
    test('to test the property `nonce`', () async {
      // TODO
    });

    // Ed25519 signature over the nonce bytes, base64url
    // String signature
    test('to test the property `signature`', () async {
      // TODO
    });

    // String platform
    test('to test the property `platform`', () async {
      // TODO
    });

    // String appVersion
    test('to test the property `appVersion`', () async {
      // TODO
    });

  });
}
