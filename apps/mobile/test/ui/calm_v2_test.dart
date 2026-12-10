import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/router/app_router.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

Widget _wrapCalm(Widget child) => MaterialApp(
  theme: CalmTheme.light(),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(body: child),
  ),
);

void main() {
  test('ReceiptTheme.light() preserves v1 and CalmTheme.light() activates v2', () {
    final v1 = ReceiptTheme.light();
    final v2 = CalmTheme.light();

    expect(
      v1.extension<AppDesignExtension>()?.version,
      AppDesignVersion.receiptV1,
    );
    expect(
      v2.extension<AppDesignExtension>()?.version,
      AppDesignVersion.calmV2,
    );
    expect(v2.scaffoldBackgroundColor, CalmTokens.bg);
    expect(v2.colorScheme.primary, CalmTokens.primary);
  });

  testWidgets('Calm v2 renders rounded slip, floating nav with mic FAB, and pill stamp', (
    tester,
  ) async {
    var tappedTab = -1;
    await tester.pumpWidget(
      _wrapCalm(
        DeskBackground(
          child: Column(
            children: [
              const ReceiptSlip(child: Text('کارت آرام')),
              const ReceiptStamp(text: 'حدس هوشمند'),
              const ReceiptProgressBar(fraction: (3, 4), label: 'بودجه'),
              ReceiptTapeNav(
                currentIndex: 0,
                onTap: (i) => tappedTab = i,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(ClipPath), findsNothing);
    expect(find.byKey(const ValueKey('calm-nav-mic-fab')), findsOneWidget);
    expect(find.byKey(const ValueKey('receipt-tab-dashboard')), findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('receipt-tab-ledger')));
    expect(tappedTab, 1);

    final coloredBox = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(DeskBackground),
        matching: find.byType(ColoredBox),
      ).first,
    );
    expect(coloredBox.color, CalmTokens.bg);
  });

  testWidgets('SmartFinanceApp renders Calm v2 shell when designVersion is calmV2 without breaking v1', (
    tester,
  ) async {
    final router = buildAppRouter(initialLocation: '/dashboard');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: SmartFinanceApp(
          router: router,
          designVersion: AppDesignVersion.calmV2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('calm-nav-mic-fab')), findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);
  });
}
