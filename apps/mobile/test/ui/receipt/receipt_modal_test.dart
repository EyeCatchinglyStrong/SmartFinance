import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

import '../../helpers/golden.dart';

void main() {
  group('ModalBottomSheetPage', () {
    testWidgets('propagates typed String result and returns null on cancel', (
      tester,
    ) async {
      String? lastResult = 'initial';

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ReceiptButton(
                  key: const ValueKey('open-sheet'),
                  label: 'باز کردن',
                  onPressed: () async {
                    lastResult = await context.push<String>('/pick');
                  },
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/pick',
            pageBuilder: (context, state) => ModalBottomSheetPage<String>(
              key: state.pageKey,
              builder: (sheetContext) => ReceiptSheet(
                title: 'انتخاب دسته‌بندی',
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReceiptButton(
                      key: const ValueKey('select-food'),
                      label: 'خوراک و سوپرمارکت',
                      onPressed: () => Navigator.of(sheetContext).pop('food'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();

      // Open and select typed value.
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();

      expect(find.text('انتخاب دسته‌بندی'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('select-food')));
      await tester.pumpAndSettle();
      expect(lastResult, 'food');

      // Re-open and dismiss via barrier tap -> null.
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();
      expect(find.text('انتخاب دسته‌بندی'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(lastResult, isNull);

      // Re-open and close via ReceiptSheet close button -> null.
      lastResult = 'stale';
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('بستن'));
      await tester.pumpAndSettle();
      expect(lastResult, isNull);
    });

    testWidgets(
      'uses localized barrier label, traps focus traversal, and restores opener focus',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Column(
                  children: [
                    ReceiptButton(
                      key: const ValueKey('opener-btn'),
                      label: 'دکمه بازکننده',
                      onPressed: () => context.push<String>('/sheet'),
                    ),
                    ReceiptButton(
                      key: const ValueKey('bg-other-btn'),
                      label: 'دکمه پس‌زمینه',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            GoRoute(
              path: '/sheet',
              pageBuilder: (context, state) => ModalBottomSheetPage<String>(
                key: state.pageKey,
                builder: (sheetContext) => ReceiptSheet(
                  title: 'برگه تست',
                  body: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ReceiptButton(
                        key: const ValueKey('sheet-action-1'),
                        label: 'گزینه اول',
                        onPressed: () {},
                      ),
                      const SizedBox(height: 8),
                      ReceiptButton(
                        key: const ValueKey('sheet-action-2'),
                        label: 'گزینه دوم',
                        onPressed: () => Navigator.of(sheetContext).pop('ok'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_routerApp(router));
        await tester.pumpAndSettle();

        // Focus opener via keyboard Tab and open with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final initialFocused = FocusManager.instance.primaryFocus;
        expect(initialFocused, isNotNull);
        expect(initialFocused!.context, isNotNull);
        expect(
          find.ancestor(
            of: find.byElementPredicate(
              (el) => el == initialFocused.context,
            ),
            matching: find.byKey(const ValueKey('opener-btn')),
          ),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        // Barrier uses localized Persian label.
        final barrierFinder = find.byWidgetPredicate(
          (w) => w is ModalBarrier && w.semanticsLabel == 'بستن',
        );
        expect(barrierFinder, findsWidgets);

        // Tab traversal stays trapped inside the sheet (never visits bg-other-btn).
        for (var i = 0; i < 8; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final current = FocusManager.instance.primaryFocus;
          expect(current, isNotNull);
          final inBgOther = find.ancestor(
            of: find.byElementPredicate((el) => el == current!.context),
            matching: find.byKey(const ValueKey('bg-other-btn')),
          );
          expect(inBgOther, findsNothing);
        }

        // Close sheet and verify opener focus is restored.
        await tester.tap(find.byKey(const ValueKey('sheet-action-2')));
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus, equals(initialFocused));
      },
    );

    testWidgets(
      'dismisses via system Back button with null and restores opener focus',
      (tester) async {
        String? lastResult = 'initial';

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: ReceiptButton(
                    key: const ValueKey('back-opener-sheet'),
                    label: 'باز کردن برگه',
                    onPressed: () async {
                      lastResult = await context.push<String>('/sheet-back');
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/sheet-back',
              pageBuilder: (context, state) => ModalBottomSheetPage<String>(
                key: state.pageKey,
                builder: (sheetContext) => const ReceiptSheet(
                  title: 'برگه بازگشت',
                  body: Text('محتوای برگه'),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_routerApp(router));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final openerNode = FocusManager.instance.primaryFocus;
        expect(openerNode, isNotNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('برگه بازگشت'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('برگه بازگشت'), findsNothing);
        expect(lastResult, isNull);
        expect(FocusManager.instance.primaryFocus, equals(openerNode));
      },
    );
  });

  group('DialogPage', () {
    testWidgets(
      'propagates bool confirmation, returns null on dismiss, traps traversal, and restores opener focus',
      (tester) async {
        bool? confirmed;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Column(
                  children: [
                    ReceiptButton(
                      key: const ValueKey('open-dialog'),
                      label: 'حذف تراکنش',
                      onPressed: () async {
                        confirmed = await context.push<bool>('/delete');
                      },
                    ),
                    ReceiptButton(
                      key: const ValueKey('bg-btn'),
                      label: 'پس‌زمینه',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            GoRoute(
              path: '/delete',
              pageBuilder: (context, state) => DialogPage<bool>(
                key: state.pageKey,
                builder: (dialogContext) => ConfirmDialog(
                  title: 'آیا از حذف این تراکنش اطمینان دارید؟',
                  body: 'حذف این تراکنش روی گزارش ماهانه تأثیر می‌گذارد.',
                  destructive: true,
                  confirmLabel: 'بله، حذف شود',
                  onConfirm: () => Navigator.of(dialogContext).pop(true),
                  cancelLabel: 'انصراف',
                  onCancel: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_routerApp(router));
        await tester.pumpAndSettle();

        // Focus opener via Tab and activate via Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final openerNode = FocusManager.instance.primaryFocus;
        expect(openerNode, isNotNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(
          find.text('آیا از حذف این تراکنش اطمینان دارید؟'),
          findsOneWidget,
        );

        // Localized barrier label.
        expect(
          find.byWidgetPredicate(
            (w) => w is ModalBarrier && w.semanticsLabel == 'بستن',
          ),
          findsWidgets,
        );

        // Tab traversal stays inside the dialog.
        for (var i = 0; i < 6; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final current = FocusManager.instance.primaryFocus;
          expect(current, isNotNull);
          final inBg = find.ancestor(
            of: find.byElementPredicate((el) => el == current!.context),
            matching: find.byKey(const ValueKey('bg-btn')),
          );
          expect(inBg, findsNothing);
        }

        // Cancel -> null and opener focus restored.
        await tester.tap(find.text('انصراف'));
        await tester.pumpAndSettle();
        expect(confirmed, isNull);
        expect(FocusManager.instance.primaryFocus, equals(openerNode));

        // Confirm -> true and opener focus restored.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        await tester.tap(find.text('بله، حذف شود'));
        await tester.pumpAndSettle();
        expect(confirmed, isTrue);
        expect(FocusManager.instance.primaryFocus, equals(openerNode));

        // Barrier dismiss -> null.
        confirmed = true;
        await tester.tap(find.byKey(const ValueKey('open-dialog')));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(confirmed, isNull);
      },
    );

    testWidgets(
      'dismisses via system Back button with null and restores opener focus',
      (tester) async {
        bool? confirmed = true;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: ReceiptButton(
                    key: const ValueKey('back-opener-dialog'),
                    label: 'باز کردن گفتگو',
                    onPressed: () async {
                      confirmed = await context.push<bool>('/dialog-back');
                    },
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/dialog-back',
              pageBuilder: (context, state) => DialogPage<bool>(
                key: state.pageKey,
                builder: (dialogContext) => ConfirmDialog(
                  title: 'گفتگوی بازگشت',
                  body: 'آیا ادامه می‌دهید؟',
                  confirmLabel: 'تأیید',
                  onConfirm: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_routerApp(router));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final openerNode = FocusManager.instance.primaryFocus;
        expect(openerNode, isNotNull);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('گفتگوی بازگشت'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('گفتگوی بازگشت'), findsNothing);
        expect(confirmed, isNull);
        expect(FocusManager.instance.primaryFocus, equals(openerNode));
      },
    );
  });

  group('ReceiptSheet', () {
    testWidgets(
      'bounds height to 90%, has no drag handle or rounded corners, keeps footer reachable at 390x844 1.3x inset 56, and preserves background scroll',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        final bgScrollController = ScrollController();
        addTearDown(bgScrollController.dispose);

        var footerTaps = 0;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: ListView.builder(
                  controller: bgScrollController,
                  itemCount: 40,
                  itemBuilder: (context, index) => ListTile(
                    title: Text('ردیف پس‌زمینه $index'),
                    onTap: index == 10
                        ? () => context.push<void>('/long-sheet')
                        : null,
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/long-sheet',
              pageBuilder: (context, state) => ModalBottomSheetPage<void>(
                key: state.pageKey,
                builder: (sheetContext) => ReceiptSheet(
                  title: 'برگه بلند انتخاب دسته‌بندی',
                  subtitle: 'یک گزینه را انتخاب و در پایین تأیید کنید',
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 30; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: ReceiptTokens.ink),
                            ),
                            child: Text('آیتم دسته‌بندی شماره $i'),
                          ),
                        ),
                    ],
                  ),
                  footer: ReceiptButton(
                    key: const ValueKey('sticky-footer-btn'),
                    label: 'تأیید نهایی',
                    size: ReceiptButtonSize.bar,
                    onPressed: () {
                      footerTaps++;
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.3),
              padding: EdgeInsets.only(bottom: 56),
              viewPadding: EdgeInsets.only(bottom: 56),
            ),
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              locale: const Locale('fa'),
              supportedLocales: const [Locale('fa'), Locale('en')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: ReceiptTheme.light(),
              builder: (context, child) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  textScaler: TextScaler.linear(1.3),
                  padding: EdgeInsets.only(bottom: 56),
                  viewPadding: EdgeInsets.only(bottom: 56),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll background list first and remember scroll offset.
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        final savedBgOffset = bgScrollController.offset;
        expect(savedBgOffset, greaterThan(0));

        // Open sheet from item 10.
        await tester.tap(find.text('ردیف پس‌زمینه 10'));
        await tester.pumpAndSettle();

        // No drag handle anywhere.
        expect(find.byType(ReceiptSheet), findsOneWidget);
        final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
        expect(bottomSheet.showDragHandle, isFalse);

        // Max height <= 90% of 844.
        final sheetSize = tester.getSize(find.byType(ReceiptSheet));
        expect(sheetSize.height, lessThanOrEqualTo(844 * 0.9 + 0.01));

        // Footer is visible above the 56px bottom inset even before scrolling.
        final footerFinder = find.byKey(const ValueKey('sticky-footer-btn'));
        expect(footerFinder, findsOneWidget);
        expect(
          tester.getBottomRight(footerFinder).dy,
          lessThanOrEqualTo(844 - 56 + 0.01),
        );

        // Scroll sheet body all the way to the last item.
        final sheetScrollable = find.descendant(
          of: find.byType(ReceiptSheet),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('آیتم دسته‌بندی شماره 29'),
          250,
          scrollable: sheetScrollable,
        );
        await tester.pumpAndSettle();

        // Footer remains visible, reachable above bottom inset 56, and tappable.
        expect(find.text('آیتم دسته‌بندی شماره 29'), findsOneWidget);
        expect(footerFinder, findsOneWidget);
        final footerRect = tester.getRect(footerFinder);
        expect(footerRect.bottom, lessThanOrEqualTo(844 - 56 + 0.01));
        expect(footerRect.top, greaterThanOrEqualTo(0));

        // Background list kept its exact scroll position.
        expect(bgScrollController.offset, equals(savedBgOffset));

        // Tap footer to close and verify background scroll is still intact.
        await tester.tap(footerFinder);
        await tester.pumpAndSettle();
        expect(footerTaps, 1);
        expect(bgScrollController.offset, equals(savedBgOffset));
      },
    );

    testWidgets('respects viewInsets bottom 56 (keyboard inset) at 390x844 1.3x', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      var confirmed = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ReceiptTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(1.3),
              viewInsets: EdgeInsets.only(bottom: 56),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: ReceiptSheet(
                    title: 'برگه با کیبورد باز',
                    body: Column(
                      children: [
                        for (var i = 0; i < 25; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text('ردیف $i'),
                          ),
                      ],
                    ),
                    footer: ReceiptButton(
                      key: const ValueKey('keyboard-footer-btn'),
                      label: 'ثبت',
                      onPressed: () => confirmed = true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sheetSurface = find
          .descendant(
            of: find.byType(ReceiptSheet),
            matching: find.byType(Material),
          )
          .first;
      final sheetSize = tester.getSize(sheetSurface);
      expect(sheetSize.height, lessThanOrEqualTo((844 - 56) * 0.9 + 0.01));

      final footerRect = tester.getRect(
        find.byKey(const ValueKey('keyboard-footer-btn')),
      );
      expect(footerRect.bottom, lessThanOrEqualTo(844 - 56 + 0.01));

      await tester.tap(find.byKey(const ValueKey('keyboard-footer-btn')));
      expect(confirmed, isTrue);
    });
  });

  group('ConfirmDialog', () {
    testWidgets('renders summary LeaderRows, default and destructive actions', (
      tester,
    ) async {
      var confirmed = 0;
      var cancelled = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            body: ConfirmDialog(
              title: 'حذف تراکنش',
              body: 'آیا مطمئن هستید؟',
              destructive: true,
              summaryRows: const [
                LeaderRow(label: Text('عنوان'), value: Text('اسنپ‌فود')),
                LeaderRow(label: Text('مبلغ'), value: Text('۲۸۴,۰۰۰- ریال')),
              ],
              confirmLabel: 'بله، حذف شود',
              onConfirm: () => confirmed++,
              cancelLabel: 'انصراف',
              onCancel: () => cancelled++,
            ),
          ),
        ),
      );

      expect(find.text('حذف تراکنش'), findsOneWidget);
      expect(find.text('آیا مطمئن هستید؟'), findsOneWidget);
      expect(find.text('اسنپ‌فود'), findsOneWidget);
      expect(find.text('۲۸۴,۰۰۰- ریال'), findsOneWidget);

      final confirmButton = tester.widget<ReceiptButton>(
        find.widgetWithText(ReceiptButton, 'بله، حذف شود'),
      );
      expect(confirmButton.variant, ReceiptButtonVariant.destructive);

      final cancelButton = tester.widget<ReceiptButton>(
        find.widgetWithText(ReceiptButton, 'انصراف'),
      );
      expect(cancelButton.variant, ReceiptButtonVariant.secondary);

      await tester.tap(find.text('بله، حذف شود'));
      await tester.tap(find.text('انصراف'));
      expect(confirmed, 1);
      expect(cancelled, 1);
    });
  });

  group('ReceiptTopBar', () {
    testWidgets('renders title, subtitle, leading, and >=48dp actions', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var backTaps = 0;
      var bellTaps = 0;

      await tester.pumpWidget(
        receiptGoldenHome(
          home: Scaffold(
            appBar: ReceiptTopBar(
              title: 'حسابچی',
              subtitle: 'مدیریت مالی شخصی و امن',
              leading: ReceiptIconButton(
                icon: Icons.menu,
                semanticLabel: 'منو',
                onPressed: () => backTaps++,
              ),
              actions: [
                ReceiptIconButton(
                  icon: Icons.notifications_outlined,
                  semanticLabel: 'اعلان‌ها',
                  onPressed: () => bellTaps++,
                ),
              ],
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('حسابچی'), findsOneWidget);
      expect(find.text('مدیریت مالی شخصی و امن'), findsOneWidget);

      final menuSize = tester.getSize(find.byTooltip('منو'));
      final bellSize = tester.getSize(find.byTooltip('اعلان‌ها'));
      expect(menuSize.width, greaterThanOrEqualTo(48));
      expect(menuSize.height, greaterThanOrEqualTo(48));
      expect(bellSize.width, greaterThanOrEqualTo(48));
      expect(bellSize.height, greaterThanOrEqualTo(48));

      await tester.tap(find.byTooltip('منو'));
      await tester.tap(find.byTooltip('اعلان‌ها'));
      expect(backTaps, 1);
      expect(bellTaps, 1);
      semantics.dispose();
    });

    testWidgets('handles long title and multiple controls at 1.3x scale without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(1.3),
          ),
          child: receiptGoldenHome(
            home: Scaffold(
              appBar: ReceiptTopBar(
                title: 'عنوان بسیار طولانی برای بررسی سرریز افقی در نوار بالایی',
                subtitle: 'زیرعنوان توضیحی بلند در مقیاس متن ۱.۳ برابر',
                leading: ReceiptIconButton(
                  icon: Icons.arrow_back,
                  semanticLabel: 'بازگشت',
                  onPressed: _noop,
                ),
                actions: [
                  ReceiptIconButton(
                    icon: Icons.lock_outline,
                    semanticLabel: 'قفل امن',
                    onPressed: _noop,
                  ),
                  ReceiptIconButton(
                    icon: Icons.notifications_outlined,
                    semanticLabel: 'اعلان‌ها',
                    onPressed: _noop,
                  ),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'paints paper background across top safe-area inset on desk Scaffold',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 24),
            ),
            child: receiptGoldenHome(
              home: const Scaffold(
                backgroundColor: ReceiptTokens.desk,
                appBar: ReceiptTopBar(title: 'دفتر'),
                body: SizedBox.shrink(),
              ),
            ),
          ),
        );

        final paperBackdrop = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(ReceiptTopBar),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(paperBackdrop.color, ReceiptTokens.paper);
        expect(
          find.ancestor(
            of: find.descendant(
              of: find.byType(ReceiptTopBar),
              matching: find.byType(SafeArea),
            ),
            matching: find.byWidget(paperBackdrop),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders lock, currency toggle, and notification with CountBadge at >=48dp targets on 390x844 1.3x inset phone',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.reset);

        final semantics = tester.ensureSemantics();

        var leadingTaps = 0;
        var lockTaps = 0;
        var currencyTaps = 0;
        var notificationTaps = 0;

        await tester.pumpWidget(
          receiptGoldenHome(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                textScaler: TextScaler.linear(1.3),
                padding: EdgeInsets.only(top: 24, bottom: 56),
                viewPadding: EdgeInsets.only(top: 24, bottom: 56),
              ),
              child: Scaffold(
                appBar: ReceiptTopBar(
                  title: 'حسابچی',
                  subtitle: 'کیف پول شخصی',
                  leading: ReceiptIconButton(
                    icon: Icons.menu,
                    semanticLabel: 'منو',
                    onPressed: () => leadingTaps++,
                  ),
                  actions: [
                    ReceiptIconButton(
                      icon: Icons.lock_outline,
                      semanticLabel: 'قفل امن',
                      onPressed: () => lockTaps++,
                    ),
                    ReceiptIconButton(
                      icon: Icons.currency_exchange,
                      semanticLabel: 'تغییر واحد پول',
                      onPressed: () => currencyTaps++,
                    ),
                    ReceiptIconButton(
                      icon: Icons.notifications_outlined,
                      semanticLabel: 'اعلان‌ها',
                      badge: const CountBadge(count: 3),
                      onPressed: () => notificationTaps++,
                    ),
                  ],
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('حسابچی'), findsOneWidget);
        expect(find.text('کیف پول شخصی'), findsOneWidget);
        expect(find.text('۳'), findsOneWidget);
        expect(
          tester.widget<CountBadge>(find.byType(CountBadge)).count,
          3,
        );

        for (final label in const [
          'منو',
          'قفل امن',
          'تغییر واحد پول',
          'اعلان‌ها',
        ]) {
          expect(find.bySemanticsLabel(label), findsOneWidget);
          final size = tester.getSize(find.byTooltip(label));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }

        await tester.tap(find.byTooltip('منو'));
        await tester.tap(find.byTooltip('قفل امن'));
        await tester.tap(find.byTooltip('تغییر واحد پول'));
        await tester.tap(find.byTooltip('اعلان‌ها'));

        expect(leadingTaps, 1);
        expect(lockTaps, 1);
        expect(currencyTaps, 1);
        expect(notificationTaps, 1);
        semantics.dispose();
      },
    );
  });

  group('Calm v2 containers', () {
    testWidgets('ReceiptSheet uses CalmTokens card, radiusSheet, drag handle, and line dividers', (
      tester,
    ) async {
      await tester.pumpWidget(
        _calmHome(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ReceiptSheet(
                title: 'عنوان برگه آرام',
                subtitle: 'زیرعنوان برگه آرام',
                body: const Text('متن بدنه'),
                footer: ReceiptButton(
                  label: 'تأیید',
                  onPressed: _noop,
                ),
              ),
            ),
          ),
        ),
      );

      final sheetMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(ReceiptSheet),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(sheetMaterial.color, CalmTokens.card);
      expect(
        sheetMaterial.shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(CalmTokens.radiusSheet),
          ),
        ),
      );

      // Drag handle present in v2.
      final handleFinder = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color == CalmTokens.switchOff &&
            (w.decoration! as BoxDecoration).borderRadius ==
                BorderRadius.circular(CalmTokens.radiusPill),
      );
      expect(handleFinder, findsOneWidget);

      // Header & footer surfaces and dividers use CalmTokens.card & CalmTokens.line.
      final headerContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('عنوان برگه آرام'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        headerContainer.decoration,
        const BoxDecoration(
          color: CalmTokens.card,
          border: Border(
            bottom: BorderSide(color: CalmTokens.line, width: 1),
          ),
        ),
      );

      final titleText = tester.widget<Text>(find.text('عنوان برگه آرام'));
      expect(titleText.style?.color, CalmTokens.ink);
      final subtitleText = tester.widget<Text>(find.text('زیرعنوان برگه آرام'));
      expect(subtitleText.style?.color, CalmTokens.muted);

      final footerContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.widgetWithText(ReceiptButton, 'تأیید'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        footerContainer.decoration,
        const BoxDecoration(
          color: CalmTokens.card,
          border: Border(
            top: BorderSide(color: CalmTokens.line, width: 1),
          ),
        ),
      );
    });

    testWidgets('ConfirmDialog uses CalmTokens radiusDialog, red warning icon, muted body, and bg summary box', (
      tester,
    ) async {
      await tester.pumpWidget(
        _calmHome(
          home: Scaffold(
            body: ConfirmDialog(
              title: 'حذف مورد',
              body: 'توضیحات گفتگو',
              destructive: true,
              summaryRows: const [
                LeaderRow(label: Text('عنوان'), value: Text('خرید')),
              ],
              confirmLabel: 'حذف',
              onConfirm: _noop,
            ),
          ),
        ),
      );

      final dialog = tester.widget<Dialog>(find.byType(Dialog));
      expect(dialog.backgroundColor, CalmTokens.card);
      expect(
        dialog.shape,
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusDialog),
        ),
      );

      final warningIcon = tester.widget<Icon>(
        find.byIcon(Icons.warning_amber_rounded),
      );
      expect(warningIcon.color, CalmTokens.red);

      final bodyText = tester.widget<Text>(find.text('توضیحات گفتگو'));
      expect(bodyText.style?.color, CalmTokens.muted);

      final summaryContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(LeaderRow),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        summaryContainer.decoration,
        BoxDecoration(
          color: CalmTokens.bg,
          borderRadius: BorderRadius.circular(CalmTokens.radiusRow),
        ),
      );
    });

    testWidgets('ReceiptTopBar uses CalmTokens bg and muted subtitle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _calmHome(
          home: const Scaffold(
            appBar: ReceiptTopBar(
              title: 'نوار آرام',
              subtitle: 'زیرعنوان آرام',
            ),
            body: SizedBox.shrink(),
          ),
        ),
      );

      final backdrop = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(ReceiptTopBar),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(backdrop.color, CalmTokens.bg);

      final titleText = tester.widget<Text>(find.text('نوار آرام'));
      expect(titleText.style?.color, CalmTokens.ink);

      final subtitleText = tester.widget<Text>(find.text('زیرعنوان آرام'));
      expect(subtitleText.style?.color, CalmTokens.muted);
    });
  });

  group('ReceiptSheet & ConfirmDialog edge cases', () {
    testWidgets('short ReceiptSheet shrink-wraps below 90% height and keeps 0px corners', (
      tester,
    ) async {
      await tester.pumpWidget(
        receiptGoldenHome(
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ReceiptSheet(
                title: 'برگه کوتاه',
                body: Text('محتوای کوتاه بدون پاورقی'),
              ),
            ),
          ),
        ),
      );

      final sheetMaterial = tester.widget<Material>(
        find.descendant(
          of: find.byType(ReceiptSheet),
          matching: find.byType(Material),
        ).first,
      );
      expect(
        sheetMaterial.shape,
        const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      );
      final sheetSize = tester.getSize(find.byType(ReceiptSheet));
      expect(sheetSize.height, lessThan(300));
    });

    testWidgets('ConfirmDialog renders custom summary slot and default primary variant', (
      tester,
    ) async {
      await tester.pumpWidget(
        receiptGoldenHome(
          home: const Scaffold(
            body: ConfirmDialog(
              title: 'تأیید انتقال',
              body: 'جزئیات تراکنش پیش از ثبت نهایی',
              summary: Text('خلاصه سفارشی'),
              confirmLabel: 'تأیید',
              onConfirm: _noop,
            ),
          ),
        ),
      );

      expect(find.text('خلاصه سفارشی'), findsOneWidget);
      final confirmButton = tester.widget<ReceiptButton>(
        find.widgetWithText(ReceiptButton, 'تأیید'),
      );
      expect(confirmButton.variant, ReceiptButtonVariant.primary);
    });
  });

  group('Goldens', () {
    receiptGoldenTest(
      description: 'receipt sheet short without footer',
      fileName: 'receipt_sheet_short',
      builder: _receiptSheetShortGolden,
    );

    receiptGoldenTest(
      description: 'receipt sheet scrolling with sticky footer',
      fileName: 'receipt_sheet_scrolling',
      builder: _receiptSheetScrollingGolden,
    );

    receiptGoldenTest(
      description: 'confirm dialog default and destructive variants',
      fileName: 'receipt_confirm_dialog',
      builder: _confirmDialogGolden,
    );

    receiptGoldenTest(
      description: 'receipt top bar title only and with actions',
      fileName: 'receipt_top_bar',
      builder: _receiptTopBarGolden,
    );
  });
}

Widget _calmHome({required Widget home}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: const Locale('fa'),
  supportedLocales: const [Locale('fa'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: CalmTheme.light(),
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  home: home,
);

Widget _routerApp(GoRouter router) => MaterialApp.router(
  debugShowCheckedModeBanner: false,
  locale: const Locale('fa'),
  supportedLocales: const [Locale('fa'), Locale('en')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: ReceiptTheme.light(),
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  routerConfig: router,
);

Widget _receiptSheetShortGolden() => receiptGoldenApp(
  body: const SafeArea(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: ReceiptSheet(
        title: 'راهنمای دسترسی پیامک',
        subtitle: 'پردازش صددرصد آفلاین روی گوشی شما',
        onClose: _noop,
        body: Text(
          'متن خام پیامک‌های بانکی هرگز از گوشی خارج نمی‌شود و تنها الگوی دسته‌بندی‌شده ذخیره می‌گردد.',
        ),
      ),
    ),
  ),
);

Widget _receiptSheetScrollingGolden() => receiptGoldenApp(
  body: SafeArea(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: ReceiptSheet(
        title: 'انتخاب دسته‌بندی تراکنش',
        subtitle: 'یک دسته را برای ثبت انتخاب کنید',
        onClose: _noop,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: 'مخارج مصرفی و روزمره'),
            const SizedBox(height: 8),
            CheckRow(
              label: 'خوراک و سوپرمارکت',
              value: true,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'کافه و رستوران',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'حمل‌ونقل و تاکسی',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 12),
            const ReceiptDivider(style: ReceiptDividerStyle.dashed),
            const SizedBox(height: 12),
            const SectionHeader(title: 'امور منزل و قبوض'),
            const SizedBox(height: 8),
            CheckRow(
              label: 'قبوض و اینترنت',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'اجاره و شارژ ساختمان',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'پزشکی، دارو و درمان',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'پوشاک و خرید شخصی',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'آموزش و کتاب',
              value: false,
              onChanged: (_) {},
            ),
            const SizedBox(height: 6),
            CheckRow(
              label: 'سایر هزینه‌ها',
              value: false,
              onChanged: (_) {},
            ),
          ],
        ),
        footer: ReceiptButton(
          label: 'تأیید و ثبت دسته‌بندی',
          size: ReceiptButtonSize.bar,
          icon: Icons.check,
          onPressed: _noop,
        ),
      ),
    ),
  ),
);

Widget _confirmDialogGolden() => receiptGoldenApp(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConfirmDialog(
            title: 'تأیید ثبت تراکنش',
            body: 'پس از تأیید، تراکنش در دفتر کل ذخیره می‌شود.',
            summaryRows: const [
              LeaderRow(label: Text('پذیرنده'), value: Text('شهروند')),
              LeaderRow(label: Text('مبلغ'), value: Text('۱۵۰,۰۰۰ ریال')),
            ],
            confirmLabel: 'تأیید و ثبت',
            onConfirm: _noop,
            cancelLabel: 'انصراف',
            onCancel: _noop,
          ),
          const SizedBox(height: 16),
          ConfirmDialog(
            title: 'آیا از حذف این تراکنش اطمینان دارید؟',
            body: 'حذف این تراکنش روی گزارش ماهانه و مانده کارت تأثیر می‌گذارد.',
            destructive: true,
            confirmIcon: Icons.delete_outline,
            summaryRows: const [
              LeaderRow(
                label: Text('عنوان تراکنش'),
                value: Text('اسنپ‌فود'),
              ),
              LeaderRow(
                label: Text('مبلغ کسرشده'),
                value: Text('۲۸۴,۰۰۰- ریال'),
              ),
            ],
            confirmLabel: 'بله، تراکنش حذف شود',
            onConfirm: _noop,
            cancelLabel: 'انصراف و حفظ تراکنش',
            onCancel: _noop,
          ),
        ],
      ),
    ),
  ),
);

Widget _receiptTopBarGolden() => receiptGoldenApp(
  body: SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ReceiptTopBar(title: 'دفتر تراکنش‌ها'),
        const SizedBox(height: 24),
        ReceiptTopBar(
          title: 'حسابچی',
          subtitle: 'مدیریت مالی شخصی و امن',
          leading: ReceiptIconButton(
            icon: Icons.menu,
            semanticLabel: 'منو',
            onPressed: _noop,
          ),
          actions: [
            ReceiptIconButton(
              icon: Icons.lock_outline,
              semanticLabel: 'قفل امن',
              onPressed: _noop,
            ),
            ReceiptIconButton(
              icon: Icons.notifications_outlined,
              semanticLabel: 'اعلان‌ها',
              onPressed: _noop,
            ),
          ],
        ),
      ],
    ),
  ),
);

void _noop() {}
