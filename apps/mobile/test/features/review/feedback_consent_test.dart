import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/review_repository.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    '007/T040 feedback is opt-in and revocation suppresses subsequent votes',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dio = Dio(BaseOptions(baseUrl: 'https://core.invalid'));
      addTearDown(dio.close);
      final sent = <RequestOptions>[];
      final vote = Completer<void>();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            sent.add(request);
            handler.resolve(Response(requestOptions: request, statusCode: 204));
            if (!vote.isCompleted) vote.complete();
          },
        ),
      );
      final reviews = ReviewRepository(db, api: CoreApiClient(dio));
      Future<void> correct(String id) async {
        await db.customStatement(
          """
 INSERT INTO transactions(id,occurred_at,captured_at,amount_minor,direction,type,status,source,fingerprint,created_at,updated_at,merchant_key,merchant_text,counterparty_name)
 VALUES (?,1,1,7654321,'debit','purchase','needs_review','sms',?,1,1,?,?,'Synthetic Person')
 """,
          [id, id, id, 'Shop $id Synthetic Person'],
        );
        await reviews.changeCategory(
          id,
          'transport.ride_hailing',
          ruleId: 'rule-$id',
        );
      }

      expect(await reviews.feedbackConsent(), false);
      await correct('off');
      expect(sent, isEmpty);
      await reviews.setFeedbackConsent(true);
      await correct('approved');
      await vote.future.timeout(const Duration(seconds: 3));
      await reviews.setFeedbackConsent(false);
      await correct('revoked');
      expect(
        (await db.select(db.transactions).get()).map((t) => t.status),
        everyElement('confirmed'),
      );
      final request = sent.single;
      expect(request.path, '/v1/feedback');
      expect(request.method, 'POST');
      expect(request.headers['Idempotency-Key'], isNotEmpty);
      final payload = jsonEncode(request.data);
      expect(payload, contains('approved'));
      for (final forbidden in [
        'Synthetic Person',
        '7654321',
        'amount_minor',
        'occurred_at',
        'captured_at',
      ]) {
        expect(payload, isNot(contains(forbidden)));
      }
    },
  );
}
