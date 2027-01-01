import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/parse/template_engine.dart';

/// Templates as the AI service proposes them (018 T020). It keeps the file up to date and
/// has no engine of its own, so what a phone reads with them is tested here.
void main() {
  final file = jsonDecode(
    File('../../testdata/template-proposal-vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final vectors = (file['vectors'] as List).cast<Map<String, dynamic>>();

  test('there are vectors', () => expect(vectors, isNotEmpty));

  for (final vector in vectors) {
    final engine = TemplateEngine([vector['template'] as Map<String, dynamic>]);
    final messages = (vector['messages'] as List).cast<Map<String, dynamic>>();
    for (final (index, message) in messages.indexed) {
      test('${vector['name']}, message ${index + 1}', () {
        final result = engine.parse(
          message['input'] as String,
          bankId: 'bank-mellat',
          channel: 'sms',
        );
        final expected = message['expect'] as Map<String, dynamic>;
        expect(result, isNotNull);
        expect(result!.amountMinor, expected['amount_minor']);
        expect(result.direction, expected['direction']);
        expect(result.balanceAfterMinor, expected['balance_after_minor']);
        expect(result.fields['last4'], expected['last4']);
        expect(result.fields['merchant'], expected['merchant_text']);
      });
    }
  }
}
