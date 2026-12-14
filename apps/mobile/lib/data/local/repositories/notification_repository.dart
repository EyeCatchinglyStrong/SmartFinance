import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_database.dart';
import '../balances.dart';

abstract interface class NotificationDataSource {
  Stream<int> watchUnreadCount();
  Stream<List<Notification>> watchVisible();
  Future<List<Notification>> getVisible();
  Future<int> markIdsRead(Iterable<String> ids);
  Future<int> dismissAll();
}

class NotificationRepository implements NotificationDataSource {
  NotificationRepository(this._db, {int Function()? now}) : _now = now;

  final AppDatabase _db;
  final int Function()? _now;

  int get _timestamp => _now?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> add(
    String kind,
    Map<String, String> params,
    String route, {
    required String id,
  }) async {
    await _db
        .into(_db.notifications)
        .insert(
          NotificationsCompanion.insert(
            id: id,
            kind: kind,
            paramsJson: jsonEncode(params),
            targetRoute: route,
            createdAt: _timestamp,
          ),
        );
  }

  /// Adds the single notification associated with activating [version].
  /// The deterministic ID makes repeated or concurrent activation safe.
  Future<void> addTemplateUpdated(int version) async {
    await _db
        .into(_db.notifications)
        .insert(
          NotificationsCompanion.insert(
            id: 'template_updated:$version',
            kind: 'template_updated',
            paramsJson: jsonEncode({'version': '$version'}),
            targetRoute: '',
            createdAt: _timestamp,
          ),
          onConflict: DoNothing(),
        );
  }

  Future<int> markAllRead() =>
      (_db.update(_db.notifications)
            ..where((row) => row.readAt.isNull() & row.dismissedAt.isNull()))
          .write(NotificationsCompanion(readAt: Value(_timestamp)));

  @override
  Future<int> dismissAll() =>
      (_db.update(_db.notifications)..where((row) => row.dismissedAt.isNull()))
          .write(NotificationsCompanion(dismissedAt: Value(_timestamp)));

  @override
  Stream<int> watchUnreadCount() {
    final count = _db.notifications.id.count();
    return (_db.selectOnly(_db.notifications)
          ..addColumns([count])
          ..where(
            _db.notifications.readAt.isNull() &
                _db.notifications.dismissedAt.isNull(),
          ))
        .watchSingle()
        .map((row) => row.read(count) ?? 0);
  }

  /// Active notifications ordered newest first, with an ID tie breaker.
  @override
  Stream<List<Notification>> watchVisible() =>
      (_db.select(_db.notifications)
            ..where((row) => row.dismissedAt.isNull())
            ..orderBy([
              (row) => OrderingTerm.desc(row.createdAt),
              (row) => OrderingTerm.desc(row.id),
            ]))
          .watch();

  @override
  Future<List<Notification>> getVisible() =>
      (_db.select(_db.notifications)
            ..where((row) => row.dismissedAt.isNull())
            ..orderBy([
              (row) => OrderingTerm.desc(row.createdAt),
              (row) => OrderingTerm.desc(row.id),
            ]))
          .get();

  /// Marks only the captured active IDs read. Repeated calls are harmless.
  @override
  Future<int> markIdsRead(Iterable<String> ids) async {
    final idSet = ids.toSet();
    if (idSet.isEmpty) return 0;
    return (_db.update(_db.notifications)..where(
          (row) =>
              row.id.isIn(idSet) &
              row.readAt.isNull() &
              row.dismissedAt.isNull(),
        ))
        .write(NotificationsCompanion(readAt: Value(_timestamp)));
  }
}

final notificationRepositoryProvider = FutureProvider<NotificationRepository>((
  ref,
) async {
  final db = await ref.watch(localDatabaseProvider.future);
  return NotificationRepository(db);
});

final unreadNotificationCountProvider = StreamProvider<int>((ref) async* {
  try {
    final repo = await ref.watch(notificationRepositoryProvider.future);
    yield* repo.watchUnreadCount();
  } catch (_) {
    yield 0;
  }
});
