import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('renders dayHeader, time, dateTime, and relative modes with clock', (
    tester,
  ) async {
    final nowUtc = DateTime.utc(2025, 3, 20, 20, 30); // 1404-01-01 00:00 Tehran
    final beforeNowruz = nowUtc.subtract(const Duration(seconds: 1));
    final tenMinsAgo = DateTime.utc(2025, 3, 20, 20, 20);
    final twoHoursLaterNow = DateTime.utc(2025, 3, 20, 22, 30); // 02:00 Tehran
    final olderUtc = DateTime.utc(2025, 3, 18, 8, 0); // Tue 28 Esfand 1403 11:30

    DateTime clock() => nowUtc;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                JalaliDateText(
                  key: const ValueKey('nowruz-today'),
                  utc: nowUtc,
                  format: JalaliDateFormat.dayHeader,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('before-nowruz-header'),
                  utc: beforeNowruz,
                  format: JalaliDateFormat.dayHeader,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('older-header'),
                  utc: olderUtc,
                  format: JalaliDateFormat.dayHeader,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('time-only'),
                  utc: DateTime.utc(2025, 3, 20, 6, 45),
                  format: JalaliDateFormat.time,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('datetime-older'),
                  utc: olderUtc,
                  format: JalaliDateFormat.dateTime,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('relative-mins'),
                  utc: tenMinsAgo,
                  format: JalaliDateFormat.relative,
                  clock: clock,
                ),
                JalaliDateText(
                  key: const ValueKey('relative-hours'),
                  utc: nowUtc,
                  format: JalaliDateFormat.relative,
                  clock: () => twoHoursLaterNow,
                ),
                JalaliDateText(
                  key: const ValueKey('relative-older'),
                  utc: olderUtc,
                  format: JalaliDateFormat.relative,
                  clock: clock,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('nowruz-today')),
        matching: find.text('امروز - ۱ فروردین'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('before-nowruz-header')),
        matching: find.text('دیروز - ۳۰ اسفند'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('older-header')),
        matching: find.text('سه‌شنبه ۲۸ اسفند'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('time-only')),
        matching: find.text('۱۰:۱۵'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('datetime-older')),
        matching: find.text('۲۸ اسفند ۱۴۰۳، ۱۱:۳۰'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('relative-mins')),
        matching: find.text('۱۰ دقیقه پیش'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('relative-hours')),
        matching: find.text('۲ ساعت پیش'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('relative-older')),
        matching: find.text('۲۸ اسفند ۱۴۰۳، ۱۱:۳۰'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('older row and relative text expose full date label in semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    final nowUtc = DateTime.utc(2025, 3, 20, 20, 30);
    final olderUtc = DateTime.utc(2025, 3, 18, 8, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                JalaliDateText(
                  key: const ValueKey('older-day-header'),
                  utc: olderUtc,
                  format: JalaliDateFormat.dayHeader,
                  clock: () => nowUtc,
                ),
                JalaliDateText(
                  key: const ValueKey('older-relative'),
                  utc: olderUtc,
                  format: JalaliDateFormat.relative,
                  clock: () => nowUtc,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byKey(const ValueKey('older-day-header'))).label,
      'سه‌شنبه ۲۸ اسفند ۱۴۰۳',
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('older-relative'))).label,
      '۲۸ اسفند ۱۴۰۳، ۱۱:۳۰',
    );
    semantics.dispose();
  });
}
