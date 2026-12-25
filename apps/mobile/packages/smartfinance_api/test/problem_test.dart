import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for Problem
void main() {
  //final instance = ProblemBuilder();
  // TODO add properties to the builder and call build()

  group(Problem, () {
    // Stable identifier under https://smartfinance.ir/problems/.
    // String type
    test('to test the property `type`', () async {
      // TODO
    });

    // Short localized summary.
    // String title
    test('to test the property `title`', () async {
      // TODO
    });

    // int status
    test('to test the property `status`', () async {
      // TODO
    });

    // Localized human-readable explanation. Never contains stack traces.
    // String detail
    test('to test the property `detail`', () async {
      // TODO
    });

    // Request path that produced the error.
    // String instance
    test('to test the property `instance`', () async {
      // TODO
    });

    // String requestId
    test('to test the property `requestId`', () async {
      // TODO
    });

    // BuiltList<InvalidParam> invalidParams
    test('to test the property `invalidParams`', () async {
      // TODO
    });

  });
}
