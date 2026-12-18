import 'dart:convert';

import 'package:workmanager/workmanager.dart';

import '../../../data/local/repositories/settings_repository.dart';
import '../../../data/remote/core_api_client.dart';
import 'parse_stats.dart';
import 'skeleton_candidate.dart';

class CatalogUploadResult {
  const CatalogUploadResult({
    required this.skeletonsUploaded,
    required this.parseStatsUploaded,
  });

  final int skeletonsUploaded;
  final int parseStatsUploaded;
}

/// Daily consent-gated telemetry upload job (018 T033, N-11).
///
/// - Never uploads skeletons unless `skeleton_upload_consent` is true.
/// - Enforces <= 20 skeletons/day and deduplicates by `skeleton_hash`.
/// - Never uploads parse stats unless `cloud_feedback_consent` (c07) is true.
class CatalogUploadJob {
  CatalogUploadJob({
    required SettingsRepository settings,
    required SkeletonCandidateStore candidates,
    required ParseStatsTracker parseStats,
    required CoreApiClient api,
    DateTime Function()? now,
  }) : _settings = settings,
       _candidates = candidates,
       _parseStats = parseStats,
       _api = api,
       _now = now ?? DateTime.now;

  static const int maxSkeletonsPerDay = 20;
  static const String workmanagerTaskName = 'catalog-telemetry-upload';
  static const _dailyCountPrefix = 'skeleton_upload_count_';
  static const _uploadedHashesKey = 'uploaded_skeleton_hashes';

  final SettingsRepository _settings;
  final SkeletonCandidateStore _candidates;
  final ParseStatsTracker _parseStats;
  final CoreApiClient _api;
  final DateTime Function() _now;

  /// Registers the daily WorkManager periodic task.
  static Future<void> scheduleDaily() => Workmanager().registerPeriodicTask(
    workmanagerTaskName,
    workmanagerTaskName,
    frequency: const Duration(hours: 24),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    constraints: Constraints(networkType: NetworkType.connected),
  );

  Future<CatalogUploadResult> run({required int bundleVersion}) async {
    var skeletonsUploaded = 0;
    var parseStatsUploaded = 0;

    if (await _settings.skeletonUploadConsent()) {
      skeletonsUploaded = await _uploadSkeletons();
    }

    if (await _settings.cloudFeedbackConsent()) {
      parseStatsUploaded = await _uploadParseStats(bundleVersion: bundleVersion);
    }

    return CatalogUploadResult(
      skeletonsUploaded: skeletonsUploaded,
      parseStatsUploaded: parseStatsUploaded,
    );
  }

  Future<int> _uploadSkeletons() async {
    final today = _todayIso();
    final used =
        int.tryParse(
          await _settings.readSetting('$_dailyCountPrefix$today') ?? '',
        ) ??
        0;
    final remaining = maxSkeletonsPerDay - used;
    if (remaining <= 0) return 0;

    final pending = await _candidates.pending();
    if (pending.isEmpty) return 0;

    final seenHashes = await _loadUploadedHashes();
    final batch = <SkeletonCandidate>[];
    final duplicateHashes = <String>{};

    for (final candidate in pending) {
      if (seenHashes.contains(candidate.skeletonHash)) {
        duplicateHashes.add(candidate.skeletonHash);
        continue;
      }
      if (batch.length < remaining) {
        batch.add(candidate);
        seenHashes.add(candidate.skeletonHash);
      }
    }

    if (duplicateHashes.isNotEmpty) {
      await _candidates.removeByHashes(duplicateHashes);
    }
    if (batch.isEmpty) return 0;

    final accepted = await _api.submitSkeletons(
      batch.map((c) => c.toUploadPayload()).toList(),
    );

    final sentHashes = batch.map((c) => c.skeletonHash).toSet();
    await _candidates.removeByHashes(sentHashes);
    await _saveUploadedHashes(seenHashes);
    await _settings.writeSetting(
      '$_dailyCountPrefix$today',
      (used + batch.length).toString(),
    );
    return accepted;
  }

  Future<int> _uploadParseStats({required int bundleVersion}) async {
    final byDay = await _parseStats.pendingByDay();
    if (byDay.isEmpty) return 0;

    var uploadedDays = 0;
    for (final entry in byDay.entries) {
      if (entry.value.isEmpty) continue;
      await _api.submitParseStats(
        day: entry.key,
        bundleVersion: bundleVersion,
        stats: entry.value.map((e) => e.toJson()).toList(),
      );
      await _parseStats.clearDay(entry.key);
      uploadedDays++;
    }
    return uploadedDays;
  }

  String _todayIso() {
    final utc = _now().toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<Set<String>> _loadUploadedHashes() async {
    final raw = await _settings.readSetting(_uploadedHashesKey);
    if (raw == null || raw.isEmpty) return <String>{};
    return (jsonDecode(raw) as List<dynamic>).cast<String>().toSet();
  }

  Future<void> _saveUploadedHashes(Set<String> hashes) async {
    final list = hashes.toList();
    if (list.length > 500) {
      list.removeRange(0, list.length - 500);
    }
    await _settings.writeSetting(_uploadedHashesKey, jsonEncode(list));
  }
}
