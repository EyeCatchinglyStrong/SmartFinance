import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';
import 'package:smartfinance/ingestion/native_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ir.smartfinance/capture');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AppDatabase db;
  late List<String> inbox;
  late List<String> committedAtAck;
  late bool loseAck;

  NativeCapture capture() =>
      NativeCapture(() => openBundledIngestion(Future.value(db)), () async {});

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    inbox = ['first'];
    committedAtAck = [];
    loseAck = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'drainInbox') {
        return [
          for (final hash in inbox)
            {
              'contentHash': hash,
              'channel': 'sms',
              'sender': 'BankMellat',
              'receivedAt': 1700000000000,
              'body': hash == 'first'
                  ? 'برداشت از حساب ۱۲۳۴ مبلغ ۲۵۰ ریال فروشگاه نمونه'
                  : 'برداشت ۱۰۰۰ ریال',
            },
        ];
      }
      final hash = call.arguments['contentHashes'].single as String;
      final raw = await (db.select(
        db.rawMessages,
      )..where((row) => row.id.equals(hash))).getSingle();
      committedAtAck.add('$hash:${raw.parseStatus}');
      if (loseAck) throw PlatformException(code: 'interrupted');
      inbox.remove(hash);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await db.customStatement("""
      CREATE TRIGGER reject_first AFTER INSERT ON transactions
      WHEN NEW.raw_message_id = 'first'
      BEGIN SELECT RAISE(ABORT, 'synthetic write failure'); END
    """);
  });

  test(
    'rollback leaves the failed item queued and later items can commit',
    () async {
      inbox.add('second');
      await expectLater(capture().drain(), throwsA(isA<StateError>()));
      expect(inbox, ['first']);
      expect(committedAtAck, ['second:fallback']);
      expect(await db.select(db.accounts).get(), isEmpty);
      expect(
        (await db.select(db.transactions).getSingle()).rawMessageId,
        'second',
      );
      await db.customStatement('DROP TRIGGER reject_first');
      loseAck = true;
      await expectLater(capture().drain(), throwsA(isA<PlatformException>()));
      expect(committedAtAck.last, 'first:parsed');
      expect(await db.select(db.transactions).get(), hasLength(2));
      loseAck = false;
      await capture().drain();
      expect(inbox, isEmpty);
      expect(await db.select(db.transactions).get(), hasLength(2));
      expect(await db.select(db.accounts).get(), hasLength(1));
    },
  );

  test(
    'a failed raw write keeps the native copy and hides SQL parameters',
    () async {
      await db.customStatement("""
      CREATE TRIGGER reject_raw BEFORE INSERT ON raw_messages
      BEGIN SELECT RAISE(ABORT, 'synthetic write failure'); END
    """);
      await expectLater(capture().drain(), throwsA(isA<StateError>()));
      expect(inbox, ['first']);
      expect(committedAtAck, isEmpty);
      expect(await db.select(db.rawMessages).get(), isEmpty);
    },
  );

  test(
    'commit failure leaves the native message available for replay',
    () async {
      await db.customStatement('DROP TRIGGER reject_first');
      await db.customStatement('PRAGMA foreign_keys = ON');
      await db.customStatement(
        'CREATE TABLE guard (id TEXT REFERENCES accounts(id) DEFERRABLE INITIALLY DEFERRED)',
      );
      await db.customStatement("""
      CREATE TRIGGER reject_commit AFTER INSERT ON transactions
      BEGIN INSERT INTO guard VALUES ('missing'); END
    """);
      await expectLater(capture().drain(), throwsA(isA<StateError>()));
      expect(inbox, ['first']);
      expect(committedAtAck, isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      await db.customStatement('DROP TRIGGER reject_commit');
      await capture().drain();
      expect(committedAtAck, ['first:parsed']);
    },
  );

  test('initial failure and five retries leave a durable failed row across restarts', () async {
    for (var attempt = 0; attempt < 5; attempt++) {
      await expectLater(capture().drain(), throwsA(isA<StateError>()));
      expect(inbox, ['first']);
      expect(committedAtAck, isEmpty);
    }
    await capture().drain();
    expect(inbox, isEmpty);
    expect(committedAtAck, ['first:failed']);
    expect((await db.select(db.rawMessages).getSingle()).body, isNotNull);
    await db.customStatement('DROP TRIGGER reject_first');
    inbox.add('first');
    await capture().drain();
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.accounts).get(), isEmpty);
  });
}
