import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smartfinance_admin/main.dart';
import 'package:smartfinance_admin/session.dart';

Future<void> setup(WidgetTester t, Session session) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  addTearDown(session.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWithValue(session)],
      child: const Portal(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> snapshot(WidgetTester t, String id) async {
  await t.pumpAndSettle();
  await expectLater(find.byType(Portal), matchesGoldenFile('goldens/$id.png'));
}

void main() {
  setUpAll(() async {
    await (FontLoader('Receipt')
          ..addFont(rootBundle.load('fonts/ibm-plex-sans-arabic-400.ttf'))
          ..addFont(rootBundle.load('fonts/ibm-plex-sans-arabic-700.ttf')))
        .load();
    await (FontLoader(
      'Mono',
    )..addFont(rootBundle.load('fonts/ibm-plex-mono-400.ttf'))).load();
  });
  testWidgets('A01 and forced password change', (t) async {
    final s = Session(
      MockClient(
        (r) async => http.Response(
          jsonEncode({'access_token': 'test', 'must_change_password': true}),
          200,
        ),
      ),
    );
    await setup(t, s);
    await snapshot(t, 'a01_admin_login');
    await s.login({});
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('new_password')), findsOneWidget);
  });
}
