import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/ledger_models.dart';

final smartSearchServiceProvider = Provider<SmartSearchService>((ref) {
  return SmartSearchService(ref.watch(dioProvider));
});

/// Client for `POST /v1/search/interpret` with INV-2 PII scrubbing and offline fallback.
class SmartSearchService {
  SmartSearchService(this._dio);

  final Dio _dio;

  static final _panRegex = RegExp(r'(?:\d[ -]?){16}');
  static final _ibanRegex = RegExp(r'IR\d{24}', caseSensitive: false);
  static final _phoneRegex = RegExp(r'(?:\+98|0)9\d{9}');

  /// Strips card PANs, IBANs, and Iranian mobile numbers before network egress (INV-2).
  static String scrubQuery(String raw) {
    return raw
        .replaceAll(_ibanRegex, '[IBAN]')
        .replaceAll(_panRegex, '[CARD]')
        .replaceAll(_phoneRegex, '[PHONE]')
        .trim();
  }

  /// Sends a scrubbed natural-language query to `/v1/search/interpret`.
  /// Returns `null` on offline/timeout/error so the caller falls back to local search.
  Future<SmartSearchFilter?> interpret(
    String rawQuery, {
    String todayJalali = '1405-09-12',
  }) async {
    final scrubbed = scrubQuery(rawQuery);
    if (scrubbed.isEmpty) {
      return null;
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/v1/search/interpret',
        data: <String, dynamic>{
          'query': scrubbed,
          'locale': 'fa',
          'today_jalali': todayJalali,
          'taxonomy_version': 1,
        },
      );
      final data = response.data;
      if (data == null) {
        return null;
      }
      return parseResponse(data);
    } on DioException {
      return null;
    } on Object {
      return null;
    }
  }

  /// Parses `InterpretResponse` JSON into [SmartSearchFilter] using integer math only.
  static SmartSearchFilter? parseResponse(Map<String, dynamic> data) {
    final filterJson = data['filter'];
    if (filterJson is! Map<String, dynamic>) {
      return null;
    }

    final categoryIds = _stringList(filterJson['category_ids']);
    final merchants = _stringList(filterJson['merchants']);
    final textTerms = _stringList(filterJson['text_terms']);
    final directionStr = filterJson['direction']?.toString();
    final direction = switch (directionStr) {
      'debit' => TransactionDirection.debit,
      'credit' => TransactionDirection.credit,
      'transfer' => TransactionDirection.transfer,
      _ => null,
    };

    final minMinor = _parseIntMinor(filterJson['amount_min_minor']);
    final maxMinor = _parseIntMinor(filterJson['amount_max_minor']);
    final explanation = data['explanation_fa']?.toString() ?? '';

    return SmartSearchFilter(
      categoryIds: categoryIds,
      merchants: merchants,
      direction: direction,
      amountMinMinor: minMinor,
      amountMaxMinor: maxMinor,
      textTerms: textTerms,
      explanationFa: explanation,
    );
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }

  static int _parseIntMinor(Object? raw) {
    if (raw is int) return raw;
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }
}
