import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for DashboardSummary
void main() {
  final instance = DashboardSummaryBuilder();
  // TODO add properties to the builder and call build()

  group(DashboardSummary, () {
    // int month
    test('to test the property `month`', () async {
      // TODO
    });

    // ISO 4217 alphabetic code.
    // String currency
    test('to test the property `currency`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String incomeMinor
    test('to test the property `incomeMinor`', () async {
      // TODO
    });

    // Signed 64-bit integer count of minor units (Rials for IRR), encoded as a decimal string so no client parses it as a float (INV-7). No decimal point, no exponent. 
    // String expenseMinor
    test('to test the property `expenseMinor`', () async {
      // TODO
    });

    // BuiltList<DashboardCategoryTotal> categories
    test('to test the property `categories`', () async {
      // TODO
    });

  });
}
