import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SpaceDetail
void main() {
  final instance = SpaceDetailBuilder();
  // TODO add properties to the builder and call build()

  group(SpaceDetail, () {
    // String id
    test('to test the property `id`', () async {
      // TODO
    });

    // String name
    test('to test the property `name`', () async {
      // TODO
    });

    // String myMemberId
    test('to test the property `myMemberId`', () async {
      // TODO
    });

    // String myRole
    test('to test the property `myRole`', () async {
      // TODO
    });

    // Present for the owner only
    // String inviteCode
    test('to test the property `inviteCode`', () async {
      // TODO
    });

    // DateTime inviteExpiresAt
    test('to test the property `inviteExpiresAt`', () async {
      // TODO
    });

    // ISO 4217 alphabetic code.
    // String currency
    test('to test the property `currency`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String totalSpentMinor
    test('to test the property `totalSpentMinor`', () async {
      // TODO
    });

    // BuiltList<SpaceMember> members
    test('to test the property `members`', () async {
      // TODO
    });

    // BuiltList<Settlement> pendingSettlements
    test('to test the property `pendingSettlements`', () async {
      // TODO
    });

    // SpaceExpensePage expenses
    test('to test the property `expenses`', () async {
      // TODO
    });

  });
}
