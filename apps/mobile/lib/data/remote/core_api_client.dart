import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

int _parseMinorUnits(Object? value) {
  if (value is int) return value;
  if (value is String) return int.parse(value);
  throw FormatException('Invalid int64 minor units value: $value');
}

int? _parseNullableMinorUnits(Object? value) {
  if (value == null) return null;
  if (value is String && value.isEmpty) return null;
  return _parseMinorUnits(value);
}

// ---------------------------------------------------------------------------
// Auth & Device DTOs (005)
// ---------------------------------------------------------------------------

class DeviceChallengeResponse {
  const DeviceChallengeResponse({
    required this.nonce,
    required this.expiresAt,
  });

  factory DeviceChallengeResponse.fromJson(Map<String, dynamic> json) {
    return DeviceChallengeResponse(
      nonce: json['nonce'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  final String nonce;
  final DateTime expiresAt;
}

class TokenPairDto {
  const TokenPairDto({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    required this.refreshToken,
  });

  factory TokenPairDto.fromJson(Map<String, dynamic> json) {
    return TokenPairDto(
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String,
      expiresIn: (json['expires_in'] as num).toInt(),
      refreshToken: json['refresh_token'] as String,
    );
  }

  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final String refreshToken;
}

class RegisterDeviceRequest {
  const RegisterDeviceRequest({
    required this.publicKey,
    required this.nonce,
    required this.signature,
    required this.platform,
    required this.appVersion,
  });

  final String publicKey;
  final String nonce;
  final String signature;
  final String platform;
  final String appVersion;

  Map<String, Object> toJson() => <String, Object>{
        'public_key': publicKey,
        'nonce': nonce,
        'signature': signature,
        'platform': platform,
        'app_version': appVersion,
      };
}

class RegisterDeviceResponse {
  const RegisterDeviceResponse({
    required this.deviceId,
    required this.tokens,
  });

  factory RegisterDeviceResponse.fromJson(Map<String, dynamic> json) {
    return RegisterDeviceResponse(
      deviceId: json['device_id'] as String,
      tokens: TokenPairDto.fromJson(json['tokens'] as Map<String, dynamic>),
    );
  }

  final String deviceId;
  final TokenPairDto tokens;
}

class SendOtpRequest {
  const SendOtpRequest({
    required this.phone,
    this.channel = 'sms',
    required this.captcha,
  });

  final String phone;
  final String channel;
  final String captcha;

  Map<String, Object> toJson() => <String, Object>{
        'phone': phone,
        'channel': channel,
        'captcha': captcha,
      };
}

class SendOtpResponse {
  const SendOtpResponse({
    required this.expiresIn,
    required this.resendAfter,
    required this.channel,
  });

  factory SendOtpResponse.fromJson(Map<String, dynamic> json) {
    return SendOtpResponse(
      expiresIn: (json['expires_in'] as num).toInt(),
      resendAfter: (json['resend_after'] as num).toInt(),
      channel: json['channel'] as String,
    );
  }

  final int expiresIn;
  final int resendAfter;
  final String channel;
}

class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.maskedPhone,
    required this.role,
    required this.linkedDevices,
  });

  factory AuthUserDto.fromJson(Map<String, dynamic> json) {
    return AuthUserDto(
      id: json['id'] as String,
      maskedPhone: json['masked_phone'] as String,
      role: json['role'] as String,
      linkedDevices: (json['linked_devices'] as num).toInt(),
    );
  }

  final String id;
  final String maskedPhone;
  final String role;
  final int linkedDevices;
}

class AltchaChallengeDto {
  const AltchaChallengeDto({
    required this.algorithm,
    required this.challenge,
    required this.maxNumber,
    required this.salt,
    required this.signature,
  });

  factory AltchaChallengeDto.fromJson(Map<String, dynamic> json) {
    return AltchaChallengeDto(
      algorithm: json['algorithm'] as String,
      challenge: json['challenge'] as String,
      maxNumber: (json['maxnumber'] as num).toInt(),
      salt: json['salt'] as String,
      signature: json['signature'] as String,
    );
  }

  final String algorithm;
  final String challenge;
  final int maxNumber;
  final String salt;
  final String signature;
}

class VerifyOtpRequest {
  const VerifyOtpRequest({
    required this.phone,
    required this.code,
  });

  final String phone;
  final String code;

  Map<String, Object> toJson() => <String, Object>{
        'phone': phone,
        'code': code,
      };
}

class VerifyOtpResponse {
  const VerifyOtpResponse({
    required this.user,
    required this.tokens,
    required this.isNewUser,
  });

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResponse(
      user: AuthUserDto.fromJson(json['user'] as Map<String, dynamic>),
      tokens: TokenPairDto.fromJson(json['tokens'] as Map<String, dynamic>),
      isNewUser: json['is_new_user'] as bool,
    );
  }

  final AuthUserDto user;
  final TokenPairDto tokens;
  final bool isNewUser;
}

// ---------------------------------------------------------------------------
// Catalog DTOs (006 / 007)
// ---------------------------------------------------------------------------

class TaxonomyIdMappingDto {
  const TaxonomyIdMappingDto({
    required this.oldId,
    required this.newId,
  });

  factory TaxonomyIdMappingDto.fromJson(Map<String, dynamic> json) {
    return TaxonomyIdMappingDto(
      oldId: json['old_id'] as String,
      newId: json['new_id'] as String,
    );
  }

  final String oldId;
  final String newId;
}

class TaxonomyCategoryDto {
  const TaxonomyCategoryDto({
    required this.id,
    this.parentId,
    required this.labelFa,
    required this.labelEn,
    this.descriptionFa,
    required this.icon,
    required this.colorToken,
    required this.kind,
    required this.sortOrder,
  });

  factory TaxonomyCategoryDto.fromJson(Map<String, dynamic> json) {
    return TaxonomyCategoryDto(
      id: json['id'] as String,
      parentId: json['parent_id'] as String?,
      labelFa: json['label_fa'] as String,
      labelEn: json['label_en'] as String,
      descriptionFa: json['description_fa'] as String?,
      icon: json['icon'] as String,
      colorToken: json['color_token'] as String,
      kind: json['kind'] as String,
      sortOrder: (json['sort_order'] as num).toInt(),
    );
  }

  final String id;
  final String? parentId;
  final String labelFa;
  final String labelEn;
  final String? descriptionFa;
  final String icon;
  final String colorToken;
  final String kind;
  final int sortOrder;
}

class TaxonomyResponse {
  const TaxonomyResponse({
    required this.taxonomyVersion,
    required this.idMapping,
    required this.categories,
    this.etag,
  });

  factory TaxonomyResponse.fromJson(
    Map<String, dynamic> json, {
    String? etag,
  }) {
    final mappings = (json['id_mapping'] as List<dynamic>? ?? const [])
        .map((e) => TaxonomyIdMappingDto.fromJson(e as Map<String, dynamic>))
        .toList();
    final categories = (json['categories'] as List<dynamic>? ?? const [])
        .map((e) => TaxonomyCategoryDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return TaxonomyResponse(
      taxonomyVersion: (json['taxonomy_version'] as num).toInt(),
      idMapping: mappings,
      categories: categories,
      etag: etag,
    );
  }

  final int taxonomyVersion;
  final List<TaxonomyIdMappingDto> idMapping;
  final List<TaxonomyCategoryDto> categories;
  final String? etag;
}

class SignedTemplateBundleResponse {
  const SignedTemplateBundleResponse({
    required this.bundleVersion,
    required this.taxonomyVersion,
    required this.keyId,
    required this.signature,
    required this.publishedAt,
    required this.bundle,
    this.etag,
  });

  factory SignedTemplateBundleResponse.fromJson(
    Map<String, dynamic> json, {
    String? etag,
  }) {
    return SignedTemplateBundleResponse(
      bundleVersion: (json['bundle_version'] as num).toInt(),
      taxonomyVersion: (json['taxonomy_version'] as num).toInt(),
      keyId: json['key_id'] as String,
      signature: json['signature'] as String,
      publishedAt: DateTime.parse(json['published_at'] as String),
      bundle: json['bundle'] as String,
      etag: etag,
    );
  }

  final int bundleVersion;
  final int taxonomyVersion;
  final String keyId;
  final String signature;
  final DateTime publishedAt;
  final String bundle;
  final String? etag;
}

class DictionaryEntryDto {
  const DictionaryEntryDto({
    required this.merchantKey,
    this.displayNameFa,
    required this.categoryId,
    this.aliases = const <String>[],
    this.removed = false,
  });

  factory DictionaryEntryDto.fromJson(Map<String, dynamic> json) {
    return DictionaryEntryDto(
      merchantKey: json['merchant_key'] as String,
      displayNameFa: json['display_name_fa'] as String?,
      categoryId: json['category_id'] as String,
      aliases: (json['aliases'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      removed: json['removed'] as bool? ?? false,
    );
  }

  final String merchantKey;
  final String? displayNameFa;
  final String categoryId;
  final List<String> aliases;
  final bool removed;
}

class DictionaryDeltaResponse {
  const DictionaryDeltaResponse({
    required this.dictionaryVersion,
    this.nextPageToken,
    required this.entries,
    this.etag,
  });

  factory DictionaryDeltaResponse.fromJson(
    Map<String, dynamic> json, {
    String? etag,
  }) {
    final entries = (json['entries'] as List<dynamic>? ?? const [])
        .map((e) => DictionaryEntryDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return DictionaryDeltaResponse(
      dictionaryVersion: (json['dictionary_version'] as num).toInt(),
      nextPageToken: json['next_page_token'] as String?,
      entries: entries,
      etag: etag,
    );
  }

  final int dictionaryVersion;
  final String? nextPageToken;
  final List<DictionaryEntryDto> entries;
  final String? etag;
}

// ---------------------------------------------------------------------------
// Classification & Feedback DTOs (007)
// ---------------------------------------------------------------------------

class ClassifyItemDto {
  const ClassifyItemDto({
    required this.itemId,
    required this.merchantText,
    required this.merchantKey,
    required this.direction,
    required this.amountBucket,
    this.bankId,
    required this.txnType,
    this.locale = 'fa',
  });

  final String itemId;
  final String merchantText;
  final String merchantKey;
  final String direction;
  final int amountBucket;
  final String? bankId;
  final String txnType;
  final String locale;

  Map<String, Object> toJson() => <String, Object>{
        'item_id': itemId,
        'merchant_text': merchantText,
        'merchant_key': merchantKey,
        'direction': direction,
        'amount_bucket': amountBucket,
        'bank_id': ?bankId,
        'txn_type': txnType,
        'locale': locale,
      };
}

class ClassifyRequest {
  const ClassifyRequest({
    required this.taxonomyVersion,
    required this.items,
  });

  final int taxonomyVersion;
  final List<ClassifyItemDto> items;

  Map<String, Object> toJson() => <String, Object>{
        'taxonomy_version': taxonomyVersion,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class CategoryAlternativeDto {
  const CategoryAlternativeDto({
    required this.categoryId,
    required this.confidence,
  });

  factory CategoryAlternativeDto.fromJson(Map<String, dynamic> json) {
    return CategoryAlternativeDto(
      categoryId: json['category_id'] as String,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }

  final String categoryId;
  final double confidence;
}

class PredictionDto {
  const PredictionDto({
    required this.itemId,
    this.categoryId,
    required this.confidence,
    required this.level,
    this.modelId = '',
    this.promptVersion = '',
    this.alternatives = const <CategoryAlternativeDto>[],
  });

  factory PredictionDto.fromJson(Map<String, dynamic> json) {
    final alts = (json['alternatives'] as List<dynamic>? ?? const [])
        .map((e) => CategoryAlternativeDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return PredictionDto(
      itemId: json['item_id'] as String,
      categoryId: json['category_id'] as String?,
      confidence: (json['confidence'] as num).toDouble(),
      level: json['level'] as String,
      modelId: json['model_id'] as String? ?? '',
      promptVersion: json['prompt_version'] as String? ?? '',
      alternatives: alts,
    );
  }

  final String itemId;
  final String? categoryId;
  final double confidence;
  final String level;
  final String modelId;
  final String promptVersion;
  final List<CategoryAlternativeDto> alternatives;
}

class ClassifyResponse {
  const ClassifyResponse({required this.predictions});

  factory ClassifyResponse.fromJson(Map<String, dynamic> json) {
    final preds = (json['predictions'] as List<dynamic>? ?? const [])
        .map((e) => PredictionDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return ClassifyResponse(predictions: preds);
  }

  final List<PredictionDto> predictions;
}

class FeedbackRequest {
  const FeedbackRequest({
    required this.merchantText,
    required this.merchantKey,
    this.fromCategoryId,
    required this.toCategoryId,
    this.fromLevel,
    this.modelRef,
    required this.taxonomyVersion,
  });

  final String merchantText;
  final String merchantKey;
  final String? fromCategoryId;
  final String toCategoryId;
  final String? fromLevel;
  final String? modelRef;
  final int taxonomyVersion;

  Map<String, Object?> toJson() => <String, Object?>{
        'merchant_text': merchantText,
        'merchant_key': merchantKey,
        if (fromCategoryId != null) 'from_category_id': fromCategoryId,
        'to_category_id': toCategoryId,
        if (fromLevel != null) 'from_level': fromLevel,
        if (modelRef != null) 'model_ref': modelRef,
        'taxonomy_version': taxonomyVersion,
      };
}

// ---------------------------------------------------------------------------
// Search Interpret DTOs (008)
// ---------------------------------------------------------------------------

class InterpretRequest {
  const InterpretRequest({
    required this.query,
    this.locale = 'fa',
    required this.todayJalali,
    required this.taxonomyVersion,
  });

  final String query;
  final String locale;
  final String todayJalali;
  final int taxonomyVersion;

  Map<String, Object> toJson() => <String, Object>{
        'query': query,
        'locale': locale,
        'today_jalali': todayJalali,
        'taxonomy_version': taxonomyVersion,
      };
}

class InterpretMerchantMatchDto {
  const InterpretMerchantMatchDto({
    required this.merchantKey,
    this.displayNameFa,
    required this.score,
    this.categoryId = '',
  });

  factory InterpretMerchantMatchDto.fromJson(Map<String, dynamic> json) {
    return InterpretMerchantMatchDto(
      merchantKey: json['merchant_key'] as String,
      displayNameFa: json['display_name_fa'] as String?,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      categoryId: json['category_id'] as String? ?? '',
    );
  }

  final String merchantKey;
  final String? displayNameFa;
  final double score;

  /// The catalog's category for this merchant (022). Empty when the match came
  /// from a name index with no category behind it.
  final String categoryId;
}

class InterpretFilterDto {
  const InterpretFilterDto({
    this.categoryIds = const <String>[],
    this.merchants = const <InterpretMerchantMatchDto>[],
    this.direction = '',
    this.jalaliFrom = '',
    this.jalaliTo = '',
    this.amountMinMinor,
    this.amountMaxMinor,
    this.textTerms = const <String>[],
  });

  factory InterpretFilterDto.fromJson(Map<String, dynamic> json) {
    return InterpretFilterDto(
      categoryIds: (json['category_ids'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      merchants: (json['merchants'] as List<dynamic>? ?? const [])
          .map((e) =>
              InterpretMerchantMatchDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      direction: json['direction'] as String? ?? '',
      jalaliFrom: json['jalali_from'] as String? ?? '',
      jalaliTo: json['jalali_to'] as String? ?? '',
      amountMinMinor: _parseNullableMinorUnits(json['amount_min_minor']),
      amountMaxMinor: _parseNullableMinorUnits(json['amount_max_minor']),
      textTerms: (json['text_terms'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
    );
  }

  final List<String> categoryIds;
  final List<InterpretMerchantMatchDto> merchants;
  final String direction;
  final String jalaliFrom;
  final String jalaliTo;
  final int? amountMinMinor;
  final int? amountMaxMinor;
  final List<String> textTerms;
}

class InterpretResponse {
  const InterpretResponse({
    required this.filter,
    required this.explanationFa,
    required this.confidence,
    this.modelId = '',
    this.promptVersion = '',
  });

  factory InterpretResponse.fromJson(Map<String, dynamic> json) {
    return InterpretResponse(
      filter:
          InterpretFilterDto.fromJson(json['filter'] as Map<String, dynamic>),
      explanationFa: json['explanation_fa'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      modelId: json['model_id'] as String? ?? '',
      promptVersion: json['prompt_version'] as String? ?? '',
    );
  }

  final InterpretFilterDto filter;
  final String explanationFa;
  final double confidence;
  final String modelId;
  final String promptVersion;
}

// ---------------------------------------------------------------------------
// Crypto Portfolio DTOs (010, INV-8 read-only public addresses)
// ---------------------------------------------------------------------------

class CryptoWalletRefDto {
  const CryptoWalletRefDto({
    required this.chain,
    required this.network,
    required this.address,
  });

  final String chain;
  final String network;
  final String address;

  Map<String, Object> toJson() => <String, Object>{
        'chain': chain,
        'network': network,
        'address': address,
      };
}

class CryptoAssetDto {
  const CryptoAssetDto({
    required this.symbol,
    this.contractAddress,
    required this.balanceRaw,
    required this.decimals,
  });

  factory CryptoAssetDto.fromJson(Map<String, dynamic> json) {
    return CryptoAssetDto(
      symbol: json['symbol'] as String,
      contractAddress: json['contract_address'] as String?,
      balanceRaw: json['balance_raw'] as String,
      decimals: (json['decimals'] as num).toInt(),
    );
  }

  final String symbol;
  final String? contractAddress;
  final String balanceRaw;
  final int decimals;
}

class CryptoWalletBalanceDto {
  const CryptoWalletBalanceDto({
    required this.index,
    required this.status,
    required this.isStale,
    this.fetchedAt,
    required this.assets,
  });

  factory CryptoWalletBalanceDto.fromJson(Map<String, dynamic> json) {
    final fetchedRaw = json['fetched_at'] as String?;
    return CryptoWalletBalanceDto(
      index: (json['index'] as num).toInt(),
      status: json['status'] as String,
      isStale: json['is_stale'] as bool,
      fetchedAt: fetchedRaw == null ? null : DateTime.parse(fetchedRaw),
      assets: (json['assets'] as List<dynamic>? ?? const [])
          .map((e) => CryptoAssetDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final int index;
  final String status;
  final bool isStale;
  final DateTime? fetchedAt;
  final List<CryptoAssetDto> assets;
}

class CryptoBalancesResponse {
  const CryptoBalancesResponse({
    required this.results,
    this.cacheStaleHeader = false,
  });

  factory CryptoBalancesResponse.fromJson(
    Map<String, dynamic> json, {
    bool cacheStaleHeader = false,
  }) {
    return CryptoBalancesResponse(
      results: (json['results'] as List<dynamic>? ?? const [])
          .map((e) =>
              CryptoWalletBalanceDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      cacheStaleHeader: cacheStaleHeader,
    );
  }

  final List<CryptoWalletBalanceDto> results;
  final bool cacheStaleHeader;
}

class CryptoPriceDto {
  const CryptoPriceDto({
    required this.symbol,
    required this.usdCents,
    required this.irrMinor,
    required this.change24hBp,
  });

  factory CryptoPriceDto.fromJson(Map<String, dynamic> json) {
    return CryptoPriceDto(
      symbol: json['symbol'] as String,
      usdCents: _parseMinorUnits(json['usd_cents']),
      irrMinor: _parseMinorUnits(json['irr_minor']),
      change24hBp: (json['change_24h_bp'] as num).toInt(),
    );
  }

  final String symbol;
  final int usdCents;
  final int irrMinor;
  final int change24hBp;
}

class CryptoPricesResponse {
  const CryptoPricesResponse({
    required this.usdtIrrMinor,
    required this.isStale,
    required this.pricedAt,
    required this.prices,
    this.cacheStaleHeader = false,
  });

  factory CryptoPricesResponse.fromJson(
    Map<String, dynamic> json, {
    bool cacheStaleHeader = false,
  }) {
    return CryptoPricesResponse(
      usdtIrrMinor: _parseMinorUnits(json['usdt_irr_minor']),
      isStale: json['is_stale'] as bool,
      pricedAt: DateTime.parse(json['priced_at'] as String),
      prices: (json['prices'] as List<dynamic>? ?? const [])
          .map((e) => CryptoPriceDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      cacheStaleHeader: cacheStaleHeader,
    );
  }

  final int usdtIrrMinor;
  final bool isStale;
  final DateTime pricedAt;
  final List<CryptoPriceDto> prices;
  final bool cacheStaleHeader;
}

// ---------------------------------------------------------------------------
// Cloud Sync & Dashboard Summary DTOs (016)
// ---------------------------------------------------------------------------

class SyncStatusDto {
  const SyncStatusDto({
    required this.hasReplica,
    required this.recordCount,
    this.lastPushAt,
    required this.syncingDevices30d,
    required this.serverCursor,
  });

  factory SyncStatusDto.fromJson(Map<String, dynamic> json) => SyncStatusDto(
    hasReplica: json['has_replica'] as bool,
    recordCount: (json['record_count'] as num).toInt(),
    lastPushAt: json['last_push_at'] == null
        ? null
        : DateTime.parse(json['last_push_at'] as String),
    syncingDevices30d: (json['syncing_devices_30d'] as num).toInt(),
    serverCursor: json['server_cursor'] as String,
  );

  final bool hasReplica;
  final int recordCount;
  final DateTime? lastPushAt;
  final int syncingDevices30d;
  final String serverCursor;
}

class SyncRecordDto {
  const SyncRecordDto({
    required this.table,
    required this.id,
    required this.version,
    required this.updatedAt,
    this.deletedAt,
    this.serverSeq,
    required this.fields,
  });

  factory SyncRecordDto.fromJson(Map<String, dynamic> json) => SyncRecordDto(
    table: json['table'] as String,
    id: json['id'] as String,
    version: (json['version'] as num).toInt(),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    deletedAt: json['deleted_at'] == null
        ? null
        : DateTime.parse(json['deleted_at'] as String),
    serverSeq: json['server_seq'] as String?,
    fields: Map<String, Object?>.from(json['fields'] as Map),
  );

  final String table;
  final String id;
  final int version;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? serverSeq;
  final Map<String, Object?> fields;

  Map<String, Object?> toJson() => <String, Object?>{
    'table': table,
    'id': id,
    'version': version,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
    'fields': fields,
  };
}

class SyncPushRequest {
  const SyncPushRequest({required this.deviceId, required this.records});

  final String deviceId;
  final List<SyncRecordDto> records;

  Map<String, Object?> toJson() => <String, Object?>{
    'device_id': deviceId,
    'records': records.map((r) => r.toJson()).toList(),
  };
}

class SyncPushItemResultDto {
  const SyncPushItemResultDto({
    required this.id,
    required this.status,
    required this.serverSeq,
  });

  factory SyncPushItemResultDto.fromJson(Map<String, dynamic> json) =>
      SyncPushItemResultDto(
        id: json['id'] as String,
        status: json['status'] as String,
        serverSeq: json['server_seq'] as String,
      );

  final String id;
  final String status;
  final String serverSeq;
}

class SyncPushResponse {
  const SyncPushResponse({required this.results, required this.serverCursor});

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) =>
      SyncPushResponse(
        results: (json['results'] as List<dynamic>)
            .map((e) => SyncPushItemResultDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        serverCursor: json['server_cursor'] as String,
      );

  final List<SyncPushItemResultDto> results;
  final String serverCursor;
}

class SyncPullResponse {
  const SyncPullResponse({
    required this.records,
    required this.nextCursor,
    required this.hasMore,
  });

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) =>
      SyncPullResponse(
        records: (json['records'] as List<dynamic>)
            .map((e) => SyncRecordDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        nextCursor: json['next_cursor'] as String,
        hasMore: json['has_more'] as bool,
      );

  final List<SyncRecordDto> records;
  final String nextCursor;
  final bool hasMore;
}

class DashboardSummaryCategoryDto {
  const DashboardSummaryCategoryDto({
    required this.categoryId,
    required this.expenseMinor,
    required this.count,
  });

  factory DashboardSummaryCategoryDto.fromJson(Map<String, dynamic> json) =>
      DashboardSummaryCategoryDto(
        categoryId: json['category_id'] as String,
        expenseMinor: _parseMinorUnits(json['expense_minor']),
        count: (json['count'] as num).toInt(),
      );

  final String categoryId;
  final int expenseMinor;
  final int count;
}

class DashboardSummaryDto {
  const DashboardSummaryDto({
    required this.month,
    required this.currency,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.categories,
  });

  factory DashboardSummaryDto.fromJson(Map<String, dynamic> json) =>
      DashboardSummaryDto(
        month: (json['month'] as num).toInt(),
        currency: json['currency'] as String,
        incomeMinor: _parseMinorUnits(json['income_minor']),
        expenseMinor: _parseMinorUnits(json['expense_minor']),
        categories: (json['categories'] as List<dynamic>)
            .map(
              (e) => DashboardSummaryCategoryDto.fromJson(
                e as Map<String, dynamic>,
              ),
            )
            .toList(),
      );

  final int month;
  final String currency;
  final int incomeMinor;
  final int expenseMinor;
  final List<DashboardSummaryCategoryDto> categories;
}

// ---------------------------------------------------------------------------
// Shared Spaces & Bill Splitting DTOs (013)
// ---------------------------------------------------------------------------

class SpaceSummaryDto {
  const SpaceSummaryDto({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.myBalanceMinor,
    required this.totalSpentMinor,
    required this.updatedAt,
  });

  factory SpaceSummaryDto.fromJson(Map<String, dynamic> json) =>
      SpaceSummaryDto(
        id: json['id'] as String,
        name: json['name'] as String,
        memberCount: (json['member_count'] as num).toInt(),
        myBalanceMinor: _parseMinorUnits(json['my_balance_minor']),
        totalSpentMinor: _parseMinorUnits(json['total_spent_minor']),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  final String id;
  final String name;
  final int memberCount;
  final int myBalanceMinor;
  final int totalSpentMinor;
  final DateTime updatedAt;
}

class SpaceListDto {
  const SpaceListDto({required this.totalBalanceMinor, required this.spaces});

  factory SpaceListDto.fromJson(Map<String, dynamic> json) => SpaceListDto(
    totalBalanceMinor: _parseMinorUnits(json['total_balance_minor']),
    spaces: (json['spaces'] as List<dynamic>)
        .map((e) => SpaceSummaryDto.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  final int totalBalanceMinor;
  final List<SpaceSummaryDto> spaces;
}

class CreateSpaceRequest {
  const CreateSpaceRequest({required this.name, required this.myNickname});

  final String name;
  final String myNickname;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'my_nickname': myNickname,
  };
}

class JoinSpaceRequest {
  const JoinSpaceRequest({
    required this.inviteCode,
    required this.nickname,
    this.claimMemberId,
  });

  final String inviteCode;
  final String nickname;
  final String? claimMemberId;

  Map<String, Object?> toJson() => <String, Object?>{
    'invite_code': inviteCode,
    'nickname': nickname,
    'claim_member_id': ?claimMemberId,
  };
}

class SpaceMemberDto {
  const SpaceMemberDto({
    required this.id,
    required this.nickname,
    required this.role,
    required this.kind,
    required this.balanceMinor,
  });

  factory SpaceMemberDto.fromJson(Map<String, dynamic> json) => SpaceMemberDto(
    id: json['id'] as String,
    nickname: json['nickname'] as String,
    role: json['role'] as String,
    kind: json['kind'] as String,
    balanceMinor: _parseMinorUnits(json['balance_minor']),
  );

  final String id;
  final String nickname;
  final String role;
  final String kind;
  final int balanceMinor;
}

class SpaceDetailDto {
  const SpaceDetailDto({
    required this.id,
    required this.name,
    required this.myMemberId,
    required this.myRole,
    required this.inviteCode,
    required this.inviteExpiresAt,
    required this.currency,
    required this.totalSpentMinor,
    required this.members,
  });

  factory SpaceDetailDto.fromJson(Map<String, dynamic> json) => SpaceDetailDto(
    id: json['id'] as String,
    name: json['name'] as String,
    myMemberId: json['my_member_id'] as String,
    myRole: json['my_role'] as String,
    inviteCode: json['invite_code'] as String,
    inviteExpiresAt: DateTime.parse(json['invite_expires_at'] as String),
    currency: json['currency'] as String,
    totalSpentMinor: _parseMinorUnits(json['total_spent_minor']),
    members: (json['members'] as List<dynamic>)
        .map((e) => SpaceMemberDto.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String name;
  final String myMemberId;
  final String myRole;
  final String inviteCode;
  final DateTime inviteExpiresAt;
  final String currency;
  final int totalSpentMinor;
  final List<SpaceMemberDto> members;
}

class SettlementTransferDto {
  const SettlementTransferDto({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountMinor,
  });

  factory SettlementTransferDto.fromJson(Map<String, dynamic> json) =>
      SettlementTransferDto(
        fromMemberId: json['from_member_id'] as String,
        toMemberId: json['to_member_id'] as String,
        amountMinor: _parseMinorUnits(json['amount_minor']),
      );

  final String fromMemberId;
  final String toMemberId;
  final int amountMinor;
}

class SettlementPlanDto {
  const SettlementPlanDto({required this.transfers});

  factory SettlementPlanDto.fromJson(Map<String, dynamic> json) =>
      SettlementPlanDto(
        transfers: (json['transfers'] as List<dynamic>)
            .map((e) => SettlementTransferDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  final List<SettlementTransferDto> transfers;
}

// ---------------------------------------------------------------------------
// Admin Portal DTOs (018)
// ---------------------------------------------------------------------------

class AdminLoginRequest {
  const AdminLoginRequest({
    required this.email,
    required this.password,
    required this.totp,
  });

  final String email;
  final String password;
  final String totp;

  Map<String, Object?> toJson() => <String, Object?>{
    'email': email,
    'password': password,
    'totp': totp,
  };
}

class AdminSessionDto {
  const AdminSessionDto({
    required this.accessToken,
    required this.expiresIn,
    required this.mustChangePassword,
  });

  factory AdminSessionDto.fromJson(Map<String, dynamic> json) =>
      AdminSessionDto(
        accessToken: json['access_token'] as String,
        expiresIn: (json['expires_in'] as num).toInt(),
        mustChangePassword: json['must_change_password'] as bool,
      );

  final String accessToken;
  final int expiresIn;
  final bool mustChangePassword;
}

class AdminTemplateSummaryDto {
  const AdminTemplateSummaryDto({
    required this.templateId,
    required this.bankId,
    required this.version,
    required this.matchRateBp,
    required this.fixturesPassing,
    required this.openProposals,
    required this.needsReview,
  });

  factory AdminTemplateSummaryDto.fromJson(Map<String, dynamic> json) =>
      AdminTemplateSummaryDto(
        templateId: json['template_id'] as String,
        bankId: json['bank_id'] as String,
        version: json['version'] as String,
        matchRateBp: (json['match_rate_bp'] as num).toInt(),
        fixturesPassing: (json['fixtures_passing'] as num).toInt(),
        openProposals: (json['open_proposals'] as num).toInt(),
        needsReview: json['needs_review'] as bool,
      );

  final String templateId;
  final String bankId;
  final String version;
  final int matchRateBp;
  final int fixturesPassing;
  final int openProposals;
  final bool needsReview;
}

class AdminTemplateListDto {
  const AdminTemplateListDto({
    required this.bundleVersion,
    required this.bundleSha256,
    required this.keyId,
    required this.templates,
  });

  factory AdminTemplateListDto.fromJson(Map<String, dynamic> json) =>
      AdminTemplateListDto(
        bundleVersion: (json['bundle_version'] as num).toInt(),
        bundleSha256: json['bundle_sha256'] as String,
        keyId: json['key_id'] as String,
        templates: (json['templates'] as List<dynamic>)
            .map(
              (e) =>
                  AdminTemplateSummaryDto.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      );

  final int bundleVersion;
  final String bundleSha256;
  final String keyId;
  final List<AdminTemplateSummaryDto> templates;
}

// ---------------------------------------------------------------------------
// Voice label DTOs (022)
// ---------------------------------------------------------------------------

/// One of the caller's own rows, offered as a row the phrase might be about.
///
/// Scrubbed before it is built: no raw message text, no account or card number,
/// no IBAN, no person name (INV-1, INV-2). Money travels as a decimal string so
/// nothing parses it as a float (INV-7).
class VoiceCandidateDto {
  const VoiceCandidateDto({
    required this.rowId,
    required this.amountMinor,
    required this.currency,
    required this.occurredAt,
    required this.labelSource,
    this.direction = '',
    this.merchantDisplay = '',
    this.categoryId = '',
    this.note = '',
  });

  final String rowId;
  final int amountMinor;
  final String currency;
  final DateTime occurredAt;

  /// `none`, `ai` or `user`: who last set this row's label.
  final String labelSource;
  final String direction;
  final String merchantDisplay;
  final String categoryId;
  final String note;

  Map<String, Object> toJson() => <String, Object>{
        'row_id': rowId,
        'amount_minor': amountMinor.toString(),
        'currency': currency,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'label_source': labelSource,
        if (direction.isNotEmpty) 'direction': direction,
        if (merchantDisplay.isNotEmpty) 'merchant_display': merchantDisplay,
        if (categoryId.isNotEmpty) 'category_id': categoryId,
        if (note.isNotEmpty) 'note': note,
      };
}

/// The JSON part of a voice-label request. The recording travels beside it as a
/// separate multipart part, so it is not a field here.
class VoiceLabelRequest {
  const VoiceLabelRequest({
    required this.candidates,
    required this.taxonomyVersion,
    this.transcript = '',
    this.locale = 'fa',
    this.now,
  });

  final List<VoiceCandidateDto> candidates;
  final int taxonomyVersion;

  /// A phrase the device already has as text. Sent instead of audio.
  final String transcript;
  final String locale;

  /// The device's clock, so «دیروز» resolves against the moment the user spoke.
  final DateTime? now;

  Map<String, Object> toJson() => <String, Object>{
        'candidates': candidates.map((c) => c.toJson()).toList(),
        'taxonomy_version': taxonomyVersion,
        'locale': locale,
        if (transcript.isNotEmpty) 'transcript': transcript,
        // UTC, because a local toIso8601String has no offset and core refuses it.
        if (now != null) 'now': now!.toUtc().toIso8601String(),
      };
}

/// A recording to transcribe.
class VoiceAudioUpload {
  const VoiceAudioUpload({
    required this.bytes,
    required this.mimeType,
    this.filename = 'phrase.m4a',
  });

  final List<int> bytes;
  final String mimeType;
  final String filename;
}

/// One row the server proposes, with the label it would put on it.
class VoiceProposalDto {
  const VoiceProposalDto({
    required this.rowId,
    this.merchantKey = '',
    this.merchantDisplayFa = '',
    this.categoryId = '',
    this.confidence = 0,
    this.replacesUserLabel = false,
    this.reasonFa = '',
  });

  factory VoiceProposalDto.fromJson(Map<String, dynamic> json) {
    return VoiceProposalDto(
      rowId: json['row_id'] as String? ?? '',
      merchantKey: json['merchant_key'] as String? ?? '',
      merchantDisplayFa: json['merchant_display_fa'] as String? ?? '',
      categoryId: json['category_id'] as String? ?? '',
      confidence: (json['confidence'] as num? ?? 0).toDouble(),
      replacesUserLabel: json['replaces_user_label'] as bool? ?? false,
      reasonFa: json['reason_fa'] as String? ?? '',
    );
  }

  final String rowId;
  final String merchantKey;
  final String merchantDisplayFa;
  final String categoryId;

  /// 0..1. A ranking and display value only; never money.
  final double confidence;
  final bool replacesUserLabel;
  final String reasonFa;
}

/// What the server heard, and the row or rows it means.
class VoiceLabelResponse {
  const VoiceLabelResponse({
    required this.transcript,
    required this.outcome,
    required this.proposals,
    this.spokenAmountMinor,
    this.spokenMerchantText = '',
    this.level = '',
    this.sttModelId = '',
    this.modelId = '',
    this.promptVersion = '',
  });

  factory VoiceLabelResponse.fromJson(Map<String, dynamic> json) {
    return VoiceLabelResponse(
      transcript: json['transcript'] as String? ?? '',
      outcome: json['outcome'] as String? ?? 'not_understood',
      proposals: (json['proposals'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => VoiceProposalDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      spokenAmountMinor: _parseNullableMinorUnits(json['spoken_amount_minor']),
      spokenMerchantText: json['spoken_merchant_text'] as String? ?? '',
      level: json['level'] as String? ?? '',
      sttModelId: json['stt_model_id'] as String? ?? '',
      modelId: json['model_id'] as String? ?? '',
      promptVersion: json['prompt_version'] as String? ?? '',
    );
  }

  /// `matched`, `ambiguous`, `not_found` or `not_understood`.
  final String outcome;
  final String transcript;
  final List<VoiceProposalDto> proposals;

  /// The amount heard in the phrase, or null when it named none.
  final int? spokenAmountMinor;
  final String spokenMerchantText;

  /// Provenance (INV-6).
  final String level;
  final String sttModelId;
  final String modelId;
  final String promptVersion;
}

// ---------------------------------------------------------------------------
// CoreApiClient (INV-4: single ingress via core-api; INV-7: int64 minor units)
// ---------------------------------------------------------------------------

/// Typed HTTP client for SmartFinance core-api demo and MVP endpoints.
class CoreApiClient {
  CoreApiClient(this._dio);

  final Dio _dio;

  Future<DeviceChallengeResponse> createDeviceChallenge() async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/devices/challenge',
    );
    return DeviceChallengeResponse.fromJson(resp.data!);
  }

  Future<RegisterDeviceResponse> registerDevice(
    RegisterDeviceRequest request,
  ) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/devices/register',
      data: request.toJson(),
    );
    return RegisterDeviceResponse.fromJson(resp.data!);
  }

  Future<TokenPairDto> refreshToken(String refreshToken) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/auth/token/refresh',
      data: <String, Object>{'refresh_token': refreshToken},
    );
    return TokenPairDto.fromJson(resp.data!);
  }

  Future<SendOtpResponse> sendOtp(SendOtpRequest request) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/auth/otp/send',
      data: request.toJson(),
    );
    return SendOtpResponse.fromJson(resp.data!);
  }

  Future<VerifyOtpResponse> verifyOtp(VerifyOtpRequest request) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/auth/otp/verify',
      data: request.toJson(),
    );
    return VerifyOtpResponse.fromJson(resp.data!);
  }

  Future<AltchaChallengeDto> getCaptcha() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/auth/captcha');
    return AltchaChallengeDto.fromJson(resp.data!);
  }

  Future<void> logout() async {
    await _dio.post<void>('/v1/auth/logout');
  }

  Future<AuthUserDto> getMe() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/me');
    return AuthUserDto.fromJson(resp.data!);
  }

  /// Returns `null` when the server responds with `304 Not Modified`.
  Future<TaxonomyResponse?> getTaxonomy({String? ifNoneMatch}) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/catalog/taxonomy',
      options: Options(
        headers: ifNoneMatch == null
            ? null
            : <String, Object>{'If-None-Match': ifNoneMatch},
        validateStatus: (s) => s == 200 || s == 304,
      ),
    );
    if (resp.statusCode == 304) return null;
    return TaxonomyResponse.fromJson(
      resp.data!,
      etag: resp.headers.value('etag'),
    );
  }

  /// Returns `null` when the server responds with `304 Not Modified`.
  Future<SignedTemplateBundleResponse?> getTemplateBundle({
    int? since,
    String? ifNoneMatch,
  }) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/catalog/templates',
      queryParameters: since == null ? null : <String, Object>{'since': since},
      options: Options(
        headers: ifNoneMatch == null
            ? null
            : <String, Object>{'If-None-Match': ifNoneMatch},
        validateStatus: (s) => s == 200 || s == 304,
      ),
    );
    if (resp.statusCode == 304) return null;
    return SignedTemplateBundleResponse.fromJson(
      resp.data!,
      etag: resp.headers.value('etag'),
    );
  }

  /// Returns `null` when the server responds with `304 Not Modified`.
  Future<DictionaryDeltaResponse?> getMerchantDictionary({
    int? since,
    String? pageToken,
    String? ifNoneMatch,
  }) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/catalog/merchant-dictionary',
      queryParameters: <String, Object>{
        'since': ?since,
        'page_token': ?pageToken,
      },
      options: Options(
        headers: ifNoneMatch == null
            ? null
            : <String, Object>{'If-None-Match': ifNoneMatch},
        validateStatus: (s) => s == 200 || s == 304,
      ),
    );
    if (resp.statusCode == 304) return null;
    return DictionaryDeltaResponse.fromJson(
      resp.data!,
      etag: resp.headers.value('etag'),
    );
  }

  Future<ClassifyResponse> classify(
    ClassifyRequest request, {
    required String idempotencyKey,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/classify',
      data: request.toJson(),
      options: Options(
        headers: <String, Object>{'Idempotency-Key': idempotencyKey},
      ),
    );
    return ClassifyResponse.fromJson(resp.data!);
  }

  Future<void> submitFeedback(
    FeedbackRequest request, {
    required String idempotencyKey,
  }) async {
    await _dio.post<void>(
      '/v1/feedback',
      data: request.toJson(),
      options: Options(
        headers: <String, Object>{'Idempotency-Key': idempotencyKey},
      ),
    );
  }

  Future<InterpretResponse> interpretSearch(InterpretRequest request) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/search/interpret',
      data: request.toJson(),
    );
    return InterpretResponse.fromJson(resp.data!);
  }

  /// Core allows 25 s for a voice call: transcription, then an LLM. The client's
  /// default of 12 s would throw away an answer that is still coming.
  static const Duration voiceReceiveTimeout = Duration(seconds: 27);

  /// Asks core-api which of [request.candidates] the phrase is about.
  ///
  /// Nothing is written by this call: the answer is a proposal, and the row is
  /// relabelled locally only once the user confirms (INV-3). The AI service is
  /// reached only through core-api (INV-4).
  Future<VoiceLabelResponse> resolveVoiceLabel(
    VoiceLabelRequest request, {
    VoiceAudioUpload? audio,
  }) async {
    final form = FormData();
    // The JSON part carries its own content type: the server parses it as
    // VoiceLabelRequest, not as a form field.
    form.files.add(
      MapEntry(
        'request',
        MultipartFile.fromString(
          jsonEncode(request.toJson()),
          contentType: MediaType('application', 'json'),
        ),
      ),
    );
    if (audio != null) {
      final type = audio.mimeType.split('/');
      form.files.add(
        MapEntry(
          'audio',
          MultipartFile.fromBytes(
            audio.bytes,
            filename: audio.filename,
            contentType: type.length == 2
                ? MediaType(type.first, type.last)
                : MediaType('audio', 'mp4'),
          ),
        ),
      );
    }
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/voice/label',
      data: form,
      options: Options(receiveTimeout: voiceReceiveTimeout),
    );
    return VoiceLabelResponse.fromJson(resp.data!);
  }

  Future<CryptoBalancesResponse> getCryptoBalances(
    List<CryptoWalletRefDto> wallets,
  ) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/crypto/balances',
      data: <String, Object>{
        'wallets': wallets.map((w) => w.toJson()).toList(),
      },
    );
    return CryptoBalancesResponse.fromJson(
      resp.data!,
      cacheStaleHeader:
          resp.headers.value('x-cache-stale')?.toLowerCase() == 'true',
    );
  }

  Future<CryptoPricesResponse> getCryptoPrices(List<String> symbols) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/crypto/prices',
      queryParameters: <String, Object>{'symbols': symbols.join(',')},
    );
    return CryptoPricesResponse.fromJson(
      resp.data!,
      cacheStaleHeader:
          resp.headers.value('x-cache-stale')?.toLowerCase() == 'true',
    );
  }

  // 017 Privacy & Crypto-Shredding
  Future<void> deleteMe() async {
    await _dio.delete<void>('/v1/me');
  }

  Future<void> deleteMyDevice({bool deleteLinkedUser = false}) async {
    await _dio.delete<void>(
      '/v1/devices/me',
      queryParameters: <String, Object>{
        'delete_linked_user': deleteLinkedUser,
      },
    );
  }

  // 016 Cloud Sync & Dashboard Summary
  Future<SyncStatusDto> getSyncStatus() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/sync/status');
    return SyncStatusDto.fromJson(resp.data!);
  }

  Future<SyncPushResponse> syncPush(
    SyncPushRequest request, {
    required String idempotencyKey,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/sync/push',
      data: request.toJson(),
      options: Options(
        headers: <String, Object>{'Idempotency-Key': idempotencyKey},
      ),
    );
    return SyncPushResponse.fromJson(resp.data!);
  }

  Future<SyncPullResponse> syncPull({required String cursor, int? limit}) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/sync/pull',
      queryParameters: <String, Object>{
        'cursor': cursor,
        'limit': ?limit,
      },
    );
    return SyncPullResponse.fromJson(resp.data!);
  }

  Future<void> deleteSyncReplica() async {
    await _dio.delete<void>('/v1/sync/replica');
  }

  Future<DashboardSummaryDto> getDashboardSummary(int month) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/dashboard/summary',
      queryParameters: <String, Object>{'month': month},
    );
    return DashboardSummaryDto.fromJson(resp.data!);
  }

  // 013 Shared Spaces & Bill Splitting
  Future<SpaceListDto> listSpaces() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/spaces');
    return SpaceListDto.fromJson(resp.data!);
  }

  Future<SpaceDetailDto> createSpace(
    CreateSpaceRequest request, {
    required String idempotencyKey,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/spaces',
      data: request.toJson(),
      options: Options(
        headers: <String, Object>{'Idempotency-Key': idempotencyKey},
      ),
    );
    return SpaceDetailDto.fromJson(resp.data!);
  }

  Future<SpaceDetailDto> joinSpace(JoinSpaceRequest request) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/spaces/join',
      data: request.toJson(),
    );
    return SpaceDetailDto.fromJson(resp.data!);
  }

  Future<SpaceDetailDto> getSpace(String spaceId) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/spaces/$spaceId');
    return SpaceDetailDto.fromJson(resp.data!);
  }

  Future<void> deleteSpace(String spaceId) async {
    await _dio.delete<void>('/v1/spaces/$spaceId');
  }

  Future<SettlementPlanDto> getSettlementPlan(String spaceId) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/v1/spaces/$spaceId/settlement-plan',
    );
    return SettlementPlanDto.fromJson(resp.data!);
  }

  Future<Map<String, dynamic>> confirmSettlement(
    String spaceId,
    String settlementId,
  ) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/spaces/$spaceId/settlements/$settlementId:confirm',
    );
    return resp.data!;
  }

  // 018 Admin Portal & Skeleton Telemetry
  Future<AdminSessionDto> adminLogin(AdminLoginRequest request) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/admin/v1/auth/login',
      data: request.toJson(),
    );
    return AdminSessionDto.fromJson(resp.data!);
  }

  Future<AdminSessionDto> adminRefresh() async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/admin/v1/auth/refresh',
    );
    return AdminSessionDto.fromJson(resp.data!);
  }

  Future<void> adminLogout() async {
    await _dio.post<void>('/admin/v1/auth/logout');
  }

  Future<AdminTemplateListDto> adminListTemplates() async {
    final resp = await _dio.get<Map<String, dynamic>>('/admin/v1/templates');
    return AdminTemplateListDto.fromJson(resp.data!);
  }

  Future<int> submitSkeletons(List<Map<String, Object?>> items) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/catalog/skeletons',
      data: <String, Object>{'items': items},
    );
    return (resp.data!['accepted'] as num).toInt();
  }

  Future<void> submitParseStats({
    required String day,
    required int bundleVersion,
    required List<Map<String, Object?>> stats,
  }) async {
    await _dio.post<void>(
      '/v1/catalog/parse-stats',
      data: <String, Object>{
        'day': day,
        'bundle_version': bundleVersion,
        'stats': stats,
      },
    );
  }
}

final coreApiClientProvider = Provider<CoreApiClient>(
  (ref) => CoreApiClient(ref.watch(dioProvider)),
);
