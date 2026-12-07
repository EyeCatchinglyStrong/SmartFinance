import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';

class NotificationRepository {
  NotificationRepository(this._db);

  final AppDatabase _db;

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
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<int> markAllRead() =>
      (_db.update(
        _db.notifications,
      )..where((row) => row.readAt.isNull() & row.dismissedAt.isNull())).write(
        NotificationsCompanion(
          readAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  Future<int> dismissAll() =>
      (_db.update(
        _db.notifications,
      )..where((row) => row.dismissedAt.isNull())).write(
        NotificationsCompanion(
          dismissedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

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
}
