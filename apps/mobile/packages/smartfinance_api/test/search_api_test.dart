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

  });
}
