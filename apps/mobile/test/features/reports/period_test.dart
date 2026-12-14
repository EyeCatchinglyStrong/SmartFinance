import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/format/jalali.dart';
import 'package:smartfinance/features/reports/period.dart';

void main() {
  final now = jalaliToUtc(1405, 2, 10, hour: 12);

  group('ReportPeriod', () {
    final cases =
        <
          ({
            String name,
            ReportPeriodKind kind,
            DateTime anchor,
            DateTime start,
            DateTime end,
          })
        >[
          (
            name: 'week starts on Saturday',
            kind: ReportPeriodKind.week,
            anchor: jalaliToUtc(1404, 1, 2, hour: 12),
            start: jalaliToUtc(1404, 1, 2),
            end: jalaliToUtc(1404, 1, 9),
          ),
          (
            name: 'week crosses Nowruz',
            kind: ReportPeriodKind.week,
            anchor: jalaliToUtc(1404, 1, 1, hour: 12),
            start: jalaliToUtc(1403, 12, 25),
            end: jalaliToUtc(1404, 1, 2),
          ),
          (
            name: 'month 1',
            kind: ReportPeriodKind.month,
            anchor: jalaliToUtc(1404, 1, 15),
            start: jalaliToUtc(1404, 1, 1),
            end: jalaliToUtc(1404, 2, 1),
          ),
          (
            name: 'month 12 rolls to next year',
            kind: ReportPeriodKind.month,
            anchor: jalaliToUtc(1404, 12, 15),
            start: jalaliToUtc(1404, 12, 1),
            end: jalaliToUtc(1405, 1, 1),
          ),
          (
            name: 'month 12 includes leap Esfand day 30',
            kind: ReportPeriodKind.month,
            anchor: jalaliToUtc(1403, 12, 30, hour: 12),
            start: jalaliToUtc(1403, 12, 1),
            end: jalaliToUtc(1404, 1, 1),
          ),
          (
            name: 'season anchor in month 3 starts month 1',
            kind: ReportPeriodKind.season,
            anchor: jalaliToUtc(1404, 3, 31),
            start: jalaliToUtc(1404, 1, 1),
            end: jalaliToUtc(1404, 4, 1),
          ),
          (
            name: 'season anchor in month 4 starts month 4',
            kind: ReportPeriodKind.season,
            anchor: jalaliToUtc(1404, 4, 1),
            start: jalaliToUtc(1404, 4, 1),
            end: jalaliToUtc(1404, 7, 1),
          ),
          (
            name: 'year rolls at the Jalali year boundary',
            kind: ReportPeriodKind.year,
            anchor: jalaliToUtc(1404, 12, 29),
            start: jalaliToUtc(1404, 1, 1),
            end: jalaliToUtc(1405, 1, 1),
          ),
        ];

    for (final c in cases) {
      test(c.name, () {
        final period = ReportPeriod(kind: c.kind, anchor: c.anchor, now: now);
        expect(period.startUtc, c.start);
        expect(period.endUtcExclusive, c.end);
      });
    }

    test('Nowruz boundary is half-open and uses Tehran midnight', () {
      final period = ReportPeriod(
        kind: ReportPeriodKind.year,
        anchor: jalaliToUtc(1404, 1, 1),
        now: now,
      );
      expect(period.startUtc, DateTime.utc(2025, 3, 20, 20, 30));
      expect(period.startUtc, jalaliToUtc(1404, 1, 1));
      expect(period.endUtcExclusive, jalaliToUtc(1405, 1, 1));
      bool contains(DateTime instant) =>
          !instant.isBefore(period.startUtc) &&
          instant.isBefore(period.endUtcExclusive);
      expect(contains(period.startUtc), isTrue);
      expect(contains(period.endUtcExclusive), isFalse);
    });

    test('rejects an anchor on a future Tehran-local calendar date', () {
      final todayAfterMidnight = jalaliToUtc(1404, 1, 1, hour: 1);
      final futureLocalDate = jalaliToUtc(1404, 1, 2);
      expect(
        () => ReportPeriod(
          kind: ReportPeriodKind.week,
          anchor: futureLocalDate,
          now: todayAfterMidnight,
        ),
        throwsArgumentError,
      );
    });
  });
}
