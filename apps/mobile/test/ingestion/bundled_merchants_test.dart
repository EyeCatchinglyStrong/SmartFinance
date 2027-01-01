import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ingestion/privacy/merchant_key.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    '007/T010 every bundled name has a key, and every key one category',
    () async {
      final list = jsonDecode(
        await rootBundle.loadString('assets/catalog/merchant_seed_v1.json'),
      );
      final categories = <String, String>{};
      for (final entry in list['entries'] as List) {
        final category = entry['category_id'] as String;
        for (final name in (entry['names'] as List).cast<String>()) {
          final key = merchantKey(name);
          expect(key, isNotEmpty, reason: name);
          expect(
            categories.putIfAbsent(key, () => category),
            category,
            reason: name,
          );
        }
      }

      expect(categories, hasLength(greaterThanOrEqualTo(500))); // FR-037
    },
  );
}
