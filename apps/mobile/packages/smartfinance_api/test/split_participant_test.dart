import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SplitParticipant
void main() {
  final instance = SplitParticipantBuilder();
  // TODO add properties to the builder and call build()

  group(SplitParticipant, () {
    // String memberId
    test('to test the property `memberId`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String amountMinor
    test('to test the property `amountMinor`', () async {
      // TODO
    });

    // Basis points; all participants sum to 10000
    // int percentBp
    test('to test the property `percentBp`', () async {
      // TODO
    });

  });
}
