import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/bundled_ingestion.dart';

const _helper = 'ir.smartfinance.notifyhelper';
const _optedIn = bool.fromEnvironment('SYNTHETIC_NOTIFICATION_CAPTURE');
const _body = 'برداشت از حساب ۱۲۳۴ مبلغ ۲۵۰ تومان فروشگاه نمونه';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('T033 reserves notification capture for the opted-in helper', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final ingestion = await openBundledIngestion(Future.value(db));

    expect(ingestion.notificationPackages, contains('com.pmb.mobile'));
    expect(ingestion.notificationPackages.contains(_helper), _optedIn);
    expect(ingestion.smsSenders, isNot(contains(_helper)));

    final unrelated = await ingestion.ingest(
      id: 'other',
      sender: 'ir.smartfinance.notifyhelper.other',
      body: _body,
      receivedAt: 1700000000000,
      channel: 'notification',
    );
    expect(unrelated, isNull);

    final imported = await ingestion.ingest(
      id: 'fixture',
      sender: _helper,
      body: _body,
      receivedAt: 1700000000000,
      channel: 'notification',
    );

    if (!_optedIn) {
      expect(imported, isNull);
      expect(await db.select(db.rawMessages).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      return;
    }

    expect(imported, isNotNull);
    final raw = await db.select(db.rawMessages).getSingle();
    final debit = await db.select(db.transactions).getSingle();
    expect(raw.sender, _helper);
    expect(raw.channel, 'notification');
    expect(raw.parseStatus, 'fallback');
    expect(debit.rawMessageId, raw.id);
    expect(debit.amountMinor, 2500);
    expect(debit.direction, 'debit');
  });
}
