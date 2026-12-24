import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/remote/core_api_client.dart';
import '../../data/local/balances.dart';
import '../../features/auth/data/token_store.dart';
import '../network/api_client.dart';
import 'sync_engine.dart';
import 'sync_scheduler.dart';
import 'sync_status_provider.dart';
import 'sync_store.dart';

SyncStatus createSyncStatus(Ref ref) {
  final status = SyncStatusImpl(
    () => ref.read(localDatabaseProvider.future),
    ref.read(tokenStoreProvider),
    ref.read(dioProvider),
  );
  unawaited(status.ready);
  return status;
}

DateTime? _time(String? value) {
  final ms = int.tryParse(value ?? '');
  return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
}

/// A conditional SQLite write serializes foreground and WorkManager runs
/// across isolates. An expired lease can be reclaimed after process death.
Future<void> runScheduledSync(
  AppDatabase db,
  TokenStore tokens,
  Dio api, {
  bool periodic = false,
}) async {
  final store = SyncStore(db);
  final session = await tokens.readSession();
  if (session == null ||
      session.userId == null ||
      session.userId != await store.setting('sync_owner') ||
      await store.setting('sync_enabled') != 'true') {
    return;
  }
  final now = DateTime.now();
  if (periodic &&
      !SyncScheduler.due(
        now,
        _time(await store.setting('sync_last_success_at')),
      )) {
    return;
  }
  final lease = now.add(const Duration(hours: 1)).millisecondsSinceEpoch;
  final acquired = await db.customUpdate(
    """INSERT INTO app_settings(key,value,updated_at)
 VALUES ('sync_lease','$lease',${now.millisecondsSinceEpoch})
 ON CONFLICT(key) DO UPDATE SET value=excluded.value,updated_at=excluded.updated_at
 WHERE CAST(app_settings.value AS INTEGER)<excluded.updated_at""",
  );
  if (acquired == 0) return;
  try {
    await SyncEngine(db: db, api: api, deviceId: session.deviceId).syncNow();
  } catch (_) {
    if (await store.setting('sync_enabled') == 'true') await store.fail();
    rethrow;
  } finally {
    await db.customStatement(
      "DELETE FROM app_settings WHERE key='sync_lease' AND value=?",
      [lease.toString()],
    );
  }
}

class SyncStatusImpl extends SyncStatus {
  SyncStatusImpl(this.database, this.tokens, this.api);
  final Future<AppDatabase> Function() database;
  final TokenStore tokens;
  final Dio api;
  late final _scheduler = SyncScheduler(_flushPending);
  StreamSubscription<dynamic>? _writes;
  bool _disposed = false, _active = true;
  @override
  SyncState state = SyncState.unavailable;
  @override
  bool enabled = false;
  @override
  bool signedIn = false;
  @override
  DateTime? lastSuccessAt;

  void _set(SyncState value) {
    state = value;
    if (!_disposed) notifyListeners();
  }

  @override
  late final Future<void> ready = start();
  Future<void> start() async {
    try {
      final session = await tokens.readSession();
      signedIn = session?.userId != null;
      if (!signedIn || _disposed) {
        _set(SyncState.unavailable);
        return;
      }
      final db = await database();
      final store = SyncStore(db);
      enabled =
          await store.setting('sync_enabled') == 'true' &&
          await store.setting('sync_owner') == session!.userId;
      lastSuccessAt = _time(await store.setting('sync_last_success_at'));
      if (_disposed) return;
      _writes ??= db.tableUpdates().listen((updates) {
        if (updates.any(
          (u) => const {
            'accounts',
            'transactions',
            'transaction_splits',
            'user_categories',
            'rules',
            'budgets',
          }.contains(u.table),
        )) {
          changed();
        }
      });
      _set(
        await store.setting('sync_last_error') == null
            ? SyncState.idle
            : SyncState.error,
      );
      if (enabled) {
        await SyncScheduler.periodic(true);
        if (SyncScheduler.due(DateTime.now(), lastSuccessAt)) {
          unawaited(syncNow());
        }
      }
    } catch (_) {
      _set(SyncState.error);
    }
  }

  Future<void> _flushPending() async {
    try {
      final db = await database();
      final pending = await db
          .customSelect('SELECT 1 FROM sync_changes LIMIT 1')
          .getSingleOrNull();
      if (_active && pending != null) await syncNow();
    } catch (_) {
      _set(SyncState.error);
    }
  }

  @override
  void changed() {
    if (_active && enabled && !_disposed) _scheduler.changed();
  }

  @override
  void foreground(bool active) {
    _active = active;
    if (!active) {
      _scheduler.pause();
    } else {
      changed();
    }
  }

  @override
  Future<void> syncNow() async {
    if (!enabled || _disposed || state == SyncState.syncing) return;
    _set(SyncState.syncing);
    try {
      final db = await database();
      await runScheduledSync(db, tokens, api);
      lastSuccessAt = _time(
        await SyncStore(db).setting('sync_last_success_at'),
      );
      _set(SyncState.idle);
    } catch (_) {
      enabled =
          await SyncStore(await database()).setting('sync_enabled') == 'true';
      signedIn = (await tokens.readSession())?.userId != null;
      _set(SyncState.error);
    }
  }

  @override
  Future<ReplicaInfo?> replica() async {
    if ((await tokens.readSession())?.userId == null) return null;
    final data = await CoreApiClient(api).getSyncStatus();
    if (!data.hasReplica) return null;
    return (
      count: data.recordCount,
      devices: data.syncingDevices30d,
      lastPush: data.lastPushAt?.toLocal(),
    );
  }

  @override
  Future<void> enable({required bool restore}) async {
    final owner = (await tokens.readSession())?.userId;
    if (owner == null) throw StateError('Sign in before enabling sync');
    await SyncStore(await database()).enable(owner, restore: restore);
    enabled = true;
    await SyncScheduler.periodic(true);
    await syncNow();
  }

  @override
  Future<void> stop({required bool deleteReplica}) async {
    final store = SyncStore(await database());
    await store.pause();
    enabled = false;
    _scheduler.pause();
    _set(SyncState.idle);
    await SyncScheduler.periodic(false);
    if (deleteReplica) {
      final owner = await store.setting('sync_owner');
      if (owner == null || owner != (await tokens.readSession())?.userId) {
        throw StateError('Sync owner changed');
      }
      final lease = int.tryParse(await store.setting('sync_lease') ?? '') ?? 0;
      if (lease > DateTime.now().millisecondsSinceEpoch) {
        throw StateError('Sync still running');
      }
      await CoreApiClient(api).deleteSyncReplica();
      await store.clear();
      lastSuccessAt = null;
      _set(SyncState.idle);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _scheduler.pause();
    _writes?.cancel();
    super.dispose();
  }
}
