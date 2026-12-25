import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for VoiceCandidate
void main() {
  final instance = VoiceCandidateBuilder();
  // TODO add properties to the builder and call build()

  group(VoiceCandidate, () {
    // Opaque device-side id, echoed back on a proposal.
    // String rowId
    test('to test the property `rowId`', () async {
      // TODO
    });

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

    // String direction
    test('to test the property `direction`', () async {
      // TODO
    });

    // DateTime occurredAt
    test('to test the property `occurredAt`', () async {
      // TODO
    });

    // Empty when the row is unlabelled.
    // String merchantDisplay
    test('to test the property `merchantDisplay`', () async {
      // TODO
    });

    // String categoryId
    test('to test the property `categoryId`', () async {
      // TODO
    });

    // Short description the device already shows, from the parsed template rather than the raw message. Often the only clue an unlabelled row carries.
    // String note
    test('to test the property `note`', () async {
      // TODO
    });

    // Who last set this row's label. A row the user labelled is never replaced silently.
    // String labelSource
    test('to test the property `labelSource`', () async {
      // TODO
    });

  });
}
