import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/crypto/public_address.dart';

void main() {
  final vectors = jsonDecode(
    File('../../testdata/crypto-address-vectors.json').readAsStringSync(),
  );
  for (final vector in vectors['vectors']) {
    test(vector['id'], () {
      String validate() =>
          publicAddress(vector['input'], vector['network'] ?? 'ethereum');
      if (vector['valid'] == true) {
        expect(validate(), vector['normalized']);
      } else {
        expect(validate, throwsFormatException);
      }
    });
  }
}
