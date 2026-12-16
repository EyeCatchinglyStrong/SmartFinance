import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for Money
void main() {
  final instance = MoneyBuilder();
  // TODO add properties to the builder and call build()

  group(Money, () {
    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String amountMinor
    test('to test the property `amountMinor`', () async {
      // TODO
    });

    // ISO 4217 alphabetic code.
    // String currency
    test('to test the property `currency`', () async {
      // TODO
    });

  });
}
