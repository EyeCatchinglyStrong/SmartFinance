import 'dart:convert';

import '../../../data/local/repositories/settings_repository.dart';
import '../../../ingestion/parse/fallback_parser.dart';
import '../../../ingestion/privacy/scrubber.dart';
import 'skeleton_builder.dart';

/// Scrubbed, digit-free SMS format candidate queued on-device (N-11).
class SkeletonCandidate {
  const SkeletonCandidate({
    required this.bankId,
    required this.senderId,
    required this.skeletonText,
    required this.bundleVersion,
    required this.skeletonHash,
  });

  factory SkeletonCandidate.fromText({
    required String bankId,
    required String senderId,
    required String skeletonText,
    required int bundleVersion,
  }) {
    return SkeletonCandidate(
      bankId: bankId,
      senderId: senderId,
      skeletonText: skeletonText,
      bundleVersion: bundleVersion,
      skeletonHash: _fnv1a64Hex(skeletonText),
    );
  }

  factory SkeletonCandidate.fromJson(Map<String, dynamic> json) {
    return SkeletonCandidate(
      bankId: json['bank_id'] as String,
      senderId: (json['sender_id'] as String?) ?? 'unknown',
      skeletonText: json['skeleton_text'] as String,
      bundleVersion: (json['bundle_version'] as num).toInt(),
      skeletonHash: json['skeleton_hash'] as String,
    );
  }

  final String bankId;
  final String senderId;
  final String skeletonText;
  final int bundleVersion;
  final String skeletonHash;

  Map<String, Object?> toUploadPayload() => <String, Object?>{
    'bank_id': bankId,
    'sender_id': senderId,
    'skeleton_text': skeletonText,
    'bundle_version': bundleVersion,
  };

  Map<String, Object?> toJson() => <String, Object?>{
    'bank_id': bankId,
    'sender_id': senderId,
    'skeleton_text': skeletonText,
    'bundle_version': bundleVersion,
    'skeleton_hash': skeletonHash,
  };

  static String _fnv1a64Hex(String input) {
    var hash = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = (BigInt.one << 64) - BigInt.one;
    for (final byte in utf8.encode(input)) {
      hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }
}

/// Detects bank-like SMS from unknown senders using [FallbackParser] +
/// [SkeletonBuilder] while dropping OTPs, promos, personal mobile senders,
/// and any residual digits. [SmsScrubber] masks the names.
class SkeletonCandidateDetector {
  const SkeletonCandidateDetector._();

  static final RegExp _personalMobileRe = RegExp(
    r'^(?:\+?98|0098|0)?9[0-9]{9}$',
  );

  /// Returns true when [senderId] looks like a personal Iranian mobile number
  /// (ASCII, Persian, or Arabic-Indic digits) rather than a bank shortcode.
  static bool isPersonalPhoneSender(String senderId) {
    final buf = StringBuffer();
    for (final codeUnit in senderId.trim().codeUnits) {
      if (codeUnit >= 0x06F0 && codeUnit <= 0x06F9) {
        buf.writeCharCode(0x30 + (codeUnit - 0x06F0));
      } else if (codeUnit >= 0x0660 && codeUnit <= 0x0669) {
        buf.writeCharCode(0x30 + (codeUnit - 0x0660));
      } else if (codeUnit == 0x20 || codeUnit == 0x2D || codeUnit == 0x200C) {
        continue;
      } else {
        buf.writeCharCode(codeUnit);
      }
    }
    return _personalMobileRe.hasMatch(buf.toString());
  }

  static SkeletonCandidate? detect({
    required String senderId,
    required String body,
    required int bundleVersion,
    required SmsScrubber scrubber,
    String bankId = 'unknown',
    List<RegExp> ignorePatterns = const [],
  }) {
    if (isPersonalPhoneSender(senderId)) return null;

    final parsed = FallbackParser(ignorePatterns: ignorePatterns).parse(body);
    if (parsed == null) return null;

    final skeleton = SkeletonBuilder.build(body);
    if (skeleton == null) return null;
    // Numbers have their placeholders by now, so all the scrubber can find is names.
    final skeletonText = scrubber
        .scrub(skeleton)
        .replaceAll(SmsScrubber.masked, '<NAME>');

    return SkeletonCandidate.fromText(
      bankId: bankId.trim().isEmpty ? 'unknown' : bankId.trim(),
      senderId: senderId.trim().isEmpty ? 'unknown' : senderId.trim(),
      skeletonText: skeletonText,
      bundleVersion: bundleVersion,
    );
  }
}

/// Persists scrubbed skeleton candidates locally in `app_settings` until
/// consent is granted and the daily upload job runs.
class SkeletonCandidateStore {
  const SkeletonCandidateStore(this._settings);

  static const _queueKey = 'pending_skeleton_candidates';
  static const _maxStored = 100;

  final SettingsRepository _settings;

  Future<List<SkeletonCandidate>> pending() async {
    final raw = await _settings.readSetting(_queueKey);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SkeletonCandidate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> enqueue(SkeletonCandidate candidate) async {
    final current = (await pending()).toList();
    if (current.any((c) => c.skeletonHash == candidate.skeletonHash)) {
      return;
    }
    current.add(candidate);
    if (current.length > _maxStored) {
      current.removeRange(0, current.length - _maxStored);
    }
    await _settings.writeSetting(
      _queueKey,
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> removeByHashes(Set<String> hashes) async {
    if (hashes.isEmpty) return;
    final remaining = (await pending())
        .where((c) => !hashes.contains(c.skeletonHash))
        .toList();
    if (remaining.isEmpty) {
      await _settings.writeSetting(_queueKey, null);
      return;
    }
    await _settings.writeSetting(
      _queueKey,
      jsonEncode(remaining.map((e) => e.toJson()).toList()),
    );
  }
}
