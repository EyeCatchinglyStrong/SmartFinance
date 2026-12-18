import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/features/ledger/data/ledger_repository.dart';
import 'package:smartfinance/features/ledger/data/smart_search_service.dart';
import 'package:smartfinance/features/ledger/domain/ledger_models.dart';
import 'package:smartfinance/features/ledger/presentation/ledger_screen.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _handler(options);
  }
}

ResponseBody _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('008/T016 SmartSearchService heuristic & API contract', () {
    test(
      'keeps unrecognized names and short account numbers on-device',
      () async {
        final adapter = _RecordingAdapter(
          (_) => _jsonResponse(200, {'filter': <String, dynamic>{}}),
        );
        final service = SmartSearchService(Dio()..httpClientAdapter = adapter);

        expect(await service.interpret('پرداخت به علی رضایی'), isNull);
        expect(await service.interpret('واریز به بهمن'), isNull);
        expect(await service.interpret('حساب ۱۲۳۴۵۶'), isNull);
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'allows approved search vocabulary and sends active taxonomy version',
      () async {
        final adapter = _RecordingAdapter(
          (_) => _jsonResponse(200, {'filter': <String, dynamic>{}}),
        );
        final service = SmartSearchService(
          Dio()..httpClientAdapter = adapter,
          taxonomyVersion: 7,
        );

        await service.interpret('قهوه‌های مهر کارت ۲۰۰ هزار تومان');
        expect(adapter.requests, hasLength(1));
        expect(
          (adapter.requests.single.data
              as Map<String, dynamic>)['taxonomy_version'],
          7,
        );
      },
    );

    test('isSentenceLikeQuery detects >=3 tokens or time/amount lexicon', () {
      expect(SmartSearchService.isSentenceLikeQuery(''), isFalse);
      expect(SmartSearchService.isSentenceLikeQuery('اسنپ'), isFalse);
      expect(SmartSearchService.isSentenceLikeQuery('کافه لمیز'), isFalse);

      // >= 3 tokens
      expect(
        SmartSearchService.isSentenceLikeQuery('خرید از سوپرمارکت'),
        isTrue,
      );

      // < 3 tokens with lexicon words
      for (final query in const [
        'ماه پیش',
        'هفته پیش',
        'امروز',
        'دیروز',
        'امسال',
        '۲۰۰ هزار',
        '۲ میلیون',
        '۵۰۰ تومان',
        '۵۰۰۰ ریال',
        'بالای ۱۰۰',
        'زیر ۵۰',
        'بیشتر از',
        'کمتر از',
      ]) {
        expect(
          SmartSearchService.isSentenceLikeQuery(query),
          isTrue,
          reason: 'Expected "$query" to be detected as sentence-like',
        );
      }
    });

    test('200 success parses full OpenAPI InterpretResponse including jalali_from/jalali_to and merchant objects', () async {
      final adapter = _RecordingAdapter(
        (_) => _jsonResponse(200, {
          'filter': {
            'category_ids': ['food.cafe'],
            'merchants': [
              {
                'merchant_key': 'lamiz',
                'display_name_fa': 'کافه لمیز',
                'score': 0.94,
              },
            ],
            'direction': 'debit',
            'jalali_from': '1405-07-01',
            'jalali_to': '1405-07-30',
            'amount_min_minor': '2000000',
            'amount_max_minor': '5000000',
            'text_terms': ['قهوه'],
          },
          'explanation_fa': 'کافه، مهر ۱۴۰۵، ۲۰۰ تا ۵۰۰ هزار تومان',
          'confidence': 0.89,
          'model_id': 'gpt-4o-mini-2024-07-18',
          'prompt_version': 'search.v1',
        }),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final service = SmartSearchService(dio);

      final result = await service.interpret(
        'قهوه‌های مهر کارت 6037-9918-1234-5678 تلفن 09123456789 به نام علی رضایی شبا IR120540102000000012345678',
        todayJalali: '1405-08-15',
      );

      expect(adapter.requests, hasLength(1));
      final body = adapter.requests.single.data as Map<String, dynamic>;
      expect(body.keys.toSet(), {
        'query',
        'locale',
        'today_jalali',
        'taxonomy_version',
      });
      expect(body['locale'], 'fa');
      expect(body['today_jalali'], '1405-08-15');
      expect(body['taxonomy_version'], 1);

      final sentQuery = body['query'] as String;
      expect(sentQuery, isNot(contains('6037')));
      expect(sentQuery, isNot(contains('09123456789')));
      expect(sentQuery, isNot(contains('IR120540102000000012345678')));
      expect(sentQuery, isNot(contains('علی رضایی')));
      expect(sentQuery, contains('[redacted]'));

      expect(result, isNotNull);
      expect(result!.categoryIds, ['food.cafe']);
      expect(result.merchants, ['کافه لمیز']);
      expect(result.merchantKeysByLabel, {'کافه لمیز': 'lamiz'});
      expect(result.direction, TransactionDirection.debit);
      expect(result.jalaliFrom, '1405-07-01');
      expect(result.jalaliTo, '1405-07-30');
      expect(result.amountMinMinor, 2000000);
      expect(result.amountMaxMinor, 5000000);
      expect(result.textTerms, ['قهوه']);
      expect(result.explanationFa, 'کافه، مهر ۱۴۰۵، ۲۰۰ تا ۵۰۰ هزار تومان');

      expect(result.startOccurredAtUtc, jalaliToUtc(1405, 7, 1));
      expect(
        result.endOccurredAtUtc,
        jalaliToUtc(
          1405,
          7,
          30,
          hour: 23,
          minute: 59,
        ).add(const Duration(seconds: 59, milliseconds: 999)),
      );

      final chips = result.removableFilters.toList();
      expect(chips.any((c) => c.label.contains('۱۴۰۵-۰۷-۰۱')), isTrue);

      final withoutDate = chips
          .firstWhere((c) => c.label.contains('۱۴۰۵-۰۷-۰۱'))
          .remaining;
      expect(withoutDate.jalaliFrom, isNull);
      expect(withoutDate.jalaliTo, isNull);
      expect(withoutDate.categoryIds, ['food.cafe']);
      expect(withoutDate.merchants, ['کافه لمیز']);
    });

    test(
      'returns null cleanly on 429, 503, 422, and offline DioException',
      () async {
        for (final status in [429, 503, 422]) {
          final dio = Dio()
            ..httpClientAdapter = _RecordingAdapter(
              (_) => _jsonResponse(status, {'title': 'error'}),
            );
          final service = SmartSearchService(dio);
          final result = await service.interpret('قهوه‌های ماه پیش');
          expect(result, isNull, reason: 'HTTP $status should return null');
        }

        final offlineDio = Dio()
          ..httpClientAdapter = _RecordingAdapter((options) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'offline',
            );
          });
        final offlineService = SmartSearchService(offlineDio);
        expect(await offlineService.interpret('قهوه‌های ماه پیش'), isNull);
      },
    );
  });

  group('008/T016/T017 LedgerScreen NL search & offline fallback', () {
    testWidgets(
      'applies interpreted filter including Jalali date range and supports chip removal & fallback',
      (tester) async {
        tester.view.physicalSize = const Size(420, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final mehr15 = jalaliToUtc(1405, 7, 15, hour: 10, minute: 0);
        final aban2 = jalaliToUtc(1405, 8, 2, hour: 10, minute: 0);

        var returnError = false;
        final dio = Dio()
          ..httpClientAdapter = _RecordingAdapter((_) {
            if (returnError) {
              return _jsonResponse(503, {'title': 'unavailable'});
            }
            return _jsonResponse(200, {
              'filter': {
                'category_ids': ['food.cafe'],
                'merchants': ['کافه لمیز'],
                'direction': 'debit',
                'jalali_from': '1405-07-01',
                'jalali_to': '1405-07-30',
                'amount_min_minor': 2000000,
                'amount_max_minor': 0,
                'text_terms': [],
              },
              'explanation_fa': 'کافه، مهر ۱۴۰۵، بالای ۲۰۰ هزار تومان',
              'confidence': 0.91,
            });
          });

        final container = ProviderContainer(
          overrides: [
            smartSearchServiceProvider.overrideWithValue(
              SmartSearchService(dio),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(ledgerProvider.notifier)
            .addTransaction(
              LedgerTransaction(
                id: 'nl-mehr-cafe',
                accountId: container.read(ledgerProvider).accounts.first.id,
                accountTitle: container
                    .read(ledgerProvider)
                    .accounts
                    .first
                    .title,
                merchant: 'کافه لمیز مهر',
                categoryId: 'food.cafe',
                categoryLabelFa: 'کافه',
                direction: TransactionDirection.debit,
                amountMinor: 3500000,
                occurredAt: mehr15,
                jalaliDayLabel: '۱۵ مهر',
                jalaliDateText: '۱۵ مهر',
                timeText: '۱۰:۰۰',
                source: TransactionSource.manual,
                level: ClassificationLevel.manual,
                modelId: 'local-manual',
                promptVersion: 'v1',
                confidencePercent: 100,
              ),
            );
        await container
            .read(ledgerProvider.notifier)
            .addTransaction(
              LedgerTransaction(
                id: 'nl-aban-cafe',
                accountId: container.read(ledgerProvider).accounts.first.id,
                accountTitle: container
                    .read(ledgerProvider)
                    .accounts
                    .first
                    .title,
                merchant: 'کافه لمیز آبان',
                categoryId: 'food.cafe',
                categoryLabelFa: 'کافه',
                direction: TransactionDirection.debit,
                amountMinor: 3500000,
                occurredAt: aban2,
                jalaliDayLabel: '۲ آبان',
                jalaliDateText: '۲ آبان',
                timeText: '۱۰:۰۰',
                source: TransactionSource.manual,
                level: ClassificationLevel.manual,
                modelId: 'local-manual',
                promptVersion: 'v1',
                confidencePercent: 100,
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: CalmTheme.light(),
              home: const LedgerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'کافه مهر بالای ۲۰۰ هزار تومان',
        );
        await tester.pumpAndSettle();

        expect(find.text('جستجوی هوشمند'), findsOneWidget);
        await tester.tap(find.text('جستجوی هوشمند'));
        await tester.pumpAndSettle();

        // Only the Mehr cafe tx matches jalali_from/jalali_to
        expect(find.text('کافه لمیز مهر'), findsOneWidget);
        expect(find.text('کافه لمیز آبان'), findsNothing);
        expect(
          find.text(
            'تفسیر کوئری بدون ارسال شماره کارت، مانده یا اسامی اشخاص انجام شد',
          ),
          findsOneWidget,
        );

        // Remove date chip -> Aban cafe tx also appears!
        final dateChip = find.widgetWithText(
          InputChip,
          'تاریخ: ۱۴۰۵-۰۷-۰۱ تا ۱۴۰۵-۰۷-۳۰',
        );
        expect(dateChip, findsOneWidget);
        await tester.tap(
          find.descendant(of: dateChip, matching: find.byIcon(Icons.close)),
        );
        await tester.pumpAndSettle();

        expect(find.text('کافه لمیز مهر'), findsOneWidget);
        expect(find.text('کافه لمیز آبان'), findsOneWidget);

        // Trigger fallback notice when offline/503
        returnError = true;
        await tester.enterText(find.byType(TextField), 'کافه');
        await tester.pumpAndSettle();
        await tester.tap(find.text('جستجوی هوشمند'));
        await tester.pumpAndSettle();

        expect(
          find.text('جستجوی ابری در دسترس نبود؛ جستجوی محلی اعمال شد.'),
          findsOneWidget,
        );
        expect(find.text('کافه لمیز مهر'), findsOneWidget);
      },
    );
  });
}
