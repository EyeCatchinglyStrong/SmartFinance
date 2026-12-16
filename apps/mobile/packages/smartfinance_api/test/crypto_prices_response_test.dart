import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for CryptoPricesResponse
void main() {
  final instance = CryptoPricesResponseBuilder();
  // TODO add properties to the builder and call build()

  group(CryptoPricesResponse, () {
    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String usdtIrrMinor
    test('to test the property `usdtIrrMinor`', () async {
      // TODO
    });

    // bool isStale
    test('to test the property `isStale`', () async {
      // TODO
    });

    // DateTime pricedAt
    test('to test the property `pricedAt`', () async {
      // TODO
    });

    // BuiltList<CryptoPrice> prices
    test('to test the property `prices`', () async {
      // TODO
    });

  });
}
