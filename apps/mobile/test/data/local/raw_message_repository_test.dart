import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/raw_message_repository.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/local/repositories/transaction_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  group('RawMessageRepository deduplication', () {
    test(
      'deduplicates identical sender, body, and receivedAt and inserts distinct variations',
      () async {
        final db = openInMemoryDb();
        final repo = RawMessageRepository(db);
        const receivedAt = 1700000000000;
        const sender = '+982000';
        const body = 'برداشت ۵۰,۰۰۰ ریال از حساب ۱۲۳۴';

        final firstId = await repo.insertIfNew(
          'sms',
          sender,
          body,
          receivedAt,
          id: 'raw-1',
        );
        expect(firstId, 'raw-1');

        final duplicateId = await repo.insertIfNew(
          'sms',
          sender,
          body,
          receivedAt,
          id: 'raw-2',
        );
        expect(duplicateId, 'raw-1');

        var rows = await db.select(db.rawMessages).get();
        expect(rows, hasLength(1));
        expect(rows.single.id, 'raw-1');

        final diffSenderId = await repo.insertIfNew(
          'sms',
          '+983000',
          body,
          receivedAt,
          id: 'raw-3',
        );
        expect(diffSenderId, 'raw-3');

        final diffBodyId = await repo.insertIfNew(
          'sms',
          sender,
          'واریز ۷۵,۰۰۰ ریال به حساب ۱۲۳۴',
          receivedAt,
          id: 'raw-4',
        );
        expect(diffBodyId, 'raw-4');

        final diffTimeId = await repo.insertIfNew(
          'sms',
          sender,
          body,
          receivedAt + 1000,
          id: 'raw-5',
        );
        expect(diffTimeId, 'raw-5');

        rows = await (db.select(
          db.rawMessages,
        )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
        expect(rows.map((row) => row.id), ['raw-1', 'raw-3', 'raw-4', 'raw-5']);
      },
    );
  });

  group('RawMessageRepository retention & purge', () {
    test('uses 90-day default retention when raw_retention_days is unset', () async {
      final db = openInMemoryDb();
      final repo = RawMessageRepository(db);
      const receivedAt = 1700000000000;

      final id = await repo.insertIfNew(
        'sms',
        '+982000',
        'برداشت ۵۰,۰۰۰ ریال از حساب ۱۲۳۴',
        receivedAt,
        id: 'raw-default',
      );
      expect(id, 'raw-default');

      final row = await (db.select(
        db.rawMessages,
      )..where((row) => row.id.equals('raw-default'))).getSingle();
      expect(
        row.purgeAfter,
        receivedAt + const Duration(days: 90).inMilliseconds,
      );
      expect(row.purgedAt, isNull);
    });

    test('uses configured app_settings.raw_retention_days', () async {
      final db = openInMemoryDb();
      final settings = SettingsRepository(db);
      final repo = RawMessageRepository(db);
      const receivedAt = 1700000000000;

      await settings.setRawRetentionDays(14);

      final id = await repo.insertIfNew(
        'sms',
        '+982000',
        'برداشت ۵۰,۰۰۰ ریال از حساب ۱۲۳۴',
        receivedAt,
        id: 'raw-14d',
      );
      expect(id, 'raw-14d');

      final row = await (db.select(
        db.rawMessages,
      )..where((row) => row.id.equals('raw-14d'))).getSingle();
      expect(
        row.purgeAfter,
        receivedAt + const Duration(days: 14).inMilliseconds,
      );
      expect(row.purgedAt, isNull);
    });

    test(
      'retains body before purge boundary, clears body at exact boundary, and preserves metadata & transaction link',
      () async {
        final db = openInMemoryDb();
        final settings = SettingsRepository(db);
        final rawRepo = RawMessageRepository(db);
        final txRepo = TransactionRepository(db, now: () => 1700000005000);
        const receivedAt = 1700000000000;
        const body = 'برداشت ۵۰,۰۰۰ ریال از حساب ۱۲۳۴';
        final expectedPurgeAfter =
            receivedAt + const Duration(days: 14).inMilliseconds;

        await settings.setRawRetentionDays(14);

        final rawId = await rawRepo.insertIfNew(
          'sms',
          '+982000',
          body,
          receivedAt,
          id: 'raw-link',
        );
        expect(rawId, 'raw-link');

        await rawRepo.markParsed(
          'raw-link',
          status: 'parsed',
          templateId: 'tpl-bank-1',
        );

        final beforePurgeRow = await (db.select(
          db.rawMessages,
        )..where((row) => row.id.equals('raw-link'))).getSingle();
        expect(beforePurgeRow.purgeAfter, expectedPurgeAfter);

        final txId = await txRepo.insertCaptured(
          TransactionsCompanion.insert(
            id: 'tx-link',
            occurredAt: receivedAt,
            capturedAt: receivedAt,
            amountMinor: 50000,
            direction: 'debit',
            type: 'purchase',
            status: 'auto',
            source: 'sms',
            fingerprint: '',
            rawMessageId: const Value('raw-link'),
            createdAt: receivedAt,
            updatedAt: receivedAt,
          ),
          sender: '+982000',
          last4: '1234',
        );
        expect(txId, 'tx-link');

        final preBoundaryPurged = await rawRepo.purgeExpired(
          expectedPurgeAfter - 1,
        );
        expect(preBoundaryPurged, 0);

        final retainedRow = await (db.select(
          db.rawMessages,
        )..where((row) => row.id.equals('raw-link'))).getSingle();
        expect(retainedRow.body, body);
        expect(retainedRow.purgedAt, isNull);

        final boundaryPurged = await rawRepo.purgeExpired(expectedPurgeAfter);
        expect(boundaryPurged, 1);

        final purgedRow = await (db.select(
          db.rawMessages,
        )..where((row) => row.id.equals('raw-link'))).getSingle();
        expect(purgedRow.body, isNull);
        expect(purgedRow.purgedAt, expectedPurgeAfter);
        expect(purgedRow.sender, '+982000');
        expect(purgedRow.channel, 'sms');
        expect(purgedRow.receivedAt, receivedAt);
        expect(purgedRow.contentHash, beforePurgeRow.contentHash);
        expect(purgedRow.parseStatus, 'parsed');
        expect(purgedRow.templateId, 'tpl-bank-1');
        expect(purgedRow.purgeAfter, expectedPurgeAfter);

        final linkedTx = await (db.select(
          db.transactions,
        )..where((row) => row.id.equals('tx-link'))).getSingle();
        expect(linkedTx.rawMessageId, 'raw-link');

        final repeatPurged = await rawRepo.purgeExpired(
          expectedPurgeAfter + 1000,
        );
        expect(repeatPurged, 0);

        final afterRepeatRow = await (db.select(
          db.rawMessages,
        )..where((row) => row.id.equals('raw-link'))).getSingle();
        expect(afterRepeatRow.purgedAt, expectedPurgeAfter);
      },
    );
  });
}
