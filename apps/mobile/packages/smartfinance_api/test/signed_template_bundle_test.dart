import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SignedTemplateBundle
void main() {
  final instance = SignedTemplateBundleBuilder();
  // TODO add properties to the builder and call build()

  group(SignedTemplateBundle, () {
    // int bundleVersion
    test('to test the property `bundleVersion`', () async {
      // TODO
    });

    // int taxonomyVersion
    test('to test the property `taxonomyVersion`', () async {
      // TODO
    });

    // String keyId
    test('to test the property `keyId`', () async {
      // TODO
    });

    // Ed25519 signature (base64url) over the exact bytes of `bundle` after base64url decoding
    // String signature
    test('to test the property `signature`', () async {
      // TODO
    });

    // DateTime publishedAt
    test('to test the property `publishedAt`', () async {
      // TODO
    });

    // base64url of canonical JSON (RFC 8785) matching catalog/templates/bundle.schema.json
    // String bundle
    test('to test the property `bundle`', () async {
      // TODO
    });

  });
}
