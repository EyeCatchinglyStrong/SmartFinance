import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/app.dart';
import 'package:smartfinance/core/config/app_config.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';

void main() {
  test('AppConfig defaults to emulator core-api and obeys INV-4', () {
    expect(AppConfig.coreApiBaseUrl, 'http://10.0.2.2:8080/api');
    expect(AppConfig.coreApiBaseUrl.contains('50051'), isFalse);
  });

  test('ReceiptTokens match DESIGN.md palette and 0px radius', () {
    expect(ReceiptTokens.paper, const Color(0xFFF3F1EA));
    expect(ReceiptTokens.ink, const Color(0xFF1E1E1A));
    expect(ReceiptTokens.fadedInk, const Color(0xFF5E5D53));
    expect(ReceiptTokens.desk, const Color(0xFF2A2926));
    expect(ReceiptTokens.radiusZero, 0.0);
  });

  testWidgets('SmartFinanceApp renders RTL Persian onboarding screen',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SmartFinanceApp()));
    await tester.pumpAndSettle();

    expect(find.text('اسمارت‌فایننس'), findsOneWidget);
    expect(find.text('شروع به عنوان مهمان'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('اسمارت‌فایننس')));
    expect(dir, TextDirection.rtl);
  });
}
