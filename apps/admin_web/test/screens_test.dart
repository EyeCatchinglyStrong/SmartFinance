import 'package:smartfinance_admin/publish.dart';
import 'package:smartfinance_admin/editor.dart';
import 'package:smartfinance_admin/style.dart';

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
  testWidgets('A02 proposal and placeholder samples', (t) async {
    final s = Session(
      MockClient((r) async {
        final data = switch (r.url.path.split('/').last) {
          'login' => {'access_token': 'test', 'must_change_password': false},
          'templates' => {
            'bundle_version': 42,
            'key_id': 'demo-key',
            'bundle_sha256': 'abcdef123456',
            'templates': [
              {
                'template_id': 'demo_pos',
                'bank_id': 'demo',
                'match_rate_bp': 9850,
                'version': '2',
                'fixtures_passing': 12,
                'open_proposals': 1,
                'needs_review': true,
              },
            ],
          },
          'proposals' => {
            'proposals': [
              {
                'id': 'p',
                'bank_id': 'demo',
                'base_template_id': 'demo_pos',
                'status': 'open',
                'current_pattern': 'old',
                'proposed_pattern': 'new',
                'cluster_devices': 4,
              },
            ],
          },
          'samples' => {
            'samples': [
              {'skeleton_text': '[مبلغ]', 'device_count': 4},
            ],
          },
          'template-drafts' => {'drafts': []},
          _ => throw StateError('unexpected request'),
        };
        return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
      }),
    );
    await s.login({});
    await setup(t, s);
    expect(find.text('demo_pos'), findsOneWidget);
    expect(find.text('new'), findsOneWidget);
    expect(find.text('[مبلغ]'), findsOneWidget);
    await snapshot(t, 'a02_parser_studio');
  });
  testWidgets('draft autosaves, reloads on 409 and runs fixtures', (t) async {
    int saves = 0;
    final draft = {
      'id': 'd',
      'bank_id': 'demo',
      'version': 1,
      'yaml': 'id: demo',
    };
    final s = Session(
      MockClient((r) async {
        if (r.url.path.endsWith('login'))
          return http.Response(
            '{"access_token":"test","must_change_password":false}',
            200,
          );
        if (r.method == 'PUT') {
          saves++;
          return http.Response('', 409);
        }
        if (r.url.path.endsWith(':test'))
          return http.Response(
            '{"passed":true,"re2_safe":true,"fixtures":[{"fixture_id":"demo","passed":true}],"samples_matched":2,"samples_total":3}',
            200,
          );
        return http.Response(
          jsonEncode({...draft, 'yaml': 'id: latest', 'version': 2}),
          200,
        );
      }),
    );
    await s.login({});
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: receipt(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Editor(api: s, draft: draft, activeVersion: 42),
          ),
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'id: edit');
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    expect(saves, 1);
    await t.tap(find.text('بارگیری نسخه سرور'));
    await t.pumpAndSettle();
    expect(find.text('id: latest'), findsOneWidget);
    await t.tap(find.text('اجرای تست و ذخیره'));
    await t.pumpAndSettle();
    expect(find.text('PASS'), findsOneWidget);
    await expectLater(
      find.byType(Editor),
      matchesGoldenFile('goldens/c25_editor.png'),
    );
    await t.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('publish requires a fresh six digit code and version', (t) async {
    final s = Session(
      MockClient((r) async {
        if (r.url.path.endsWith('login'))
          return http.Response(
            '{"access_token":"test","must_change_password":false}',
            200,
          );
        expect(jsonDecode(r.body), {
          'draft_ids': ['demo'],
          'expected_active_version': 42,
          'totp': '123456',
        });
        return http.Response(
          '{"version":43,"key_id":"demo","sha256":"testhash"}',
          201,
        );
      }),
    );
    await s.login({});
    await t.pumpWidget(
      MaterialApp(
        theme: receipt(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Publish(api: s, id: 'demo', version: 42, count: 2),
          ),
        ),
      ),
    );
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.enterText(find.byType(TextField), '123456');
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Publish),
      matchesGoldenFile('goldens/c26_publish.png'),
    );
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.textContaining('testhash'), findsOneWidget);
    s.dispose();
  });
}
