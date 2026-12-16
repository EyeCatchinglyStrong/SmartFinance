import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';

// tests for SyncPulledRecord
void main() {
  final instance = SyncPulledRecordBuilder();
  // TODO add properties to the builder and call build()

  group(SyncPulledRecord, () {
    // SyncTable table
    test('to test the property `table`', () async {
      // TODO
    });

    // Device-generated UUIDv7
    // String id
    test('to test the property `id`', () async {
      // TODO
    });

    // int version
    test('to test the property `version`', () async {
      // TODO
    });

    // DateTime updatedAt
    test('to test the property `updatedAt`', () async {
      // TODO
    });

    // DateTime deletedAt
    test('to test the property `deletedAt`', () async {
      // TODO
    });

    // Allow-listed columns for the table (see specs/016-cloud-sync/data-model.md). Money fields are MinorUnits strings. Unknown keys are rejected.
    // BuiltMap<String, JsonObject> fields
    test('to test the property `fields`', () async {
      // TODO
    });

    // String serverSeq
    test('to test the property `serverSeq`', () async {
      // TODO
    });

  });
}
