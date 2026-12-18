import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/calm_theme.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/features/lock/app_lock_controller.dart';
import 'package:smartfinance/features/lock/lock_page.dart';
import 'package:smartfinance/features/lock/pin_hasher.dart';

void main() {
  testWidgets('LockPage shows error on wrong PIN and unlocks on right PIN', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 4, 12, 0, 0);
    final store = InMemoryAppLockStore();
    final ctrl = AppLockController(
      store: store,
      hasher: PinHasher(memoryKiB: 512, iterations: 1),
      now: () => now,
    );
    await ctrl.enableLock('1379');
    ctrl.onBackgrounded();
    now = now.add(const Duration(minutes: 2));
    ctrl.onResumed();

    var unlocked = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appLockControllerProvider.overrideWith((ref) => ctrl)],
        child: MaterialApp(
          theme: CalmTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: LockPage(onUnlocked: () => unlocked = true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).shape == BoxShape.circle &&
            widget.constraints?.maxWidth == 16 &&
            (widget.decoration! as BoxDecoration).color == CalmTokens.card,
      ),
      findsNWidgets(4),
    );

    // Enter wrong PIN 1111
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('pin_key_1')));
    }
    await tester.pumpAndSettle();
    expect(unlocked, isFalse);
    expect(find.text('رمز عبور نادرست است.'), findsOneWidget);

    // Enter right PIN 1379
    await tester.tap(find.byKey(const Key('pin_key_1')));
    await tester.tap(find.byKey(const Key('pin_key_3')));
    await tester.tap(find.byKey(const Key('pin_key_7')));
    await tester.tap(find.byKey(const Key('pin_key_9')));
    await tester.pumpAndSettle();

    expect(unlocked, isTrue);
    expect(ctrl.state.isLocked, isFalse);
  });
}
