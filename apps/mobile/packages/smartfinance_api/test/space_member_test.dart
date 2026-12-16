import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SpaceMember
void main() {
  final instance = SpaceMemberBuilder();
  // TODO add properties to the builder and call build()

  group(SpaceMember, () {
    // String id
    test('to test the property `id`', () async {
      // TODO
    });

    // User-chosen display name, envelope-encrypted at rest, never logged.
    // String nickname
    test('to test the property `nickname`', () async {
      // TODO
    });

    // String role
    test('to test the property `role`', () async {
      // TODO
    });

    // String kind
    test('to test the property `kind`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String balanceMinor
    test('to test the property `balanceMinor`', () async {
      // TODO
    });

  });
}
