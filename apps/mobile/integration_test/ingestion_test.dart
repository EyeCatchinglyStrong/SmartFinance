import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/data/local/vault.dart';

// Keep the worker's Dart entry point in the Patrol APK.
export 'package:smartfinance/ingestion/ingest_main.dart' show ingestMain;

void main() {
  patrolTest('SC-003 cold SMS capture committed one Mellat debit', ($) async {
    expect(
      const bool.fromEnvironment('SYNTHETIC_INBOX'),
      isTrue,
      reason: 'Run integration_test/sms_capture.py on a fresh emulator.',
    );
    // Never start the foreground ingestion path. Only inspect the worker's result.
    expect(await localVaultExists(), isTrue);
    final db = await openLocalVault();
    addTearDown(db.close);
    final raw = await db.select(db.rawMessages).getSingle();
    expect(raw.sender, '+98200033');
    expect(raw.parseStatus, 'parsed');
    final transaction = await db.select(db.transactions).getSingle();
    expect(transaction.rawMessageId, raw.id);
    expect(transaction.amountMinor, 800000);
    expect(transaction.direction, 'debit');
  });
}
