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
}
