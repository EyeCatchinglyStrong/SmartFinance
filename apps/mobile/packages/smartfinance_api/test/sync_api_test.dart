import 'package:test/test.dart';
import 'package:smartfinance_api/smartfinance_api.dart';


/// tests for SyncApi
void main() {
  final instance = SmartfinanceApi().getSyncApi();

  group(SyncApi, () {
    // Delete the caller's replica rows and rollups (the account remains)
    //
    //Future deleteSyncReplica() async
    test('test deleteSyncReplica', () async {
      // TODO
    });

    // Monthly totals by category from rollups (synced users only; no per-transaction data)
    //
    //Future<DashboardSummary> getDashboardSummary(int month) async
    test('test getDashboardSummary', () async {
      // TODO
    });

    // Whether the caller has a replica, its size, and how many devices synced in the last 30 days
    //
    //Future<SyncStatus> getSyncStatus() async
    test('test getSyncStatus', () async {
      // TODO
    });

    // Records changed after the cursor (server sequence), up to 500 per page
    //
    //Future<SyncPullResponse> syncPull(String cursor, { int limit }) async
    test('test syncPull', () async {
      // TODO
    });

    // Upsert up to 500 changed records (LWW per record); one transaction per batch
    //
    //Future<SyncPushResponse> syncPush(String idempotencyKey, SyncPushRequest syncPushRequest) async
    test('test syncPush', () async {
      // TODO
    });

  });
}
