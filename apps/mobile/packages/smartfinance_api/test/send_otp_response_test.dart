import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SendOtpResponse
void main() {
  final instance = SendOtpResponseBuilder();
  // TODO add properties to the builder and call build()

  group(SendOtpResponse, () {
    // seconds the code is valid (120)
    // int expiresIn
    test('to test the property `expiresIn`', () async {
      // TODO
    });

    // seconds until resend is allowed (60)
    // int resendAfter
    test('to test the property `resendAfter`', () async {
      // TODO
    });

    // OtpChannel channel
    test('to test the property `channel`', () async {
      // TODO
    });

  });
}
