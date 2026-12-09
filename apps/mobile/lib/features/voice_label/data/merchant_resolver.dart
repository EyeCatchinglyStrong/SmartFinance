import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../ledger/data/smart_search_service.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/domain/money_format.dart';

/// Where a merchant resolution came from.
enum MerchantResolutionSource {
  /// The catalog, through `POST /v1/search/interpret` (L2 dictionary + L3 kNN
  /// inside the AI service, reached by core-api over gRPC — INV-4).
  interpret,

  /// Merchants the user already has in their own ledger, matched on the device.
  localLedger,

  /// Nothing matched. The spoken token is used as the merchant text and the
  /// category is left alone.
  unresolved,
}

/// What the spoken merchant token turned out to mean.
@immutable
final class MerchantResolution {
  const MerchantResolution({
    required this.displayName,
    required this.merchantKey,
    required this.categoryId,
    required this.categoryLabelFa,
    required this.source,
    this.modelId = '',
    this.promptVersion = '',
  });

  const MerchantResolution.unresolved(String token)
      : displayName = token,
        merchantKey = '',
        categoryId = '',
        categoryLabelFa = '',
        source = MerchantResolutionSource.unresolved,
        modelId = '',
        promptVersion = '';

  final String displayName;
  final String merchantKey;

  /// Empty when no category could be resolved; the caller then leaves the
  /// transaction's category untouched.
  final String categoryId;
  final String categoryLabelFa;
  final MerchantResolutionSource source;

  /// Provenance of a catalog resolution (INV-6). Empty for the local paths.
  final String modelId;
  final String promptVersion;

  bool get hasCategory => categoryId.isNotEmpty;
}

final merchantResolverProvider = Provider<MerchantResolver>((ref) {
  return MerchantResolver(ref.watch(dioProvider));
});

/// Resolves a spoken merchant token to a merchant and a category.
///
/// The token — scrubbed, and nothing else — is all that leaves the device. The
/// amount, the matched row, the account, and the date never go near the wire
/// (INV-1, INV-2).
class MerchantResolver {
  MerchantResolver(
    this._dio, {
    this.timeout = const Duration(milliseconds: 2500),
  });

  final Dio _dio;

  /// Merchant resolution is an accelerator, not a blocker: past this, fall back
  /// to what the device knows.
  final Duration timeout;

  /// The interpret contract requires at least two characters.
  static const int _minQueryLength = 2;

  Future<MerchantResolution> resolve(
    String token, {
    required List<LedgerTransaction> localTransactions,
    String todayJalali = '1405-09-17',
    int taxonomyVersion = 1,
  }) async {
    final scrubbed = SmartSearchService.scrubQuery(token);
    if (scrubbed.length < _minQueryLength) {
      return _local(scrubbed.isEmpty ? token : scrubbed, localTransactions);
    }

    try {
      final response = await _dio
          .post<Map<String, dynamic>>(
            '/v1/search/interpret',
            data: <String, dynamic>{
              'query': scrubbed,
              'locale': 'fa',
              'today_jalali': todayJalali,
              'taxonomy_version': taxonomyVersion,
            },
          )
          .timeout(timeout);

      final resolved = _fromInterpret(response.data);
      if (resolved != null) return resolved;
    } on Object {
      // Offline, timed out, 4xx, 5xx, or malformed: the device decides instead.
    }

    return _local(scrubbed, localTransactions);
  }

  static MerchantResolution? _fromInterpret(Map<String, dynamic>? data) {
    if (data == null) return null;
    final filter = data['filter'];
    if (filter is! Map<String, dynamic>) return null;
    final merchants = filter['merchants'];
    if (merchants is! List || merchants.isEmpty) return null;
    final top = merchants.first;
    if (top is! Map) return null;

    final displayName = top['display_name_fa']?.toString() ?? '';
    if (displayName.trim().isEmpty) return null;

    return MerchantResolution(
      displayName: displayName,
      merchantKey: top['merchant_key']?.toString() ?? '',
      categoryId: top['category_id']?.toString() ?? '',
      categoryLabelFa: '',
      source: MerchantResolutionSource.interpret,
      modelId: data['model_id']?.toString() ?? '',
      promptVersion: data['prompt_version']?.toString() ?? '',
    );
  }

  /// Matches [token] against merchants the user already has. Exact first, then
  /// prefix, then substring either way round — all on normalized text, so ی/ك
  /// variants and ZWNJ do not decide the outcome.
  static MerchantResolution _local(
    String token,
    List<LedgerTransaction> transactions,
  ) {
    final needle = MoneyFormat.normalizeSearchText(token);
    // One letter is not a merchant name; fuzzy-matching it would hit anything.
    if (needle.length < _minQueryLength) {
      return MerchantResolution.unresolved(token);
    }

    LedgerTransaction? exact;
    LedgerTransaction? prefix;
    LedgerTransaction? contains;

    for (final tx in transactions) {
      final merchant = tx.merchant.trim();
      if (merchant.isEmpty) continue;
      final hay = MoneyFormat.normalizeSearchText(merchant);
      if (hay == needle) {
        exact ??= tx;
      } else if (hay.startsWith(needle) || needle.startsWith(hay)) {
        prefix ??= tx;
      } else if (hay.contains(needle) || needle.contains(hay)) {
        contains ??= tx;
      }
    }

    final hit = exact ?? prefix ?? contains;
    if (hit == null) return MerchantResolution.unresolved(token);

    return MerchantResolution(
      displayName: hit.merchant.trim(),
      merchantKey: '',
      categoryId: hit.categoryId,
      categoryLabelFa: hit.categoryLabelFa,
      source: MerchantResolutionSource.localLedger,
    );
  }
}
