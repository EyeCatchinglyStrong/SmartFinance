import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/crypto/secret_guard.dart';

void main() {
  final vectors = jsonDecode(
    File('../../testdata/crypto-address-vectors.json').readAsStringSync(),
  );
  for (final vector in vectors['vectors']) {
    test('secret refusal: ${vector["id"]}', () {
      expect(containsWalletSecret(vector['input']), vector['refused_secret']);
    });
  }
  test('guard covers pasted labels and URI parameters', () {
    final words = List.filled(12, 'abandon').join('  ');
    expect(containsWalletSecret('wallet: $words'), isTrue);
    expect(
      containsWalletSecret(
        'bitcoin:example?label=${Uri.encodeComponent(words)}',
      ),
      isTrue,
    );
    expect(containsWalletSecret('ordinary savings'), isFalse);
  });
}
