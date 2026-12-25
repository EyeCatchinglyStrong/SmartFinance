import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/jalali.dart';
import '../../../core/network/api_client.dart';
import '../../../data/local/balances.dart';
import '../../../ingestion/parse/normalizers.dart';
import '../../../ingestion/privacy/scrubber.dart';
import '../domain/ledger_models.dart';
import '../domain/money_format.dart';

final smartSearchServiceProvider = Provider<SmartSearchService>((ref) {
  return SmartSearchService(
    ref.watch(dioProvider),
    resolveTaxonomyVersion: () async {
      final db = await ref.read(localDatabaseProvider.future);
      final row = await db
          .customSelect('SELECT MAX(version) AS version FROM taxonomy_versions')
          .getSingle();
      return row.read<int>('version');
    },
  );
});

/// Client for `POST /v1/search/interpret` with INV-2 PII scrubbing and offline fallback.
class SmartSearchService {
  SmartSearchService(
    this._dio, {
    this.taxonomyVersion = 1,
    this.resolveTaxonomyVersion,
  });

  final Dio _dio;
  final int taxonomyVersion;
  final Future<int> Function()? resolveTaxonomyVersion;

  static final _potentialPan = RegExp(
    r'(?<![0-9])(?:[0-9][ \t-]?){15}[0-9](?![0-9])',
  );
  static final _scrubber = SmsScrubber(
    nameMarkers: ['به نام', 'صاحب حساب', 'نام گیرنده', 'نام فرستنده'],
  );

  static const Set<String> _lexiconTokens = {
    'ماه',
    'هفته',
    'امروز',
    'دیروز',
    'امسال',
    'هزار',
    'میلیون',
    'ملیون',
    'تومان',
    'تومن',
    'ریال',
    'بالای',
    'زیر',
    'بیشتر',
    'کمتر',
    'هزینه',
    'هزینه‌ها',
    'هزینههای',
    'خرج',
    'خرید',
    'پرداخت',
    'واریز',
    'درآمد',
    'انتقال',
    'تراکنش',
    'تراکنش‌ها',
    'کارت',
    'حساب',
    'دسته',
    'بندی',
    'خوراک',
    'غذا',
    'رستوران',
    'کافه',
    'قهوه',
    'سوپرمارکت',
    'قبض',
    'حمل',
    'ونقل',
    'سلامت',
    'پزشکی',
    'مهر',
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
    'از',
    'برای',
    'در',
    'این',
    'گذشته',
    'ماهانه',
    'پیش',
    'روز',
    'روزهای',
    'کدام',
    'همه',
    'فقط',
    'من',
    'را',
    'های',
    'و',
    'یا',
    'به',
    'با',
    'میان',
    'ها',
    'تلفن',
    'شبا',
    'نام',
  };
  static const _shortQueryCues = {
    'ماه',
    'هفته',
    'امروز',
    'دیروز',
    'امسال',
    'هزار',
    'میلیون',
    'ملیون',
    'تومان',
    'تومن',
    'ریال',
    'بالای',
    'زیر',
    'بیشتر',
    'کمتر',
  };
  static final _amountWithUnit = RegExp(
    r'(?<![0-9])(?:[0-9]{1,6}|[0-9]{1,3}(?:[,٬][0-9]{3}){1,2})\s*(?:هزار|میلیون|ملیون|میلیارد|تومان|تومن|ریال)(?=\s|$|[،؟.!])',
  );

  static final _gluedLexiconPattern = RegExp(
    r'(?:^|\d|\s)(هزار|میلیون|ملیون|تومان|تومن|ریال)(?:\s|$)',
  );
  static final _wordTokens = RegExp(r'[\p{L}\p{M}]+', unicode: true);
  static final _possibleRecipient = RegExp(
    r'(?:^|\s)(?:واریز|انتقال|پرداخت)\s+به\s+(?!\[redacted\])',
  );
  static final _unexpectedCharacters = RegExp(
    r'[^\p{L}\p{M}\s,٬،.؟?!:؛]',
    unicode: true,
  );

  /// Heuristic for showing «جستجوی هوشمند» prominently: returns `true` if the
  /// normalized query has at least 3 word tokens or contains a time/amount word.
  static bool isSentenceLikeQuery(String query) {
    final normalized = MoneyFormat.normalizeSearchText(query);
    if (normalized.isEmpty) return false;
    final tokens = normalized
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.length >= 3) return true;
    if (tokens.any(_shortQueryCues.contains)) return true;
    return _gluedLexiconPattern.hasMatch(normalized);
  }

  /// Only send queries composed of known search syntax. Unknown words can be
  /// names or other user data, so keep those queries on-device.
  static bool isSafeInterpretationQuery(String query) {
    final normalized = MoneyFormat.normalizeSearchText(query);
    if (_possibleRecipient.hasMatch(normalized)) return false;
    final words = normalized
        .replaceAll('[redacted]', ' ')
        .replaceAll(_amountWithUnit, ' ');
    if (_unexpectedCharacters.hasMatch(words)) return false;
    final tokens = _wordTokens.allMatches(words);
    return tokens.isNotEmpty &&
        tokens.every((token) => _lexiconTokens.contains(token[0]));
  }

  /// Strips card PANs, IBANs, and Iranian mobile numbers before network egress (INV-2).
  static String scrubQuery(String raw) {
    final withoutPans = normalizeDigits(raw)
        .replaceAll(_potentialPan, '[redacted]');
    return _scrubber.scrub(withoutPans).trim();
  }

  /// Sends a scrubbed natural-language query to `/v1/search/interpret`.
  /// Returns `null` on offline/timeout/error so the caller falls back to local search.
  Future<SmartSearchFilter?> interpret(
    String rawQuery, {
    String? todayJalali,
  }) async {
    final scrubbed = scrubQuery(rawQuery);
    // Keep ambiguous personal names and short numeric identifiers on-device.
    // This guard is deliberately at the egress boundary, after scrubbing.
    if (scrubbed.isEmpty || !isSafeInterpretationQuery(scrubbed)) {
      return null;
    }
    final today = toJalali(DateTime.now().toUtc());
    final month = today.month.toString().padLeft(2, '0');
    final day = today.day.toString().padLeft(2, '0');

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/v1/search/interpret',
        data: <String, dynamic>{
          'query': scrubbed,
          'locale': 'fa',
          'today_jalali': todayJalali ?? '${today.year}-$month-$day',
          'taxonomy_version':
              await resolveTaxonomyVersion?.call() ?? taxonomyVersion,
        },
      );
      final status = response.statusCode ?? 200;
      if (status < 200 || status >= 300) {
        return null;
      }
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
    final merchants = _merchantFilters(filterJson['merchants']);
    final textTerms = _stringList(filterJson['text_terms']);
    final directionStr = filterJson['direction']?.toString();
    final direction = switch (directionStr) {
      'debit' => TransactionDirection.debit,
      'credit' => TransactionDirection.credit,
      'transfer' => TransactionDirection.transfer,
      _ => null,
    };

    final jalaliFrom = _nonEmptyString(
      filterJson['jalali_from'] ?? filterJson['date_from'],
    );
    final jalaliTo = _nonEmptyString(
      filterJson['jalali_to'] ?? filterJson['date_to'],
    );
    final minMinor = _parseIntMinor(filterJson['amount_min_minor']);
    final maxMinor = _parseIntMinor(filterJson['amount_max_minor']);
    final explanation = data['explanation_fa']?.toString() ?? '';

    return SmartSearchFilter(
      categoryIds: categoryIds,
      merchants: merchants.keys.toList(),
      merchantKeysByLabel: merchants,
      direction: direction,
      jalaliFrom: jalaliFrom,
      jalaliTo: jalaliTo,
      amountMinMinor: minMinor,
      amountMaxMinor: maxMinor,
      textTerms: textTerms,
      explanationFa: explanation,
    );
  }

  static Map<String, String> _merchantFilters(Object? raw) {
    if (raw is! List) return const {};
    final out = <String, String>{};
    for (final entry in raw) {
      if (entry is String) {
        if (entry.trim().isNotEmpty) out[entry.trim()] = '';
      } else if (entry is Map) {
        final display = entry['display_name_fa']?.toString().trim() ?? '';
        final key = entry['merchant_key']?.toString().trim() ?? '';
        final value = display.isNotEmpty ? display : key;
        if (value.isNotEmpty) out[value] = key;
      }
    }
    return out;
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }

  static String? _nonEmptyString(Object? raw) {
    final value = raw?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  static int _parseIntMinor(Object? raw) {
    final parsed = switch (raw) {
      int value => value,
      String value => int.tryParse(value) ?? 0,
      _ => 0,
    };
    return parsed < 0 ? 0 : parsed;
  }
}
