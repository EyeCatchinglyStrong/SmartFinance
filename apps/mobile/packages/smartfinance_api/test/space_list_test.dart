import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SpaceList
void main() {
  final instance = SpaceListBuilder();
  // TODO add properties to the builder and call build()

  group(SpaceList, () {
    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String totalBalanceMinor
    test('to test the property `totalBalanceMinor`', () async {
      // TODO
    });

    // BuiltList<SpaceSummary> spaces
    test('to test the property `spaces`', () async {
      // TODO
    });

  });
}
