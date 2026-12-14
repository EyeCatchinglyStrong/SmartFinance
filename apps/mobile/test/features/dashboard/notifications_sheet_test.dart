import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/notification_repository.dart';
import 'package:smartfinance/features/dashboard/notifications_sheet.dart';
import 'package:smartfinance/data/local/app_database.dart' as db;

import '../../helpers/golden.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  receiptGoldenTest(
    description: 'M05 Calm v2 populated notifications',
    fileName: 'notifications_sheet_populated',
    size: const Size(420, 860),
    builder: () => _NotificationsGolden(empty: false),
  );
  receiptGoldenTest(
    description: 'M05 Calm v2 empty notifications',
    fileName: 'notifications_sheet_empty',
    size: const Size(420, 860),
    builder: () => _NotificationsGolden(empty: true),
  );

  late AppDatabase db;
  late NotificationRepository repository;
  late _FakeNotificationDataSource source;

  Future<void> seed({
    required String id,
    required String kind,
    required String params,
    int createdAt = 100,
    int? readAt,
    int? dismissedAt,
    String route = '',
  }) async {
    await db
        .into(db.notifications)
        .insert(
          NotificationsCompanion.insert(
            id: id,
            kind: kind,
            paramsJson: params,
            targetRoute: route,
            createdAt: createdAt,
            readAt: Value(readAt),
            dismissedAt: Value(dismissedAt),
          ),
        );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    repository = NotificationRepository(db, now: () => 777);
    source = _FakeNotificationDataSource();
  });
  tearDown(() async {
    await db.close();
    await source.changes.close();
  });

  test('active notifications are newest first with stable ID tie-break and captured read is idempotent', () async {
    await seed(
      id: 'old',
      kind: 'review_needed',
      params: '{"count":1}',
      createdAt: 1,
    );
    await seed(
      id: 'tie-a',
      kind: 'review_needed',
      params: '{"count":1}',
      createdAt: 2,
    );
    await seed(
      id: 'tie-z',
      kind: 'review_needed',
      params: '{"count":1}',
      createdAt: 2,
    );
    await seed(
      id: 'gone',
      kind: 'review_needed',
      params: '{"count":1}',
      dismissedAt: 3,
    );

    final visible = await repository.watchVisible().first;
    expect(visible.map((row) => row.id), ['tie-z', 'tie-a', 'old']);
    expect(await repository.markIdsRead([]), 0);
    expect(await repository.markIdsRead(['tie-z', 'tie-a']), 2);
    expect(await repository.markIdsRead(['tie-z', 'tie-a']), 0);
    expect(
      (await (db.select(
        db.notifications,
      )..where((row) => row.id.equals('tie-z'))).getSingle()).readAt,
      777,
    );
    expect(
      (await (db.select(
        db.notifications,
      )..where((row) => row.id.equals('old'))).getSingle()).readAt,
      isNull,
    );
    await repository.dismissAll();
    expect(await repository.getVisible(), isEmpty);
  });

  test(
    'dismiss-all clears unread unsupported and malformed repository rows',
    () async {
      await seed(id: 'unsupported', kind: 'security', params: '{}');
      await seed(id: 'malformed', kind: 'review_needed', params: '{broken');

      expect(await repository.watchUnreadCount().first, 2);
      expect(await repository.dismissAll(), 2);
      expect(await repository.watchUnreadCount().first, 0);
      expect(await repository.getVisible(), isEmpty);
    },
  );

  testWidgets(
    'clear all remains available when active rows are unsupported or malformed',
    (tester) async {
      source.add(_row(id: 'unsupported', kind: 'security', params: '{}'));
      source.add(
        _row(id: 'malformed', kind: 'review_needed', params: '{broken'),
      );
      final router = buildAppRouter(
        initialLocation: '/dashboard/notifications',
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationDataSourceProvider.overrideWith((ref) async => source),
          ],
          child: SmartFinanceApp(
            router: router,
            designVersion: AppDesignVersion.calmV2,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('اعلانی وجود ندارد'), findsOneWidget);
      final clearAll = find.widgetWithText(TextButton, 'پاک کردن همه');
      expect(tester.widget<TextButton>(clearAll).onPressed, isNotNull);
      await tester.tap(clearAll);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(source.dismissAllCalls, 1);
      expect(source.rows, isEmpty);
    },
  );

  testWidgets(
    'opening captures unread count, reads only captured rendered IDs, and clear all empties sheet',
    (tester) async {
      source.add(
        _row(
          id: 'review',
          kind: 'review_needed',
          params: '{"count":"2"}',
          createdAt: 200,
        ),
      );
      source.add(
        _row(
          id: 'dismissed',
          kind: 'template_updated',
          params: '{"version":"2"}',
          dismissedAt: 10,
        ),
      );
      source.add(_row(id: 'invalid', kind: 'security', params: '{}'));
      final router = buildAppRouter(
        initialLocation: '/dashboard/notifications',
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationDataSourceProvider.overrideWith((ref) async => source),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('۲ پیام جدید ثبت شده است'), findsOneWidget);
      expect(find.text('تراکنش‌های نیازمند بازبینی'), findsOneWidget);
      expect(find.text('Notifications and financial alerts'), findsNothing);
      source.add(
        _row(
          id: 'arrived-late',
          kind: 'template_updated',
          params: '{"version":"3"}',
          createdAt: 300,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text('قالب پیامک بانک‌ها به‌روزرسانی شد (نسخه ۳)'),
        findsOneWidget,
      );
      expect(source.markedIds, ['review']);
      expect(source.markedIds, isNot(contains('arrived-late')));

      await tester.tap(find.text('پاک کردن همه'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('اعلانی وجود ندارد'), findsOneWidget);
      expect(find.text('بستن و بازگشت به داشبورد'), findsOneWidget);
      expect(source.dismissAllCalls, 1);
      await tester.tap(find.text('بستن و بازگشت به داشبورد'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(router.state.uri.path, '/dashboard');
    },
  );

  testWidgets(
    'typed actions route only to allowed named destinations and transaction ID path parameter',
    (tester) async {
      source.add(
        _row(
          id: 'income',
          kind: 'income_received',
          params: jsonEncode({
            'amount_rial': '2500',
            'transaction_id': 'txn-77',
          }),
          route: '/ledger/txn-77',
        ),
      );
      source.add(
        _row(
          id: 'blocked-income',
          kind: 'income_received',
          params: jsonEncode({
            'amount_rial': '2500',
            'transaction_id': 'txn-88',
          }),
          route: '/budget',
        ),
      );
      for (final id in ['new', 'filter', 'trash', 'bad/id', 'bad%2Fsegment']) {
        source.add(
          _row(
            id: 'unsafe-$id',
            kind: 'income_received',
            params: jsonEncode({'amount_rial': '2500', 'transaction_id': id}),
            route: '/ledger/$id',
          ),
        );
      }
      source.add(_row(id: 'bad-json', kind: 'review_needed', params: '{bad'));
      source.add(_row(id: 'bad-kind', kind: 'backup_completed', params: '{}'));
      final router = buildAppRouter(
        initialLocation: '/dashboard/notifications',
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationDataSourceProvider.overrideWith((ref) async => source),
          ],
          child: SmartFinanceApp(router: router),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('پیامک واریز حقوق پردازش شد'), findsNWidgets(7));
      expect(
        find.byKey(const ValueKey('notification-action-blocked-income')),
        findsNothing,
      );
      for (final id in ['new', 'filter', 'trash', 'bad/id', 'bad%2Fsegment']) {
        expect(
          find.byKey(ValueKey('notification-action-unsafe-$id')),
          findsNothing,
        );
      }
      expect(
        tester
            .getSize(find.byKey(const ValueKey('notification-action-income')))
            .height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('notification-action-income')))
            .width,
        greaterThanOrEqualTo(48),
      );
      expect(find.text('تراکنش‌های نیازمند بازبینی'), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('notification-action-income')),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/ledger/txn-77');
    },
  );

  testWidgets('review action opens the in-scope review screen', (tester) async {
    source.add(
      _row(id: 'review', kind: 'review_needed', params: '{"count":1}'),
    );
    final router = buildAppRouter(initialLocation: '/dashboard/notifications');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationDataSourceProvider.overrideWith((ref) async => source),
        ],
        child: SmartFinanceApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('notification-action-review')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/dashboard/review');
  });
}

db.Notification _row({
  required String id,
  required String kind,
  required String params,
  int createdAt = 100,
  int? readAt,
  int? dismissedAt,
  String route = '',
}) => db.Notification(
  id: id,
  kind: kind,
  paramsJson: params,
  targetRoute: route,
  createdAt: createdAt,
  readAt: readAt,
  dismissedAt: dismissedAt,
);

class _FakeNotificationDataSource implements NotificationDataSource {
  final List<db.Notification> rows = [];
  final StreamController<List<db.Notification>> changes =
      StreamController<List<db.Notification>>.broadcast(sync: true);
  final List<String> markedIds = [];
  int dismissAllCalls = 0;

  void add(db.Notification row) {
    rows.add(row);
    changes.add(
      List.unmodifiable(rows.where((item) => item.dismissedAt == null)),
    );
  }

  @override
  Future<List<db.Notification>> getVisible() async =>
      List.unmodifiable(rows.where((row) => row.dismissedAt == null));

  @override
  Stream<List<db.Notification>> watchVisible() => changes.stream;

  @override
  Stream<int> watchUnreadCount() => Stream<int>.value(
    rows.where((row) => row.readAt == null && row.dismissedAt == null).length,
  );

  @override
  Future<int> markIdsRead(Iterable<String> ids) async {
    final captured = ids.toList();
    markedIds.addAll(captured);
    return captured.length;
  }

  @override
  Future<int> dismissAll() async {
    dismissAllCalls++;
    rows.clear();
    changes.add(const []);
    return 0;
  }
}

class _NotificationsGolden extends StatefulWidget {
  const _NotificationsGolden({required this.empty});

  final bool empty;

  @override
  State<_NotificationsGolden> createState() => _NotificationsGoldenState();
}

class _NotificationsGoldenState extends State<_NotificationsGolden> {
  late final _FakeNotificationDataSource source = _makeSource();
  late final router = buildAppRouter(
    initialLocation: '/dashboard/notifications',
  );

  _FakeNotificationDataSource _makeSource() {
    final result = _FakeNotificationDataSource();
    if (!widget.empty) {
      final now = DateTime.utc(2026, 12, 13, 12);
      result.add(
        _row(
          id: 'golden-review',
          kind: 'review_needed',
          params: '{"count":3}',
          createdAt: now
              .subtract(const Duration(minutes: 7))
              .millisecondsSinceEpoch,
        ),
      );
      result.add(
        _row(
          id: 'golden-income',
          kind: 'income_received',
          params: '{"amount_rial":2840000,"transaction_id":"txn-golden"}',
          route: '/ledger/txn-golden',
          createdAt: now
              .subtract(const Duration(hours: 1))
              .millisecondsSinceEpoch,
        ),
      );
      result.add(
        _row(
          id: 'golden-template',
          kind: 'template_updated',
          params: '{"version":"2"}',
          createdAt: now
              .subtract(const Duration(days: 1))
              .millisecondsSinceEpoch,
        ),
      );
    }
    return result;
  }

  @override
  void dispose() {
    router.dispose();
    unawaited(source.changes.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      notificationDataSourceProvider.overrideWith((ref) async => source),
      notificationsClockProvider.overrideWithValue(
        () => DateTime.utc(2026, 12, 13, 12),
      ),
    ],
    child: SmartFinanceApp(
      router: router,
      demoMode: false,
      designVersion: AppDesignVersion.calmV2,
    ),
  );
}
