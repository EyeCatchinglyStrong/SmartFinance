import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for AuthApi
void main() {
  final instance = SmartfinanceApi().getAuthApi();

  group(AuthApi, () {
    // Permanently delete the signed-in user (crypto-shred DEK, delete replica, revoke devices, emit user.deleted). Idempotent.
    //
    //Future deleteMe() async
    test('test deleteMe', () async {
      // TODO
    });

    // ALTCHA proof-of-work challenge (single-use solution, 5-minute expiry)
    //
    //Future<AltchaChallenge> getCaptchaChallenge() async
    test('test getCaptchaChallenge', () async {
      // TODO
    });

    // Current signed-in user (403 for guest tokens)
    //
    //Future<Me> getMe() async
    test('test getMe', () async {
      // TODO
    });

    // Revoke this device's refresh family and the current access token
    //
    //Future logout() async
    test('test logout', () async {
      // TODO
    });

    // Rotate a refresh token (reuse of an old token revokes the device's whole token family)
    //
    //Future<TokenPair> refreshToken(RefreshRequest refreshRequest) async
    test('test refreshToken', () async {
      // TODO
    });

    // Send a 5-digit one-time code by SMS or Bale (delivered via the OTP provider)
    //
    //Future<SendOtpResponse> sendOtp(SendOtpRequest sendOtpRequest, { String acceptLanguage }) async
    test('test sendOtp', () async {
      // TODO
    });

    // Verify the code; creates or finds the user and links this device in one transaction
    //
    //Future<VerifyOtpResponse> verifyOtp(VerifyOtpRequest verifyOtpRequest, { String acceptLanguage }) async
    test('test verifyOtp', () async {
      // TODO
    });

  });
}
