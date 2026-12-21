import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smartfinance_admin/session.dart';

void main() {
  test('rotate once on 401 and retry with the new token', () async {
    final paths = <String>[];
    final session = Session(
      MockClient((r) async {
        paths.add(r.url.path);
        if (r.url.path.contains('/auth/'))
          return http.Response(
            jsonEncode({
              'access_token': paths.length.toString(),
              'must_change_password': false,
            }),
            200,
          );
        return http.Response(
          '{}',
          r.headers['Authorization'] == 'Bearer 3' ? 200 : 401,
        );
      }),
    );
    await session.login({});
    await session.call(Operation.adminListTemplates);
    expect(paths.map((e) => e.split('/').last), [
      'login',
      'templates',
      'refresh',
      'templates',
    ]);
    session.dispose();
  });
  test('expired refresh ends session', () async {
    final s = Session(
      MockClient(
        (r) async => r.url.path.endsWith('login')
            ? http.Response(
                '{"access_token":"fake","must_change_password":false}',
                200,
              )
            : http.Response('', 401),
      ),
    );
    await s.login({});
    await expectLater(
      s.call(Operation.adminListTemplates),
      throwsA(isA<Failure>()),
    );
    expect(s.active, isFalse);
    s.dispose();
  });
}
