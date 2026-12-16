import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for CryptoPrice
void main() {
  final instance = CryptoPriceBuilder();
  // TODO add properties to the builder and call build()

  group(CryptoPrice, () {
    // String symbol
    test('to test the property `symbol`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String usdCents
    test('to test the property `usdCents`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String irrMinor
    test('to test the property `irrMinor`', () async {
      // TODO
    });

    // Basis points (1% = 100); not money
    // int change24hBp
    test('to test the property `change24hBp`', () async {
      // TODO
    });

  });
}
