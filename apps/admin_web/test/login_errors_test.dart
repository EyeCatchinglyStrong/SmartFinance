import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smartfinance_admin/main.dart';
import 'package:smartfinance_admin/session.dart';

void main() {
  for (final status in [401, 423, 429]) {
    testWidgets('c28 shows a safe error for $status', (t) async {
      final s = Session(
        MockClient((req) async => http.Response('internal detail', status)),
      );
      addTearDown(s.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [sessionProvider.overrideWithValue(s)],
          child: const Portal(),
        ),
      );
      await t.pumpAndSettle();
      for (final item in {
        'email': 'test@example.invalid',
        'password': 'test',
        'totp': '123456',
      }.entries) {
        await t.enterText(find.byKey(ValueKey(item.key)), item.value);
      }
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.text(Failure(status).message), findsOneWidget);
      expect(find.textContaining('internal detail'), findsNothing);
      expect(s.active, isFalse);
    });
  }
}
