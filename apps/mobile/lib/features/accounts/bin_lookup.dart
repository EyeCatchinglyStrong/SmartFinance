import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/digits.dart';
import '../../data/local/app_database.dart';
import '../../data/local/balances.dart';

const _catalogPublicKey = 'WSufVRO8OQYZnVVxajfEnZCS8UeZUBRrjylctH6h87U';
final RegExp _sixDigitBinPattern = RegExp(r'^[0-9]{6}$');

/// Loads and verifies the bundled catalog asset using its pinned Ed25519 key.
Future<Map<String, dynamic>> loadVerifiedBundledCatalog({
  AssetBundle? bundle,
}) async {
  final assets = bundle ?? rootBundle;
  final loaded = await assets.load('assets/catalog/bundle.v1.json');
  final bytes = loaded.buffer.asUint8List(
    loaded.offsetInBytes,
    loaded.lengthInBytes,
  );
  final encodedSignature = await assets.loadString(
    'assets/catalog/bundle.v1.sig',
  );
  final verified = await Ed25519().verify(
    bytes,
    signature: Signature(
      base64Url.decode(base64Url.normalize(encodedSignature.trim())),
      publicKey: SimplePublicKey(
        base64Url.decode(base64Url.normalize(_catalogPublicKey)),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!verified) {
    throw const FormatException('Bundled catalog signature mismatch.');
  }
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Bundled catalog payload is not a JSON map.');
  }
  return decoded;
}

/// Immutable BIN-to-bank resolver derived from an active verified bundle.
///
/// When a BIN appears under multiple banks in the catalog (for example `621986`
/// shared by `blubank` and `bank-saman` in `bundle.v1.json`), [lookup] resolves
/// deterministically to the first listed `bank_id` in catalog order, while
/// [bankIdsForBin] exposes all matching `bank_id`s in catalog order.
class BinLookup {
  const BinLookup._({
    required this.binToBankId,
    required Map<String, List<String>> binToBankIds,
    this.bundleVersion,
  }) : _binToBankIds = binToBankIds;

  /// Creates an empty [BinLookup] with no indexed BINs.
  const BinLookup.empty({int? bundleVersion})
    : this._(
        binToBankId: const {},
        binToBankIds: const {},
        bundleVersion: bundleVersion,
      );

  /// Derives a fresh immutable [BinLookup] from a decoded bundle catalog map.
  factory BinLookup.fromCatalog(Map<String, dynamic> catalog) {
    final primary = <String, String>{};
    final all = <String, List<String>>{};
    final banks = catalog['banks'];
    final rawVersion = catalog['bundle_version'];
    final bundleVersion = rawVersion is int ? rawVersion : null;

    if (banks is List) {
      for (final item in banks) {
        if (item is! Map) continue;
        final bankId = item['bank_id'];
        final bins = item['bins'];
        if (bankId is! String || bankId.isEmpty || bins is! List) continue;

        for (final rawBin in bins) {
          if (rawBin is! String) continue;
          final normalizedBin = toAsciiDigits(rawBin).trim();
          if (!_sixDigitBinPattern.hasMatch(normalizedBin)) continue;

          primary.putIfAbsent(normalizedBin, () => bankId);
          final list = all.putIfAbsent(normalizedBin, () => <String>[]);
          if (!list.contains(bankId)) {
            list.add(bankId);
          }
        }
      }
    }

    return BinLookup._(
      binToBankId: Map<String, String>.unmodifiable(primary),
      binToBankIds: Map<String, List<String>>.unmodifiable({
        for (final entry in all.entries)
          entry.key: List<String>.unmodifiable(entry.value),
      }),
      bundleVersion: bundleVersion,
    );
  }

  /// Bundle version this snapshot was built from, if present in the catalog.
  final int? bundleVersion;

  /// Unmodifiable map from normalized 6-digit BIN to deterministic primary `bank_id`.
  final Map<String, String> binToBankId;

  final Map<String, List<String>> _binToBankIds;

  /// Returns the primary `bank_id` for the leading 6 normalized digits of [input],
  /// or `null` if [input] has fewer than 6 digits, contains unsupported characters,
  /// or its BIN is unknown. Never retains or logs [input].
  String? lookup(String input) {
    final bin6 = _extractBin6(input);
    if (bin6 == null) return null;
    return binToBankId[bin6];
  }

  /// Returns all matching `bank_id`s in catalog order for the leading 6
  /// normalized digits of [input], or an empty list if unresolved or malformed.
  List<String> bankIdsForBin(String input) {
    final bin6 = _extractBin6(input);
    if (bin6 == null) return const [];
    return _binToBankIds[bin6] ?? const [];
  }

  /// Whether [input] resolves to at least one known bank BIN.
  bool containsBin(String input) => lookup(input) != null;

  static String? _extractBin6(String input) {
    final normalized = toAsciiDigits(input);
    final buffer = StringBuffer();

    for (final unit in normalized.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        if (buffer.length < 6) {
          buffer.writeCharCode(unit);
        }
      } else if (_isAllowedSeparator(unit)) {
        continue;
      } else {
        return null;
      }
    }

    return buffer.length == 6 ? buffer.toString() : null;
  }

  static bool _isAllowedSeparator(int codeUnit) =>
      codeUnit == 0x0020 ||
      codeUnit == 0x002D ||
      codeUnit == 0x2013 ||
      codeUnit == 0x2014;
}

/// Watches the active verified `TemplateBundles` row in [database] and derives
/// a fresh immutable [BinLookup] on every activation change, falling back to the
/// verified bundled `assets/catalog/bundle.v1.json` before any active row exists.
Stream<BinLookup> watchActiveBinLookup(
  AppDatabase database, {
  AssetBundle? bundle,
}) async* {
  final fallbackCatalog = await loadVerifiedBundledCatalog(bundle: bundle);
  final activeQuery = database.select(database.templateBundles)
    ..where((row) => row.isActive.equals(1));

  yield* activeQuery.watchSingleOrNull().map((row) {
    if (row == null || row.verifiedAt <= 0) {
      return BinLookup.fromCatalog(fallbackCatalog);
    }
    try {
      final decoded = jsonDecode(row.bundleJson);
      if (decoded is Map<String, dynamic> && decoded['banks'] is List) {
        return BinLookup.fromCatalog(decoded);
      }
    } catch (_) {
      // Fall back to the verified bundled catalog if stored JSON is malformed.
    }
    return BinLookup.fromCatalog(fallbackCatalog);
  });
}

/// Live active-bundle [BinLookup] derived from [localDatabaseProvider].
final binLookupProvider = StreamProvider<BinLookup>((ref) async* {
  final database = await ref.watch(localDatabaseProvider.future);
  yield* watchActiveBinLookup(database);
});
