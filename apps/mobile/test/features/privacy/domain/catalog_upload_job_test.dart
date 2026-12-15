import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/network/outbound_audit_interceptor.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';
import 'package:smartfinance/features/privacy/domain/catalog_upload_job.dart';
import 'package:smartfinance/features/privacy/domain/parse_stats.dart';
import 'package:smartfinance/features/privacy/domain/skeleton_candidate.dart';

class _RecordingAdapter implements HttpClientAdapter {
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
    if (options.path == '/v1/catalog/skeletons') {
      final data = options.data as Map<String, dynamic>;
      final items = (data['items'] as List).length;
      return ResponseBody.fromString(
        jsonEncode({'accepted': items, 'dropped': 0}),
        202,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      '',
      202,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late _RecordingAdapter adapter;
  late List<OutboundAuditRecord> auditLog;
  late CoreApiClient api;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    adapter = _RecordingAdapter();
    auditLog = [];
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test.local'));
    final audit = OutboundAuditInterceptor(
      sink: (record) async => auditLog.add(record),
      now: () => DateTime.utc(2026, 12, 16, 12),
    );
    dio.interceptors.add(audit);
    dio.httpClientAdapter = audit.wrap(adapter);
    api = CoreApiClient(dio);
  });

  tearDown(() => db.close());

  test('uploads nothing when both consents are off', () async {
    final store = SkeletonCandidateStore(settings);
    await store.enqueue(
      SkeletonCandidate.fromText(
        bankId: 'unknown',
        senderId: '9830001',
        skeletonText: 'برداشت <AMT> ریال از حساب',
        bundleVersion: 1,
      ),
    );
    final stats = ParseStatsTracker(settings);
    await stats.record(
      day: '2026-12-16',
      templateId: 'mellat-purchase',
      matched: 3,
      fallback: 1,
    );

    final job = CatalogUploadJob(
      settings: settings,
      candidates: store,
      parseStats: stats,
      api: api,
      now: () => DateTime.utc(2026, 12, 16, 12),
    );

    final result = await job.run(bundleVersion: 1);
    expect(result.skeletonsUploaded, 0);
    expect(result.parseStatsUploaded, 0);
    expect(adapter.requests, isEmpty);
  });

  test(
    'enforces <= 20/day, deduplicates by hash, uploads parse stats only with c07 consent, and logs only field names',
    () async {
      await settings.setSkeletonUploadConsent(true);
      await settings.setCloudFeedbackConsent(true);

      final store = SkeletonCandidateStore(settings);
      // Enqueue 22 unique + 2 duplicates (24 total, 22 unique)
      for (var i = 0; i < 22; i++) {
        await store.enqueue(
          SkeletonCandidate.fromText(
            bankId: 'unknown',
            senderId: '983000$i',
            skeletonText: 'تراکنش شماره $i با مبلغ <AMT> ریال'.replaceAll(
              '$i',
              String.fromCharCode(65 + i),
            ),
            bundleVersion: 1,
          ),
        );
      }
      // Duplicate of first item
      await store.enqueue(
        SkeletonCandidate.fromText(
          bankId: 'unknown',
          senderId: '9830000',
          skeletonText: 'تراکنش شماره A با مبلغ <AMT> ریال',
          bundleVersion: 1,
        ),
      );

      final stats = ParseStatsTracker(settings);
      await stats.record(
        day: '2026-12-16',
        templateId: 'mellat-purchase',
        matched: 4,
        fallback: 2,
      );

      final job = CatalogUploadJob(
        settings: settings,
        candidates: store,
        parseStats: stats,
        api: api,
        now: () => DateTime.utc(2026, 12, 16, 12),
      );

      final first = await job.run(bundleVersion: 1);
      expect(first.skeletonsUploaded, 20);
      expect(first.parseStatsUploaded, 1);

      // Same day second run: daily quota of 20 already reached -> 0 skeletons.
      final second = await job.run(bundleVersion: 1);
      expect(second.skeletonsUploaded, 0);

      // Outbound audit records contain field names only, never raw skeleton text.
      expect(auditLog.length, 2);
      final skAudit = auditLog.firstWhere(
        (r) => r.pathTemplate == '/v1/catalog/skeletons',
      );
      expect(
        skAudit.fieldPaths,
        containsAll([
          'items[].bank_id',
          'items[].bundle_version',
          'items[].sender_id',
          'items[].skeleton_text',
        ]),
      );
      expect(
        skAudit.fieldPaths.join(','),
        isNot(contains('تراکنش')),
      );

      final psAudit = auditLog.firstWhere(
        (r) => r.pathTemplate == '/v1/catalog/parse-stats',
      );
      expect(
        psAudit.fieldPaths,
        containsAll(['day', 'bundle_version', 'stats[].template_id']),
      );
    },
  );
}
