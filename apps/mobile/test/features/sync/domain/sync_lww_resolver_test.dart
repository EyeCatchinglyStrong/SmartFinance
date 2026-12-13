import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/sync/domain/sync_lww_resolver.dart';

void main() {
  group('SyncLwwResolver', () {
    test('matches every vector in shared testdata/sync-lww-vectors.json', () {
      final file = File('../../testdata/sync-lww-vectors.json');
      expect(file.existsSync(), isTrue, reason: 'shared vector file must exist');

      final decoded = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final vectors = (decoded['vectors'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(vectors.length, greaterThanOrEqualTo(40));

      LwwVersion parseVer(Map<String, dynamic> m) => LwwVersion(
            updatedAt: DateTime.parse(m['updated_at'] as String),
            version: (m['version'] as num).toInt(),
            deviceId: m['device_id'] as String,
            deleted: (m['deleted'] as bool?) ?? false,
          );

      for (final v in vectors) {
        final name = v['name'] as String;
        final current = parseVer(v['current'] as Map<String, dynamic>);
        final incoming = parseVer(v['incoming'] as Map<String, dynamic>);
        final expected = LwwOutcome.values.byName(v['expected'] as String);

        final actual = SyncLwwResolver.compare(current, incoming);
        expect(actual, equals(expected), reason: 'vector $name failed');
      }
    });
  });
}
