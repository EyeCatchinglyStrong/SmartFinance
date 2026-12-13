import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/budget/domain/recurring_detector.dart';

void main() {
  group('RecurringDetector', () {
    test('detects weekly, monthly, and yearly series within jitter tolerance', () {
      final base = DateTime.utc(2025, 1, 1);
      final samples = [
        // Weekly with ±1 day jitter
        RecurringSample(merchantKey: 'gym', amountMinor: 500000, occurredAtUtc: base),
        RecurringSample(merchantKey: 'gym', amountMinor: 500000, occurredAtUtc: base.add(const Duration(days: 7))),
        RecurringSample(merchantKey: 'gym', amountMinor: 520000, occurredAtUtc: base.add(const Duration(days: 15))),
        // Monthly with Jalali 30/31 day cadence
        RecurringSample(merchantKey: 'filimo', amountMinor: 1950000, occurredAtUtc: base),
        RecurringSample(merchantKey: 'filimo', amountMinor: 1950000, occurredAtUtc: base.add(const Duration(days: 30))),
        RecurringSample(merchantKey: 'filimo', amountMinor: 2050000, occurredAtUtc: base.add(const Duration(days: 61))),
        // Yearly
        RecurringSample(merchantKey: 'domain', amountMinor: 8000000, occurredAtUtc: DateTime.utc(2023, 3, 21)),
        RecurringSample(merchantKey: 'domain', amountMinor: 8000000, occurredAtUtc: DateTime.utc(2024, 3, 20)),
        RecurringSample(merchantKey: 'domain', amountMinor: 8500000, occurredAtUtc: DateTime.utc(2025, 3, 21)),
      ];

      final detected = RecurringDetector.detect(samples);
      expect(detected.length, equals(3));

      final byKey = {for (final d in detected) d.merchantKey: d};
      expect(byKey['gym']!.cadence, equals(RecurringCadence.weekly));
      expect(byKey['filimo']!.cadence, equals(RecurringCadence.monthly));
      expect(byKey['domain']!.cadence, equals(RecurringCadence.yearly));
    });

    test('ignores fewer than 3 occurrences and amount outliers', () {
      final base = DateTime.utc(2025, 1, 1);
      final samples = [
        // Only 2 occurrences
        RecurringSample(merchantKey: 'short', amountMinor: 100000, occurredAtUtc: base),
        RecurringSample(merchantKey: 'short', amountMinor: 100000, occurredAtUtc: base.add(const Duration(days: 30))),
        // 3 occurrences but wildly varying amounts
        RecurringSample(merchantKey: 'noisy', amountMinor: 100000, occurredAtUtc: base),
        RecurringSample(merchantKey: 'noisy', amountMinor: 500000, occurredAtUtc: base.add(const Duration(days: 30))),
        RecurringSample(merchantKey: 'noisy', amountMinor: 1500000, occurredAtUtc: base.add(const Duration(days: 60))),
      ];

      expect(RecurringDetector.detect(samples), isEmpty);
    });

    test('suppresses dismissed series until 3 new occurrences arrive', () {
      final base = DateTime.utc(2025, 1, 1);
      List<RecurringSample> makeSamples(int count) => List.generate(
            count,
            (i) => RecurringSample(
              merchantKey: 'irancell',
              amountMinor: 1200000,
              occurredAtUtc: base.add(Duration(days: i * 30)),
            ),
          );

      // Dismissed at 3 occurrences -> suppressed at 3, 4, 5; re-suggested at 6.
      expect(RecurringDetector.detect(makeSamples(5), dismissedCounts: {'irancell': 3}), isEmpty);
      final resurfaced = RecurringDetector.detect(makeSamples(6), dismissedCounts: {'irancell': 3});
      expect(resurfaced.length, equals(1));
      expect(resurfaced.first.merchantKey, equals('irancell'));
    });
  });
}
