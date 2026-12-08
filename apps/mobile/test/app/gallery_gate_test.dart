import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/dev/gallery/receipt_gallery_page.dart';
import 'package:smartfinance/dev/gallery/receipt_gallery_scenarios.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

const bool kGalleryEnabled = bool.fromEnvironment('SF_GALLERY');

void main() {
  test(
    'gallery route is gated by SF_GALLERY (${kGalleryEnabled ? 'enabled' : 'disabled'})',
    () {
      final router = buildAppRouter();
      addTearDown(router.dispose);

      if (kGalleryEnabled) {
        expect(router.namedLocation('gallery'), '/_gallery');
        expect(
          router.configuration.findMatch(Uri.parse('/_gallery')).matches,
          isNotEmpty,
        );
      } else {
        expect(() => router.namedLocation('gallery'), throwsA(isA<Error>()));
        expect(
          router.configuration.findMatch(Uri.parse('/_gallery')).matches,
          isEmpty,
        );
      }
    },
  );

  if (!kGalleryEnabled) {
    testWidgets(
      '/_gallery does not mount ReceiptGalleryPage when SF_GALLERY is omitted',
      (tester) async {
        final router = buildAppRouter(initialLocation: '/_gallery');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(child: SmartFinanceApp(router: router)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ReceiptGalleryPage), findsNothing);
      },
    );
    return;
  }

  Future<void> selectGroup(
    WidgetTester tester,
    ReceiptGalleryGroup group, {
    bool settle = true,
  }) async {
    final chip = find.byKey(ValueKey('gallery-group-${group.name}'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder previewScrollable() => find
      .descendant(
        of: find.byKey(const ValueKey('gallery-preview-list')),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> scrollToWidget(
    WidgetTester tester,
    Finder finder, {
    bool settle = true,
  }) async {
    for (var i = 0; i < 15; i++) {
      if (finder.evaluate().isNotEmpty) {
        final renderObj = tester.renderObject(finder.first);
        if (renderObj is RenderBox && renderObj.hasSize) {
          final center = tester.getCenter(finder.first);
          if (center.dy >= 0 && center.dy <= 820) {
            return;
          }
        }
      }
      await tester.drag(previewScrollable(), const Offset(0, -280));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
  }

  group('ReceiptGalleryPage (SF_GALLERY=true)', () {
    testWidgets(
      'renders /_gallery and isolates scale and currency controls to preview',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            currencySettingsProvider.overrideWithValue(
              MemoryCurrencySettings(CurrencyMode.rial),
            ),
          ],
        );
        addTearDown(container.dispose);

        final router = buildAppRouter(initialLocation: '/_gallery');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ReceiptGalleryPage), findsOneWidget);
        expect(find.byKey(const ValueKey('gallery-controls')), findsOneWidget);
        expect(find.byKey(const ValueKey('gallery-preview')), findsOneWidget);

        // Controls chrome stays at 1.0x; preview starts at 1.0x.
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byKey(const ValueKey('gallery-controls'))),
          ).scale(10),
          10.0,
        );
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byKey(const ValueKey('gallery-preview'))),
          ).scale(10),
          10.0,
        );

        // Toggle preview text scale to 1.3x: only preview subtree rescales.
        await tester.tap(find.text('۱.۳×'));
        await tester.pumpAndSettle();

        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byKey(const ValueKey('gallery-controls'))),
          ).scale(10),
          10.0,
        );
        expect(
          MediaQuery.textScalerOf(
            tester.element(find.byKey(const ValueKey('gallery-preview'))),
          ),
          const TextScaler.linear(1.3),
        );

        // Select Text group so AmountText is directly mounted and visible.
        await selectGroup(tester, ReceiptGalleryGroup.text);

        expect(find.byType(AmountText), findsWidgets);
        expect(find.textContaining('۲۸۴,۰۰۰- ریال'), findsWidgets);
        expect(container.read(currencyModeProvider), CurrencyMode.rial);

        // Toggle currency mode to Toman: preview updates, outer provider stays Rial.
        await tester.tap(find.text('تومان'));
        await tester.pumpAndSettle();

        expect(find.textContaining('۲۸,۴۰۰- تومان'), findsWidgets);
        expect(container.read(currencyModeProvider), CurrencyMode.rial);
      },
    );

    testWidgets(
      'orders groups by contract §1 and reaches all Stage A/B sections',
      (tester) async {
        expect(ReceiptGalleryGroup.values, const [
          ReceiptGalleryGroup.surface,
          ReceiptGalleryGroup.text,
          ReceiptGalleryGroup.action,
          ReceiptGalleryGroup.input,
          ReceiptGalleryGroup.data,
          ReceiptGalleryGroup.container,
          ReceiptGalleryGroup.state,
        ]);

        await tester.binding.setSurfaceSize(const Size(420, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final router = buildAppRouter(initialLocation: '/_gallery');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Surface
        await selectGroup(tester, ReceiptGalleryGroup.surface);
        expect(find.byType(ReceiptSlip), findsWidgets);
        expect(find.byType(SectionHeader), findsWidgets);
        await scrollToWidget(tester, find.byType(ReceiptDivider));
        expect(find.byType(ReceiptDivider), findsWidgets);

        // 2. Text
        await selectGroup(tester, ReceiptGalleryGroup.text);
        expect(find.byType(AmountText), findsWidgets);
        expect(find.byType(LeaderRow), findsWidgets);
        await scrollToWidget(tester, find.byType(JalaliDateText));
        expect(find.byType(JalaliDateText), findsWidgets);

        // 3. Action
        await selectGroup(tester, ReceiptGalleryGroup.action, settle: false);
        expect(find.byType(ReceiptButton), findsWidgets);
        await scrollToWidget(tester, find.byType(ReceiptChip), settle: false);
        expect(find.byType(ReceiptChip), findsWidgets);
        await scrollToWidget(tester, find.byType(CheckRow), settle: false);
        expect(find.byType(CheckRow), findsWidgets);

        // 4. Input
        await selectGroup(tester, ReceiptGalleryGroup.input);
        expect(find.byType(ReceiptTextField), findsWidgets);
        await scrollToWidget(tester, find.byType(AmountField));
        expect(find.byType(AmountField), findsWidgets);
        await scrollToWidget(tester, find.byType(JalaliDateTimeField));
        expect(find.byType(JalaliDateTimeField), findsOneWidget);

        // 5. Data
        await selectGroup(tester, ReceiptGalleryGroup.data);
        expect(find.byType(LedgerRow), findsWidgets);
        await scrollToWidget(tester, find.byType(ReviewCard));
        expect(find.byType(ReviewCard), findsWidgets);
        await scrollToWidget(tester, find.byType(BankCardSlip));
        expect(find.byType(BankCardSlip), findsWidgets);
        await scrollToWidget(tester, find.byType(ReceiptProgressBar));
        expect(find.byType(ReceiptProgressBar), findsWidgets);
        await scrollToWidget(tester, find.byType(DonutChart));
        expect(find.byType(DonutChart), findsWidgets);
        await scrollToWidget(tester, find.textContaining('004/T018'));
        expect(find.textContaining('004/T018'), findsWidgets);

        // 6. Container
        await selectGroup(tester, ReceiptGalleryGroup.container);
        expect(find.byType(ReceiptTopBar), findsWidgets);
        expect(find.byType(ReceiptTapeNav), findsWidgets);
        await scrollToWidget(
          tester,
          find.byKey(const ValueKey('gallery-open-sheet')),
        );
        expect(find.byKey(const ValueKey('gallery-open-sheet')), findsOneWidget);
        expect(find.byKey(const ValueKey('gallery-open-dialog')), findsOneWidget);

        // 7. State (c02, c03, c04, StaleBanner)
        await selectGroup(tester, ReceiptGalleryGroup.state, settle: false);
        expect(find.byType(SkeletonSlip), findsOneWidget);
        expect(find.byType(SkeletonRow), findsWidgets);
        await scrollToWidget(tester, find.byType(EmptySlip), settle: false);
        expect(find.byType(EmptySlip), findsWidgets);
        await scrollToWidget(
          tester,
          find.byType(InlineErrorBanner),
          settle: false,
        );
        expect(find.byType(InlineErrorBanner), findsWidgets);
        await scrollToWidget(tester, find.byType(StaleBanner), settle: false);
        expect(find.byType(StaleBanner), findsWidgets);
      },
    );

    testWidgets(
      'demonstrates c01 Jalali picker and c04 ReceiptSnackbar actions',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final router = buildAppRouter(initialLocation: '/_gallery');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currencySettingsProvider.overrideWithValue(
                MemoryCurrencySettings(CurrencyMode.rial),
              ),
            ],
            child: SmartFinanceApp(router: router),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger c01 showJalaliPicker explicit demo button from Input section.
        await selectGroup(tester, ReceiptGalleryGroup.input);
        final pickerButton = find.byKey(
          const ValueKey('gallery-open-jalali-picker'),
        );
        await scrollToWidget(tester, pickerButton);
        await tester.tap(pickerButton);
        await tester.pumpAndSettle();

        expect(find.byType(JalaliPickerSheet), findsOneWidget);
        await tester.tap(find.text('تأیید و انتخاب'));
        await tester.pumpAndSettle();
        expect(find.byType(JalaliPickerSheet), findsNothing);

        // Trigger c04 ReceiptSnackbar explicit demo button from State section.
        await selectGroup(tester, ReceiptGalleryGroup.state, settle: false);
        final snackbarButton = find.byKey(
          const ValueKey('gallery-show-snackbar'),
        );
        await scrollToWidget(tester, snackbarButton, settle: false);
        await tester.tap(snackbarButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.byType(ReceiptSnackbar),
          ),
          findsOneWidget,
        );
        expect(
          find.text('تراکنش «کافه نادری» به زباله‌دان منتقل شد'),
          findsOneWidget,
        );
      },
    );
  });
}
