import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/features/privacy/domain/skeleton_candidate.dart';

void main() {
  group('SkeletonCandidateDetector (N-11)', () {
    late AppDatabase db;
    late SettingsRepository settings;
    late SkeletonCandidateStore store;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      settings = SettingsRepository(db);
      store = SkeletonCandidateStore(settings);
    });

    tearDown(() => db.close());

    test('detects bank-like SMS from unknown sender and strips all PII', () async {
      final candidate = SkeletonCandidateDetector.detect(
        senderId: '983000999',
        body: 'برداشت مبلغ 250,000 ریال از کارت 6037991122334455 در تاریخ 1404/09/25 ساعت 14:30',
        bundleVersion: 1,
      );

      expect(candidate, isNotNull);
      expect(candidate!.bankId, 'unknown');
      expect(candidate.skeletonText, isNot(contains('250,000')));
      expect(candidate.skeletonText, isNot(contains('6037991122334455')));
      expect(candidate.skeletonText, isNot(matches(RegExp(r'\d'))));

      await store.enqueue(candidate);
      final pending = await store.pending();
      expect(pending, hasLength(1));
      expect(pending.first.skeletonHash, candidate.skeletonHash);
    });

    test('ignores OTP, promo, and non-bank SMS', () {
      expect(
        SkeletonCandidateDetector.detect(
          senderId: '983000999',
          body: 'کد ورود شما: 482910 مبلغ 1000 ریال',
          bundleVersion: 1,
        ),
        isNull,
      );
      expect(
        SkeletonCandidateDetector.detect(
          senderId: '983000999',
          body: 'تبلیغ جشنواره خرید با جایزه 1000000 ریال',
          bundleVersion: 1,
        ),
        isNull,
      );
      expect(
        SkeletonCandidateDetector.detect(
          senderId: '989121234567',
          body: 'سلام خوبی؟ فردا ساعت ۱۰ میبینمت',
          bundleVersion: 1,
        ),
        isNull,
      );
    });

    test('drops bank-like SMS from personal mobile phone senders (INV-2)', () {
      const bankLikeBody =
          'واریز مبلغ 500,000 ریال به حساب شما در تاریخ 1404/09/25 انجام شد';
      for (final personalSender in const [
        '+989123456789',
        '09123456789',
        '989123456789',
        '۰۹۱۲۳۴۵۶۷۸۹',
      ]) {
        expect(
          SkeletonCandidateDetector.detect(
            senderId: personalSender,
            body: bankLikeBody,
            bundleVersion: 1,
          ),
          isNull,
          reason: 'personal sender $personalSender must never be queued',
        );
      }
    });
  });
}
