import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/parse/template_engine.dart';

void main() {
  final bundle = jsonDecode(
    File('assets/catalog/bundle.v1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final templates = (bundle['templates'] as List).cast<Map<String, dynamic>>();
  final engine = TemplateEngine(templates);

  for (final template in templates) {
    final cases = (template['fixtures'] as List).cast<Map<String, dynamic>>();
    for (final (index, fixture) in cases.indexed) {
      test('${template['id']} fixture ${index + 1}', () {
        final result = engine.parse(
          fixture['input'] as String,
          bankId: template['bank_id'] as String,
          channel: template['channel'] as String,
        );
        final expected = fixture['expect'] as Map<String, dynamic>;
        expect(result, isNotNull);
        expect(result!.amountMinor, expected['amount_minor']);
        expect(result.direction, expected['direction']);
        if (expected.containsKey('last4')) {
          expect(result.fields['last4'], expected['last4']);
        }
        if (expected.containsKey('merchant_text')) {
          expect(result.fields['merchant'], expected['merchant_text']);
        }
        if (expected.containsKey('balance_after_minor')) {
          expect(result.balanceAfterMinor, expected['balance_after_minor']);
        }
      });
    }
  }
}
