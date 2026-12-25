import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for VoiceLabelResponse
void main() {
  final instance = VoiceLabelResponseBuilder();
  // TODO add properties to the builder and call build()

  group(VoiceLabelResponse, () {
    // What was recognized, scrubbed.
    // String transcript
    test('to test the property `transcript`', () async {
      // TODO
    });

    // String outcome
    test('to test the property `outcome`', () async {
      // TODO
    });

    // One when matched, several when ambiguous, none otherwise. Best first.
    // BuiltList<VoiceLabelResponseProposalsInner> proposals
    test('to test the property `proposals`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent.
    // String spokenAmountMinor
    test('to test the property `spokenAmountMinor`', () async {
      // TODO
    });

    // String spokenMerchantText
    test('to test the property `spokenMerchantText`', () async {
      // TODO
    });

    // Provenance (INV-6): what resolved the row. cache repeats an answer given minutes ago.
    // String level
    test('to test the property `level`', () async {
      // TODO
    });

    // Speech recognition model and revision. Empty when a transcript was sent.
    // String sttModelId
    test('to test the property `sttModelId`', () async {
      // TODO
    });

    // String modelId
    test('to test the property `modelId`', () async {
      // TODO
    });

    // String promptVersion
    test('to test the property `promptVersion`', () async {
      // TODO
    });

  });
}
