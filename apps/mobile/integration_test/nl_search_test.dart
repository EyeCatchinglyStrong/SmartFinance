import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/features/auth/data/guest_auth_service.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';
import 'package:smartfinance/features/ledger/data/smart_search_service.dart';

void main() {
  patrolTest('seeded live smart search against core', ($) async {
    final tokens = InMemoryTokenStore();
    final dio = buildCoreDio(
      tokenStore: tokens,
      baseUrl: 'http://127.0.0.1:18080/api',
    );
    await GuestAuthService(dio: dio, tokenStore: tokens).registerGuest();
    final requests = <Map<String, dynamic>>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == '/v1/search/interpret') {
            requests.add(Map<String, dynamic>.from(options.data as Map));
          }
          handler.next(options);
        },
      ),
    );
    final search = SmartSearchService(dio);
    const queries = <(String, String)>[
      ('کتاب هایی که خریدم', 'education.books_courses'),
      ('کرایه آپارتمان', 'housing.rent'),
      ('دیجی کالا', 'shopping.online'),
      ('لپ تاپ نو', 'shopping.electronics'),
      ('نسخه ای که پیچیدم', 'health.pharmacy'),
      ('قبض برق و گاز خونه', 'bills.utilities'),
      ('کجا قهوه خوردم', 'food.cafe'),
    ];
    var matches = 0;
    for (final (query, expected) in queries) {
      final result = await search.interpret(query, todayJalali: '1405-09-27');
      if (result?.categoryIds.contains(expected) ?? false) matches++;
      print(
        'NL_GOLDEN expected=$expected result=${jsonEncode(result?.categoryIds)}',
      );
    }
    for (final request in requests) {
      expect(request.keys.toSet(), {
        'query',
        'locale',
        'today_jalali',
        'taxonomy_version',
      });
    }
    print(
      'NL_LIVE_GOLDEN matches=$matches total=${queries.length} requests=${requests.length}',
    );
    expect(matches / queries.length, greaterThanOrEqualTo(.85));
  });
}
