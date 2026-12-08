import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/l10n/notification_labels.dart';

Set<String> _extractPlaceholders(String template) => RegExp(r'\{([a-zA-Z0-9_]+)\}')
    .allMatches(template)
    .map((m) => m.group(1)!)
    .toSet();

void main() {
  const requiredKeys = [
    'notif_review_needed_title',
    'notif_review_needed_body',
    'notif_income_received_title',
    'notif_income_received_body',
    'notif_template_updated_title',
    'notif_template_updated_body',
  ];

  test('notification Dart catalog matches app_fa.arb and app_en.arb exactly', () {
    final faCatalog = jsonDecode(
      File('lib/core/l10n/app_fa.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final enCatalog = jsonDecode(
      File('lib/core/l10n/app_en.arb').readAsStringSync(),
    ) as Map<String, dynamic>;

    expect(NotificationLabels.fa.keys, unorderedEquals(requiredKeys));
    expect(NotificationLabels.en.keys, unorderedEquals(requiredKeys));

    for (final key in requiredKeys) {
      expect(faCatalog.containsKey(key), isTrue, reason: 'Missing $key in app_fa.arb');
      expect(enCatalog.containsKey(key), isTrue, reason: 'Missing $key in app_en.arb');

      final faTemplate = faCatalog[key] as String;
      final enTemplate = enCatalog[key] as String;

      expect(NotificationLabels.fa[key], faTemplate, reason: 'fa parity mismatch for $key');
      expect(NotificationLabels.en[key], enTemplate, reason: 'en parity mismatch for $key');

      final faPlaceholders = _extractPlaceholders(faTemplate);
      final enPlaceholders = _extractPlaceholders(enTemplate);
      expect(
        faPlaceholders,
        equals(enPlaceholders),
        reason: 'Placeholder mismatch between fa and en for $key',
      );

      if (faPlaceholders.isNotEmpty) {
        final faMeta = faCatalog['@$key'] as Map<String, dynamic>?;
        final enMeta = enCatalog['@$key'] as Map<String, dynamic>?;
        expect(faMeta, isNotNull, reason: 'Missing @$key metadata in app_fa.arb');
        expect(enMeta, isNotNull, reason: 'Missing @$key metadata in app_en.arb');

        final faDeclared =
            (faMeta!['placeholders'] as Map<String, dynamic>?)?.keys.toSet() ??
            <String>{};
        final enDeclared =
            (enMeta!['placeholders'] as Map<String, dynamic>?)?.keys.toSet() ??
            <String>{};

        expect(faDeclared, equals(faPlaceholders), reason: 'fa @$key placeholders mismatch');
        expect(enDeclared, equals(enPlaceholders), reason: 'en @$key placeholders mismatch');
      }
    }
  });
}
