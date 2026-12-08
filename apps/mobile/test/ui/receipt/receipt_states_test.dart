import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  group('SkeletonRow & SkeletonSlip', () {
    testWidgets(
      '1.2s pulse changes emphasis 600ms apart without layout movement and shares one ticker',
      (tester) async {
        const boundaryKey = ValueKey('skeleton-boundary');

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(420, 844),
              disableAnimations: false,
            ),
            child: receiptGoldenHome(
              home: const Scaffold(
                backgroundColor: ReceiptTokens.desk,
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: RepaintBoundary(
                    key: boundaryKey,
                    child: SkeletonSlip(),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('در حال بارگذاری داده‌های مالی...'), findsOneWidget);
        expect(find.text('رسید دریافت خودکار پیامک‌ها'), findsOneWidget);
        expect(find.byType(SkeletonRow), findsNWidgets(4));

        // Verify SkeletonSlip drives all rows with a single shared Ticker.
        final slipElement = tester.element(find.byType(SkeletonSlip));
        var tickerCount = 0;
        void countTickers(Element element) {
          if (element is StatefulElement && element.state is TickerProvider) {
            tickerCount++;
          }
          element.visitChildren(countTickers);
        }

        slipElement.visitChildren(countTickers);
        expect(
          tickerCount,
          1,
          reason: 'SkeletonSlip should share one pulse Ticker across all rows',
        );

        final rowFinders = List.generate(
          4,
          (i) => find.byType(SkeletonRow).at(i),
        );
        final slipRect0 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects0 = rowFinders.map(tester.getRect).toList();
        final frame0 = await _captureRgba(tester, boundaryKey);

        // Advance 600ms (half of 1.2s cycle): emphasis must change, layout must not.
        await tester.pump(const Duration(milliseconds: 600));
        final slipRect600 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects600 = rowFinders.map(tester.getRect).toList();
        final frame600 = await _captureRgba(tester, boundaryKey);

        expect(slipRect600, equals(slipRect0));
        for (var i = 0; i < rowRects0.length; i++) {
          expect(rowRects600[i], equals(rowRects0[i]));
        }
        expect(
          _bytesDiffer(frame0, frame600),
          isTrue,
          reason: '600ms into 1.2s pulse must paint a different emphasis alpha',
        );

        // Advance another 600ms (1.2s full cycle): layout unchanged, returns to t=0 emphasis.
        await tester.pump(const Duration(milliseconds: 600));
        final slipRect1200 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects1200 = rowFinders.map(tester.getRect).toList();
        final frame1200 = await _captureRgba(tester, boundaryKey);

        expect(slipRect1200, equals(slipRect0));
        for (var i = 0; i < rowRects0.length; i++) {
          expect(rowRects1200[i], equals(rowRects0[i]));
        }
        expect(
          _bytesDiffer(frame0, frame1200),
          isFalse,
          reason: '1.2s cycle should return to initial phase at 1200ms',
        );
      },
    );

    testWidgets(
      'MediaQuery.disableAnimations freezes bounds and painted pixels across 600ms pumps',
      (tester) async {
        const boundaryKey = ValueKey('skeleton-disabled-boundary');

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(420, 844),
              disableAnimations: true,
            ),
            child: receiptGoldenHome(
              home: const Scaffold(
                backgroundColor: ReceiptTokens.desk,
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: RepaintBoundary(
                    key: boundaryKey,
                    child: SkeletonSlip(),
                  ),
                ),
              ),
            ),
          ),
        );

        final rowFinders = List.generate(
          4,
          (i) => find.byType(SkeletonRow).at(i),
        );
        final slipRect0 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects0 = rowFinders.map(tester.getRect).toList();
        final frame0 = await _captureRgba(tester, boundaryKey);

        await tester.pump(const Duration(milliseconds: 600));
        final slipRect600 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects600 = rowFinders.map(tester.getRect).toList();
        final frame600 = await _captureRgba(tester, boundaryKey);

        await tester.pump(const Duration(milliseconds: 600));
        final slipRect1200 = tester.getRect(find.byType(SkeletonSlip));
        final rowRects1200 = rowFinders.map(tester.getRect).toList();
        final frame1200 = await _captureRgba(tester, boundaryKey);

        expect(slipRect600, equals(slipRect0));
        expect(slipRect1200, equals(slipRect0));
        for (var i = 0; i < rowRects0.length; i++) {
          expect(rowRects600[i], equals(rowRects0[i]));
          expect(rowRects1200[i], equals(rowRects0[i]));
        }
        expect(_bytesDiffer(frame0, frame600), isFalse);
        expect(_bytesDiffer(frame0, frame1200), isFalse);
      },
    );

    testWidgets('standalone SkeletonRow renders cleanly without SkeletonSlip', (
      tester,
    ) async {
      await tester.pumpWidget(
        receiptGoldenHome(
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: SkeletonRow(titleWidth: 120, subtitleWidth: 72),
            ),
          ),
        ),
      );
      expect(find.byType(SkeletonRow), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'SkeletonSlip omits rows frame when rowCount is 0 and avoids duplicate header semantics',
      (tester) async {
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(420, 844),
              disableAnimations: true,
            ),
            child: receiptGoldenHome(
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: SkeletonSlip(rowCount: 0),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(SkeletonRow), findsNothing);
        expect(
          find.bySemanticsLabel('در حال بارگذاری داده‌های مالی...'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );
  });

  group('EmptySlip', () {
    testWidgets(
      'dashboard renders approved copy and fires add & permission callbacks',
      (tester) async {
        var addTaps = 0;
        var permissionTaps = 0;

        await tester.pumpWidget(
          receiptGoldenHome(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: EmptySlip.dashboard(
                  onAddTransaction: () => addTaps++,
                  onGrantPermission: () => permissionTaps++,
                ),
              ),
            ),
          ),
        );

        expect(find.text('در انتظار اولین پیامک بانکی'), findsOneWidget);
        expect(
          find.text(
            'به محض دریافت پیامک تراکنش، محاسبات مالی و دسته‌بندی به صورت کاملاً محلی روی همین گوشی انجام می‌شود.',
          ),
          findsOneWidget,
        );
        expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);
        expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsOneWidget);

        await tester.tap(find.text('ثبت دستی اولین تراکنش'));
        await tester.tap(find.text('بررسی و اعطای دسترسی به پیامک‌ها'));
        expect(addTaps, 1);
        expect(permissionTaps, 1);
      },
    );

    testWidgets('dashboard omits permission action when callback is null', (
      tester,
    ) async {
      var addTaps = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: EmptySlip.dashboard(
                onAddTransaction: () => addTaps++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('ثبت دستی اولین تراکنش'), findsOneWidget);
      expect(find.text('بررسی و اعطای دسترسی به پیامک‌ها'), findsNothing);
      await tester.tap(find.text('ثبت دستی اولین تراکنش'));
      expect(addTaps, 1);
    });

    testWidgets('ledger, review, cards, and crypto render approved copy & CTAs', (
      tester,
    ) async {
      var clearFilters = 0;
      var addCard = 0;
      var addAddress = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EmptySlip.ledger(onClearFilters: () => clearFilters++),
                  const SizedBox(height: 12),
                  const EmptySlip.review(),
                  const SizedBox(height: 12),
                  EmptySlip.cards(onAddCard: () => addCard++),
                  const SizedBox(height: 12),
                  EmptySlip.crypto(onAddAddress: () => addAddress++),
                ],
              ),
            ),
          ),
        ),
      );

      // Ledger
      expect(find.text('هیچ تراکنشی مطابق فیلتر یافت نشد'), findsOneWidget);
      expect(
        find.text(
          'بازه تاریخی یا دسته‌بندی انتخاب‌شده فاقد تراکنش ثبت‌شده است.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('حذف فیلترها و مشاهده همه'));
      await tester.tap(find.text('حذف فیلترها و مشاهده همه'));
      expect(clearFilters, 1);

      // Review
      expect(find.text('صف بازبینی هوش مصنوعی'), findsOneWidget);
      expect(find.text('✓ صف بررسی خالی است'), findsOneWidget);
      expect(
        find.text(
          'تمام پیش‌بینی‌های دسته‌بندی با اطمینان بالا ثبت شده‌اند و هیچ تراکنش مشکوکی برای بررسی دستی وجود ندارد.',
        ),
        findsOneWidget,
      );

      // Cards
      expect(find.text('هنوز کارت بانکی ثبت نشده است'), findsOneWidget);
      expect(find.text('••••'), findsOneWidget);
      await tester.ensureVisible(find.text('+ افزودن کارت بانکی جدید'));
      await tester.tap(find.text('+ افزودن کارت بانکی جدید'));
      expect(addCard, 1);

      // Crypto
      expect(find.text('کیف‌پولی به سبد اضافه نشده است'), findsOneWidget);
      expect(
        find.text('آدرس عمومی بلاک‌چین را وارد کنید؛ هیچ کلید خصوصی ذخیره نمی‌شود.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('+ افزودن آدرس عمومی رمزارز'));
      await tester.tap(find.text('+ افزودن آدرس عمومی رمزارز'));
      expect(addAddress, 1);
    });
  });

  group('InlineErrorBanner', () {
    testWidgets('uses red ink and triggers retry callback exactly once', (
      tester,
    ) async {
      var retryCount = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: InlineErrorBanner(
                message: 'ارتباط با پایگاه داده محلی دچار وقفه شد.',
                retry: () => retryCount++,
              ),
            ),
          ),
        ),
      );

      expect(
        find.text('ارتباط با پایگاه داده محلی دچار وقفه شد.'),
        findsOneWidget,
      );
      expect(find.text('تلاش مجدد'), findsOneWidget);

      final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(icon.color, ReceiptTokens.red);

      final retryTarget = find.ancestor(
        of: find.text('تلاش مجدد'),
        matching: find.byType(InkWell),
      );
      expect(
        tester.getSize(retryTarget).height,
        greaterThanOrEqualTo(44),
      );

      await tester.tap(find.text('تلاش مجدد'));
      expect(retryCount, 1);
    });

    testWidgets('hides retry button when retry callback is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        receiptGoldenHome(
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: InlineErrorBanner(
                message: 'خطا در خواندن اطلاعات.',
              ),
            ),
          ),
        ),
      );

      expect(find.text('خطا در خواندن اطلاعات.'), findsOneWidget);
      expect(find.text('تلاش مجدد'), findsNothing);
    });
  });

  group('ReceiptSnackbar', () {
    testWidgets('returns action when undo button is tapped', (tester) async {
      ReceiptSnackbarResult? result;
      var undoCallbacks = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ReceiptButton(
                  label: 'نمایش اعلان',
                  onPressed: () async {
                    result = await ReceiptSnackbar.show(
                      context,
                      message: 'تراکنش اسنپ‌فود به سطل زباله منتقل شد.',
                      actionLabel: 'بازگردانی',
                      variant: ReceiptSnackbarVariant.undo,
                      onAction: () => undoCallbacks++,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('نمایش اعلان'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('تراکنش اسنپ‌فود به سطل زباله منتقل شد.'),
        findsOneWidget,
      );
      expect(find.text('بازگردانی'), findsOneWidget);

      await tester.tap(find.text('بازگردانی'));
      await tester.pumpAndSettle();

      expect(result, ReceiptSnackbarResult.action);
      expect(undoCallbacks, 1);
    });

    testWidgets(
      'rapid double-tap on snackbar action invokes onAction only once',
      (tester) async {
        ReceiptSnackbarResult? result;
        var undoCallbacks = 0;

        await tester.pumpWidget(
          receiptGoldenHome(
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ReceiptButton(
                    label: 'نمایش اعلان',
                    onPressed: () async {
                      result = await ReceiptSnackbar.show(
                        context,
                        message: 'تراکنش اسنپ‌فود به سطل زباله منتقل شد.',
                        actionLabel: 'بازگردانی',
                        variant: ReceiptSnackbarVariant.undo,
                        onAction: () => undoCallbacks++,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('نمایش اعلان'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // First tap starts dismiss animation; pump 50ms so button is still mounted.
        await tester.tap(find.text('بازگردانی'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('بازگردانی'), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(result, ReceiptSnackbarResult.action);
        expect(undoCallbacks, 1);
      },
    );

    testWidgets('returns dismissed when hidden via ScaffoldMessenger', (
      tester,
    ) async {
      ReceiptSnackbarResult? result;
      late BuildContext scaffoldContext;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                scaffoldContext = context;
                return Center(
                  child: ReceiptButton(
                    label: 'نمایش اعلان',
                    onPressed: () async {
                      result = await ReceiptSnackbar.show(
                        context,
                        message: 'تراکنش حذف شد.',
                        actionLabel: 'بازگردانی',
                        variant: ReceiptSnackbarVariant.undo,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('نمایش اعلان'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      ScaffoldMessenger.of(scaffoldContext).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      expect(result, ReceiptSnackbarResult.dismissed);
    });

    testWidgets('returns timedOut when snackbar expires without tap', (
      tester,
    ) async {
      ReceiptSnackbarResult? result;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ReceiptButton(
                  label: 'نمایش اعلان',
                  onPressed: () async {
                    result = await ReceiptSnackbar.show(
                      context,
                      message: 'تنظیمات با موفقیت ذخیره شد.',
                      actionLabel: 'بازگردانی',
                      duration: const Duration(seconds: 2),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('نمایش اعلان'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(result, ReceiptSnackbarResult.timedOut);
    });

    testWidgets('returns dismissed when swiped away', (tester) async {
      ReceiptSnackbarResult? result;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ReceiptButton(
                  label: 'نمایش اعلان',
                  onPressed: () async {
                    result = await ReceiptSnackbar.show(
                      context,
                      message: 'تراکنش حذف شد.',
                      actionLabel: 'بازگردانی',
                      variant: ReceiptSnackbarVariant.undo,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('نمایش اعلان'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.drag(find.byType(ReceiptSnackbar), const Offset(0, 200));
      await tester.pumpAndSettle();

      expect(result, ReceiptSnackbarResult.dismissed);
    });
  });

  group('StaleBanner', () {
    testWidgets(
      'formats relative stale time using fixed clock and invokes onRetry',
      (tester) async {
        final fixedNow = DateTime.utc(2026, 12, 7, 10, 0);
        final fifteenMinsAgo = fixedNow.subtract(const Duration(minutes: 15));
        var retries = 0;

        await tester.pumpWidget(
          receiptGoldenHome(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: StaleBanner(
                  since: fifteenMinsAgo,
                  clock: () => fixedNow,
                  onRetry: () => retries++,
                ),
              ),
            ),
          ),
        );

        expect(find.text('بروزرسانی قیمت‌ها: ۱۵ دقیقه پیش'), findsOneWidget);
        expect(find.text('تازه‌سازی'), findsOneWidget);

        await tester.tap(find.text('تازه‌سازی'));
        expect(retries, 1);
      },
    );

    testWidgets('updates relative formatting for hours and seconds via clock', (
      tester,
    ) async {
      final fixedNow = DateTime.utc(2026, 12, 7, 10, 0);

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: Column(
              children: [
                StaleBanner(
                  since: fixedNow.subtract(const Duration(seconds: 20)),
                  clock: () => fixedNow,
                  onRetry: _noop,
                ),
                StaleBanner(
                  since: fixedNow.subtract(const Duration(hours: 2)),
                  clock: () => fixedNow,
                  onRetry: _noop,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('بروزرسانی قیمت‌ها: هم‌اکنون'), findsOneWidget);
      expect(find.text('بروزرسانی قیمت‌ها: ۲ ساعت پیش'), findsOneWidget);
    });
  });

  group('Goldens', () {
    receiptGoldenTest(
      description: 'c02 loading skeleton slip at deterministic initial phase',
      fileName: 'receipt_skeleton_c02',
      settle: false,
      builder: _skeletonGolden,
    );

    receiptGoldenTest(
      description: 'c03 empty dashboard with and without permission action',
      fileName: 'receipt_empty_dashboard',
      builder: _emptyDashboardGolden,
    );

    receiptGoldenTest(
      description: 'c03 empty ledger and review variants',
      fileName: 'receipt_empty_ledger_review',
      builder: _emptyLedgerReviewGolden,
    );

    receiptGoldenTest(
      description: 'c03 empty cards and crypto variants',
      fileName: 'receipt_empty_cards_crypto',
      builder: _emptyCardsCryptoGolden,
    );

    receiptGoldenTest(
      description: 'c04 inline error, snackbar variants, and s08 stale banner',
      fileName: 'receipt_feedback_banners',
      builder: _feedbackBannersGolden,
    );
  });
}

Future<Uint8List> _captureRgba(
  WidgetTester tester,
  Key boundaryKey,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(boundaryKey),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

bool _bytesDiffer(Uint8List a, Uint8List b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}

void _noop() {}

Widget _skeletonGolden() => receiptGoldenApp(
  body: const SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: SkeletonSlip(),
    ),
  ),
);

Widget _emptyDashboardGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          EmptySlip.dashboard(
            onAddTransaction: _noop,
            onGrantPermission: _noop,
          ),
          SizedBox(height: 16),
          EmptySlip.dashboard(
            onAddTransaction: _noop,
          ),
        ],
      ),
    ),
  ),
);

Widget _emptyLedgerReviewGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          EmptySlip.ledger(onClearFilters: _noop),
          SizedBox(height: 16),
          EmptySlip.review(),
        ],
      ),
    ),
  ),
);

Widget _emptyCardsCryptoGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          EmptySlip.cards(onAddCard: _noop),
          SizedBox(height: 16),
          EmptySlip.crypto(onAddAddress: _noop),
        ],
      ),
    ),
  ),
);

Widget _feedbackBannersGolden() {
  final fixedNow = DateTime.utc(2026, 12, 7, 10, 0);
  return receiptGoldenApp(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const InlineErrorBanner(
              title: 'خطا در بارگذاری تراکنش‌ها',
              message: 'ارتباط با پایگاه داده محلی دچار وقفه شد.',
              retry: _noop,
            ),
            const SizedBox(height: 12),
            const InlineErrorBanner(
              message: 'بروزرسانی با خطا مواجه شد.',
            ),
            const SizedBox(height: 12),
            ReceiptSlip(
              edge: ReceiptEdge.bottom,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StaleBanner(
                    since: fixedNow.subtract(const Duration(minutes: 15)),
                    clock: () => fixedNow,
                    onRetry: _noop,
                  ),
                  const SizedBox(height: 8),
                  StaleBanner(
                    since: fixedNow.subtract(const Duration(seconds: 30)),
                    clock: () => fixedNow,
                    onRetry: _noop,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const ReceiptSnackbar(
              message: 'تراکنش اسنپ‌فود به سطل زباله منتقل شد.',
              actionLabel: 'بازگردانی',
              variant: ReceiptSnackbarVariant.undo,
              onAction: _noop,
            ),
            const SizedBox(height: 8),
            const ReceiptSnackbar(
              message: 'خطا در دریافت نرخ رمزارز — اتصال اینترنت برقرار نیست.',
              actionLabel: 'تلاش مجدد',
              variant: ReceiptSnackbarVariant.error,
              onAction: _noop,
            ),
            const SizedBox(height: 8),
            const ReceiptSnackbar(
              message: 'تنظیمات قفل برنامه با موفقیت ذخیره شد.',
              badgeLabel: 'تأیید شد',
              variant: ReceiptSnackbarVariant.success,
            ),
          ],
        ),
      ),
    ),
  );
}
