import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for SearchApi
void main() {
  final instance = SmartfinanceApi().getSearchApi();

  group(SearchApi, () {
    // Turn a natural-language ledger query into a structured filter (RAG over taxonomy + merchant catalog). The device applies the filter locally.
    //
    //Future<InterpretResponse> interpretSearch(InterpretRequest interpretRequest) async
    test('test interpretSearch', () async {
      // TODO
    });

    // Resolve a spoken Persian phrase to one of the caller's own transactions, as a proposal to label it. Nothing is created and nothing is written: the device writes locally after the user confirms (INV-3). Audio and the candidate rows are used for this request only and are neither logged nor stored; the raw message text never leaves the device (INV-1) and the candidates are scrubbed on it (INV-2). Reaches the AI service only through this endpoint (INV-4, ADR-0017). A device may send 60 requests an hour.
    //
    //Future<VoiceLabelResponse> resolveVoiceLabel(VoiceLabelRequest request, { MultipartFile audio }) async
    test('test resolveVoiceLabel', () async {
      // TODO
    });

  });
}
