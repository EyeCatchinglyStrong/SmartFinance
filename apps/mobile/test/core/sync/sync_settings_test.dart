import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/sync/sync_scheduler.dart';
import 'package:smartfinance/core/sync/sync_status_provider.dart';
import 'package:smartfinance/features/sync/sync_settings_page.dart';
import 'package:smartfinance/features/sync/consent_sheet.dart';
import 'package:smartfinance/features/sync/restore_sheet.dart';
import 'package:smartfinance/features/sync/turn_off_sheet.dart';

class _PromptStatus extends SyncStatus {
  int enables = 0;
  @override
  Future<ReplicaInfo?> replica() async =>
      (count: 2, devices: 1, lastPush: null);
  @override
  Future<void> enable({required bool restore}) async {
    expect(restore, true);
    enables++;
  }
}

void main() {
  testWidgets('foreground debounce resets and stops on pause', (tester) async {
    var calls = 0;
    final scheduler = SyncScheduler(() async {
      calls++;
    });
    scheduler.changed();
    await tester.pump(const Duration(seconds: 29));
    scheduler.changed();
    await tester.pump(const Duration(seconds: 29));
    expect(calls, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1);
    scheduler.changed();
    scheduler.pause();
    await tester.pump(const Duration(seconds: 31));
    expect(calls, 1);
  });
  test('startup catch-up requires more than six hours', () {
    final now = DateTime.utc(2026);
    expect(SyncScheduler.due(now, null), isTrue);
    expect(
      SyncScheduler.due(now, now.subtract(const Duration(hours: 6))),
      isFalse,
    );
    expect(
      SyncScheduler.due(now, now.subtract(const Duration(hours: 7))),
      isTrue,
    );
  });
  Future<void> show(WidgetTester tester, Widget sheet) async {
    tester.view.physicalSize = const Size(420, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          scaffoldBackgroundColor: const Color(0xfff4f5fa),
          fontFamily: 'Vazirmatn',
        ),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: sheet),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('consent discloses readable fields and defaults to no opt-in', (
    tester,
  ) async {
    final loader = FontLoader('Vazirmatn');
    for (final weight in ['Regular', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Vazirmatn-$weight.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    await show(tester, const ConsentSheet());
    expect(find.textContaining('مبلغ، تاریخ'), findsOneWidget);
    expect(find.textContaining('متن خام پیامک'), findsOneWidget);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/c20_sync_consent.png'),
    );
  });
  testWidgets('restore displays server metadata and allows deferral', (
    tester,
  ) async {
    await show(
      tester,
      const RestoreSheet(count: 342, devices: 2, lastPush: null),
    );
    expect(find.textContaining('۳۴۲'), findsOneWidget);
    expect(find.text('بعداً'), findsOneWidget);
  });
  testWidgets(
    'stopping retains replica by default and purge needs explicit selection',
    (tester) async {
      await show(tester, const TurnOffSheet());
      expect(
        tester
            .widget<RadioListTile<bool>>(find.byType(RadioListTile<bool>).first)
            .value,
        false,
      );
      await tester.tap(find.text('توقف و حذف تمام ردیف‌های سرور'));
      await tester.pumpAndSettle();
      expect(find.text('توقف و حذف نسخه ابری'), findsOneWidget);
    },
  );

  testWidgets('deferring restore or dismissing consent never enables uploads', (
    tester,
  ) async {
    final status = _PromptStatus();
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => offerSync(context, status, fromSettings: false),
          child: const Text('open'),
        ),
      ),
    );
    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('open');
    await tap('بعداً');
    expect(status.enables, 0);
    await tap('open');
    await tap('بازیابی کامل روی این دستگاه');
    await tap('انصراف (داده‌ها فقط روی گوشی بمونن)');
    expect(status.enables, 0);
    await tap('open');
    await tap('بازیابی کامل روی این دستگاه');
    await tap('تأیید و فعال‌سازی همگام‌سازی');
    expect(status.enables, 1);
  });
}
