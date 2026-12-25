import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/features/auth/presentation/login_page.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';
import 'package:smartfinance/features/spaces/space_controller.dart';
import 'package:smartfinance/features/spaces/spaces_page.dart';

import '../../helpers/golden.dart';

DeviceSession session(String user) => DeviceSession(
  deviceId: 'test',
  userId: user,
  accessToken: 'fake',
  refreshToken: 'fake',
);

void main() {
  late InMemoryTokenStore tokens;
  late Dio api;
  late int status;
  late int requests;
  late bool empty;
  late ProviderContainer container;
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.saveSession(session('one'));
    requests = 0;
    status = 200;
    empty = false;
    api = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            if (options.path != '/v1/spaces' || status != 200) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badResponse,
                  response: Response(
                    requestOptions: options,
                    statusCode: status,
                  ),
                ),
              );
              return;
            }
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'total_balance_minor': empty ? '0' : '1850000',
                  'spaces': empty
                      ? []
                      : [
                          for (final i in [1, 2])
                            {
                              'id': 'demo-$i',
                              'name': i == 1 ? 'سفر شمال' : 'خانه مشترک',
                              'member_count': i + 2,
                              'my_balance_minor': i == 1
                                  ? '2100000'
                                  : '-250000',
                              'total_spent_minor': '12400000',
                              'updated_at': '2026-12-20T12:00:00',
                            },
                        ],
                },
              ),
            );
          },
        ),
      );
    container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(tokens),
        dioProvider.overrideWithValue(api),
        spacesClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 25, 14, 30),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  testWidgets('the guest prompt opens S16 from /spaces', (tester) async {
    await tokens.clear();
    final router = buildAppRouter(initialLocation: '/spaces');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(requests, 0);
  });

  test('signing out drops cached data even for a returning user', () async {
    container.listen(spacesProvider, (_, _) {});
    await container.read(spacesProvider.future);
    await tokens.clear();
    await tokens.saveSession(session('one'));
    status = 503;
    await expectLater(
      container.refresh(spacesProvider.future),
      throwsA(isA<DioException>()),
    );
  });
  test('an authorization failure invalidates cached data', () async {
    container.listen(spacesProvider, (_, _) {});
    await container.read(spacesProvider.future);
    status = 403;
    await expectLater(
      container.refresh(spacesProvider.future),
      throwsA(isA<DioException>()),
    );
    status = 503;
    await expectLater(
      container.refresh(spacesProvider.future),
      throwsA(isA<DioException>()),
    );
  });
  test('a different account cannot read a previous offline snapshot', () async {
    container.listen(spacesProvider, (_, _) {});
    await container.read(spacesProvider.future);
    await tokens.saveSession(session('two'));
    status = 503;
    await expectLater(
      container.refresh(spacesProvider.future),
      throwsA(isA<DioException>()),
    );
  });
  for (final state in ['populated', 'guest', 'empty', 'offline']) {
    testWidgets('S11 $state', (tester) async {
      tester.view.physicalSize = const Size(420, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      if (state == 'guest') await tokens.clear();
      empty = state == 'empty';
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: receiptGoldenHome(home: const SpacesPage()),
        ),
      );
      await tester.pumpAndSettle();
      if (state == 'offline') {
        status = 503;
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pumpAndSettle();
      }
      if (state == 'guest') {
        expect(requests, 0);
        expect(find.text('ورود با شماره موبایل'), findsOneWidget);
      } else if (empty) {
        expect(find.text('هنوز عضو هیچ فضایی نیستید'), findsOneWidget);
      } else {
        expect(find.textContaining('۲۱۰,۰۰۰'), findsWidgets);
        expect(find.textContaining('۲۵,۰۰۰'), findsWidgets);
        expect(find.textContaining('بدهکار'), findsOneWidget);
        expect(find.textContaining('طلبکار'), findsOneWidget);
        expect(find.textContaining('آخرین بروزرسانی'), findsWidgets);
      }
      expect(
        find.textContaining('آفلاین'),
        state == 'offline' ? findsOneWidget : findsNothing,
      );
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/s11_$state.png'),
      );
      if (state == 'offline') {
        status = 200;
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pumpAndSettle();
        expect(find.textContaining('آفلاین'), findsNothing);
      }
    }, tags: ['golden']);
  }
}
