import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for DevicesApi
void main() {
  final instance = SmartfinanceApi().getDevicesApi();

  group(DevicesApi, () {
    // Get a single-use nonce for device registration (valid 60 s)
    //
    //Future<DeviceChallenge> createDeviceChallenge() async
    test('test createDeviceChallenge', () async {
      // TODO
    });

    // Revoke the calling device (guest or linked). For a linked device whose user token is unavailable, also deletes the linked user. Authenticated by a device or user token.
    //
    //Future deleteMyDevice({ bool deleteLinkedUser }) async
    test('test deleteMyDevice', () async {
      // TODO
    });

    // Register an anonymous device by public key and receive a guest token pair
    //
    //Future<RegisterDeviceResponse> registerDevice(RegisterDeviceRequest registerDeviceRequest) async
    test('test registerDevice', () async {
      // TODO
    });

  });
}
