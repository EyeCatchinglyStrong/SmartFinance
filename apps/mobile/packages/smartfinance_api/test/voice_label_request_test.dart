import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for VoiceLabelRequest
void main() {
  final instance = VoiceLabelRequestBuilder();
  // TODO add properties to the builder and call build()

  group(VoiceLabelRequest, () {
    // A phrase the device already has as text. Sent instead of audio.
    // String transcript
    test('to test the property `transcript`', () async {
      // TODO
    });

    // String locale (default value: 'fa')
    test('to test the property `locale`', () async {
      // TODO
    });

    // The device's own shortlist, scrubbed; no raw message text, no account or card number, no IBAN, no person name. Order is not significant.
    // BuiltList<VoiceCandidate> candidates
    test('to test the property `candidates`', () async {
      // TODO
    });

    // int taxonomyVersion
    test('to test the property `taxonomyVersion`', () async {
      // TODO
    });

    // The device's clock, so «دیروز» resolves against the user's day.
    // DateTime now
    test('to test the property `now`', () async {
      // TODO
    });

  });
}
