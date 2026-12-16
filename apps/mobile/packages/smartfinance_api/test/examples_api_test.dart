import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for ExamplesApi
void main() {
  final instance = SmartfinanceApi().getExamplesApi();

  group(ExamplesApi, () {
    // Split an amount into parts by integer ratios
    //
    // Copy-from reference for new endpoints. Exercises Receive[T] binding, validation, a use case, the Money kernel, and localized problem documents. Only routed when APP_ENV is not `production`. 
    //
    //Future<AllocateMoneyResponse> allocateMoneyExample(AllocateMoneyRequest allocateMoneyRequest, { String acceptLanguage, String xRequestId }) async
    test('test allocateMoneyExample', () async {
      // TODO
    });

  });
}
