import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';
import 'settings_repository.dart';

class RawMessageRepository {
  RawMessageRepository(this._db) : _settings = SettingsRepository(_db);

  final AppDatabase _db;
  final SettingsRepository _settings;

  Future<String> insertIfNew(
    String channel,
    String sender,
    String body,
    int receivedAt, {
    required String id,
  }) async {
    final hash = await Sha256().hash(
      utf8.encode(jsonEncode([sender, body, receivedAt])),
    );
    final contentHash = hash.bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.rawMessages,
      )..where((row) => row.contentHash.equals(contentHash))).getSingleOrNull();
      if (existing != null) return existing.id;
      final retention = Duration(days: await _settings.rawRetentionDays());
      await _db
          .into(_db.rawMessages)
          .insert(
            RawMessagesCompanion.insert(
              id: id,
              contentHash: contentHash,
              channel: channel,
              sender: sender,
              body: Value(body),
              receivedAt: receivedAt,
              parseStatus: 'pending',
              purgeAfter: receivedAt + retention.inMilliseconds,
            ),
          );
      return id;
    });
  }

  Future<void> markParsed(
    String id, {
    required String status,
    String? templateId,
    int? bundleVersion,
  }) async {
    await (_db.update(
      _db.rawMessages,
    )..where((row) => row.id.equals(id))).write(
      RawMessagesCompanion(
        parseStatus: Value(status),
        templateId: Value(templateId),
        bundleVersion: Value(bundleVersion),
      ),
    );
  }

  Future<int> purgeExpired(int now) =>
      (_db.update(_db.rawMessages)..where(
            (row) =>
                row.purgeAfter.isSmallerOrEqualValue(now) &
                row.purgedAt.isNull(),
          ))
          .write(
            RawMessagesCompanion(body: const Value(null), purgedAt: Value(now)),
          );
}
