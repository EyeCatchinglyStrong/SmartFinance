import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/maintenance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const fixedNow = 1750000000000;

  AppDatabase openInMemoryDb() {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  Future<void> seedFixtures(AppDatabase db) async {
    await db
        .into(db.rawMessages)
        .insert(
          RawMessagesCompanion.insert(
            id: 'raw-expired',
            contentHash: 'hash-raw-expired',
            channel: 'sms',
            sender: '+982000',
            body: const Value('خرید ۱۰۰,۰۰۰ ریال از فروشگاه نمونه'),
            receivedAt: fixedNow - const Duration(days: 90).inMilliseconds,
            parseStatus: 'parsed',
            templateId: const Value('tpl-bank-1'),
            purgeAfter: fixedNow,
          ),
        );
    await db
        .into(db.rawMessages)
        .insert(
          RawMessagesCompanion.insert(
            id: 'raw-strictly-expired',
            contentHash: 'hash-raw-strictly-expired',
            channel: 'notification',
            sender: 'ir.bank.app',
            body: const Value('برداشت ۲۰۰,۰۰۰ ریال از حساب'),
            receivedAt:
                fixedNow - const Duration(days: 90, seconds: 1).inMilliseconds,
            parseStatus: 'fallback',
            purgeAfter: fixedNow - 1000,
          ),
        );
    await db
        .into(db.rawMessages)
        .insert(
          RawMessagesCompanion.insert(
            id: 'raw-active',
            contentHash: 'hash-raw-active',
            channel: 'sms',
            sender: '+983000',
            body: const Value('واریز ۳۰۰,۰۰۰ ریال به حساب'),
            receivedAt: fixedNow - const Duration(days: 10).inMilliseconds,
            parseStatus: 'pending',
            purgeAfter: fixedNow + 1,
          ),
        );

    final oldDeletedAt =
        fixedNow - const Duration(days: 30, milliseconds: 1).inMilliseconds;
    final boundaryDeletedAt =
        fixedNow - const Duration(days: 30).inMilliseconds;
    final recentDeletedAt = fixedNow - const Duration(days: 15).inMilliseconds;

    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-old-deleted',
            occurredAt: oldDeletedAt - 1000,
            capturedAt: oldDeletedAt - 1000,
            amountMinor: 100000,
            direction: 'debit',
            type: 'purchase',
            status: 'auto',
            source: 'sms',
            fingerprint: 'fp-old-deleted',
            createdAt: oldDeletedAt - 1000,
            updatedAt: oldDeletedAt,
            deletedAt: Value(oldDeletedAt),
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-boundary-deleted',
            occurredAt: boundaryDeletedAt - 1000,
            capturedAt: boundaryDeletedAt - 1000,
            amountMinor: 200000,
            direction: 'debit',
            type: 'purchase',
            status: 'confirmed',
            source: 'sms',
            fingerprint: 'fp-boundary-deleted',
            createdAt: boundaryDeletedAt - 1000,
            updatedAt: boundaryDeletedAt,
            deletedAt: Value(boundaryDeletedAt),
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-recent-deleted',
            occurredAt: recentDeletedAt - 1000,
            capturedAt: recentDeletedAt - 1000,
            amountMinor: 300000,
            direction: 'credit',
            type: 'salary',
            status: 'confirmed',
            source: 'manual',
            fingerprint: 'fp-recent-deleted',
            createdAt: recentDeletedAt - 1000,
            updatedAt: recentDeletedAt,
            deletedAt: Value(recentDeletedAt),
          ),
        );
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-live',
            occurredAt: fixedNow - const Duration(days: 90).inMilliseconds,
            capturedAt: fixedNow - const Duration(days: 90).inMilliseconds,
            amountMinor: 100000,
            direction: 'debit',
            type: 'purchase',
            status: 'auto',
            source: 'sms',
            fingerprint: 'fp-live',
            rawMessageId: const Value('raw-expired'),
            createdAt: fixedNow - const Duration(days: 90).inMilliseconds,
            updatedAt: fixedNow - const Duration(days: 90).inMilliseconds,
          ),
        );
  }

  group('local-maintenance job', () {
    test('exposes the expected Workmanager task identifier', () {
      expect(localMaintenanceTask, 'local-maintenance');
    });

    test('clears expired raw bodies and hard-deletes >30-day trash while preserving active records and boundaries', () async {
      final db = openInMemoryDb();
      await seedFixtures(db);

      await runLocalMaintenance(db, fixedNow);

      final rawRows = await (db.select(
        db.rawMessages,
      )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();
      expect(rawRows.map((r) => r.id), [
        'raw-active',
        'raw-expired',
        'raw-strictly-expired',
      ]);

      final rawById = {for (final row in rawRows) row.id: row};

      final rawExpired = rawById['raw-expired']!;
      expect(rawExpired.body, isNull);
      expect(rawExpired.purgedAt, fixedNow);
      expect(rawExpired.sender, '+982000');
      expect(rawExpired.channel, 'sms');
      expect(
        rawExpired.receivedAt,
        fixedNow - const Duration(days: 90).inMilliseconds,
      );
      expect(rawExpired.contentHash, 'hash-raw-expired');
      expect(rawExpired.parseStatus, 'parsed');
      expect(rawExpired.templateId, 'tpl-bank-1');

      final rawStrictlyExpired = rawById['raw-strictly-expired']!;
      expect(rawStrictlyExpired.body, isNull);
      expect(rawStrictlyExpired.purgedAt, fixedNow);
      expect(rawStrictlyExpired.sender, 'ir.bank.app');
      expect(rawStrictlyExpired.channel, 'notification');
      expect(
        rawStrictlyExpired.receivedAt,
        fixedNow - const Duration(days: 90, seconds: 1).inMilliseconds,
      );
      expect(rawStrictlyExpired.contentHash, 'hash-raw-strictly-expired');
      expect(rawStrictlyExpired.parseStatus, 'fallback');

      final rawActive = rawById['raw-active']!;
      expect(rawActive.body, 'واریز ۳۰۰,۰۰۰ ریال به حساب');
      expect(rawActive.purgedAt, isNull);

      final txRows = await (db.select(
        db.transactions,
      )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();
      expect(txRows.map((t) => t.id), [
        'tx-boundary-deleted',
        'tx-live',
        'tx-recent-deleted',
      ]);

      final txOldDeleted = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals('tx-old-deleted'))).get();
      expect(txOldDeleted, isEmpty);

      final txById = {for (final tx in txRows) tx.id: tx};
      expect(
        txById['tx-boundary-deleted']!.deletedAt,
        fixedNow - const Duration(days: 30).inMilliseconds,
      );
      expect(
        txById['tx-recent-deleted']!.deletedAt,
        fixedNow - const Duration(days: 15).inMilliseconds,
      );
      expect(txById['tx-live']!.deletedAt, isNull);
      expect(txById['tx-live']!.rawMessageId, 'raw-expired');
    });

    test(
      'repeating runLocalMaintenance with the same fixed clock is idempotent',
      () async {
        final db = openInMemoryDb();
        await seedFixtures(db);

        await runLocalMaintenance(db, fixedNow);
        final firstRawRows = await (db.select(
          db.rawMessages,
        )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();
        final firstTxRows = await (db.select(
          db.transactions,
        )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();

        await runLocalMaintenance(db, fixedNow);
        final secondRawRows = await (db.select(
          db.rawMessages,
        )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();
        final secondTxRows = await (db.select(
          db.transactions,
        )..orderBy([(r) => OrderingTerm.asc(r.id)])).get();

        expect(secondRawRows, firstRawRows);
        expect(secondTxRows, firstTxRows);

        final rawById = {for (final row in secondRawRows) row.id: row};
        expect(rawById['raw-expired']!.purgedAt, fixedNow);
        expect(rawById['raw-expired']!.body, isNull);
        expect(rawById['raw-strictly-expired']!.purgedAt, fixedNow);
        expect(rawById['raw-strictly-expired']!.body, isNull);
        expect(rawById['raw-active']!.body, 'واریز ۳۰۰,۰۰۰ ریال به حساب');
        expect(rawById['raw-active']!.purgedAt, isNull);

        expect(secondTxRows.map((t) => t.id), [
          'tx-boundary-deleted',
          'tx-live',
          'tx-recent-deleted',
        ]);
      },
    );
  });
}
