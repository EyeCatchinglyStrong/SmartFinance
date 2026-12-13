/// Cadence of a detected recurring payment series (012 T014).
enum RecurringCadence {
  weekly,
  monthly,
  yearly,
}

/// Minimal transaction input for recurring payment detection (INV-7: int minor units).
class RecurringSample {
  const RecurringSample({
    required this.merchantKey,
    required this.amountMinor,
    required this.occurredAtUtc,
  });

  final String merchantKey;
  final int amountMinor;
  final DateTime occurredAtUtc;
}

/// A detected recurring payment candidate.
class DetectedRecurringSeries {
  const DetectedRecurringSeries({
    required this.merchantKey,
    required this.cadence,
    required this.medianAmountMinor,
    required this.occurrenceCount,
    required this.lastOccurredAtUtc,
    required this.nextExpectedAtUtc,
  });

  final String merchantKey;
  final RecurringCadence cadence;
  final int medianAmountMinor;
  final int occurrenceCount;
  final DateTime lastOccurredAtUtc;
  final DateTime nextExpectedAtUtc;
}

/// Detects weekly, monthly, and yearly recurring payments from transaction history (012 T014).
///
/// Rules:
/// - Groups by normalized `merchantKey`; requires at least [minOccurrences] (default 3).
/// - Rejects amount outliers whose deviation from the median exceeds [maxAmountDeviationBp]
///   (default 1500 bp = 15%, computed with pure integer arithmetic).
/// - Matches median day intervals within cadence tolerances:
///   - weekly: 7 ± 2 days
///   - monthly: 28..32 days (covers Jalali 29/30/31-day months + weekend jitter)
///   - yearly: 365 ± 7 days
/// - Dismissed series (`dismissedCounts[merchantKey]`) are only re-suggested once at least
///   3 new occurrences have arrived since dismissal.
class RecurringDetector {
  const RecurringDetector._();

  static const int minOccurrences = 3;
  static const int maxAmountDeviationBp = 1500; // 15%

  static List<DetectedRecurringSeries> detect(
    List<RecurringSample> samples, {
    Map<String, int> dismissedCounts = const {},
  }) {
    final byMerchant = <String, List<RecurringSample>>{};
    for (final s in samples) {
      final key = s.merchantKey.trim().toLowerCase();
      if (key.isEmpty || s.amountMinor <= 0) continue;
      byMerchant.putIfAbsent(key, () => []).add(s);
    }

    final results = <DetectedRecurringSeries>[];
    for (final entry in byMerchant.entries) {
      final key = entry.key;
      final list = List<RecurringSample>.from(entry.value)
        ..sort((a, b) => a.occurredAtUtc.compareTo(b.occurredAtUtc));

      if (list.length < minOccurrences) continue;

      final dismissedAt = dismissedCounts[key];
      if (dismissedAt != null && list.length < dismissedAt + minOccurrences) {
        continue;
      }

      final medianAmount = _medianInt(list.map((e) => e.amountMinor).toList());
      final inliers = list.where((e) => _withinDeviation(e.amountMinor, medianAmount)).toList();
      if (inliers.length < minOccurrences) continue;

      final gaps = <int>[];
      for (var i = 1; i < inliers.length; i++) {
        gaps.add(inliers[i].occurredAtUtc.difference(inliers[i - 1].occurredAtUtc).inDays);
      }

      final cadence = _matchCadence(gaps);
      if (cadence == null) continue;

      final lastAt = inliers.last.occurredAtUtc;
      final stepDays = switch (cadence) {
        RecurringCadence.weekly => 7,
        RecurringCadence.monthly => 30,
        RecurringCadence.yearly => 365,
      };

      results.add(
        DetectedRecurringSeries(
          merchantKey: key,
          cadence: cadence,
          medianAmountMinor: medianAmount,
          occurrenceCount: inliers.length,
          lastOccurredAtUtc: lastAt,
          nextExpectedAtUtc: lastAt.add(Duration(days: stepDays)),
        ),
      );
    }

    results.sort((a, b) => a.merchantKey.compareTo(b.merchantKey));
    return results;
  }

  static bool _withinDeviation(int amount, int median) {
    if (median <= 0) return false;
    final diff = (BigInt.from(amount) - BigInt.from(median)).abs();
    final bp = (diff * BigInt.from(10000)) ~/ BigInt.from(median);
    return bp <= BigInt.from(maxAmountDeviationBp);
  }

  static RecurringCadence? _matchCadence(List<int> gaps) {
    if (gaps.isEmpty) return null;
    if (gaps.every((d) => d >= 5 && d <= 9)) return RecurringCadence.weekly;
    if (gaps.every((d) => d >= 27 && d <= 33)) return RecurringCadence.monthly;
    if (gaps.every((d) => d >= 358 && d <= 372)) return RecurringCadence.yearly;
    return null;
  }

  static int _medianInt(List<int> values) {
    final sorted = List<int>.from(values)..sort();
    return sorted[sorted.length ~/ 2];
  }
}
