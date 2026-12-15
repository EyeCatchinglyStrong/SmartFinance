import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/data/local/app_database.dart';
import 'package:smartfinance/data/local/repositories/settings_repository.dart';
import 'package:smartfinance/features/privacy/widgets/skeleton_consent_tile.dart';

import '../../helpers/golden.dart';

void main() {
  group('SkeletonConsentTile (018 T032)', () {
    testWidgets('defaults to off and persists toggle to SettingsRepository', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final settings = SettingsRepository(db);

      expect(await settings.skeletonUploadConsent(), isFalse);

      await tester.pumpWidget(
        receiptGoldenApp(
          body: SkeletonConsentTile(settings: settings),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = tester.widget<Switch>(find.byType(Switch));
      expect(toggle.value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(await settings.skeletonUploadConsent(), isTrue);
      final updated = tester.widget<Switch>(find.byType(Switch));
      expect(updated.value, isTrue);
    });

    receiptGoldenTest(
      description: 'SkeletonConsentTile off state',
      fileName: 'c07_skeleton_consent_off',
      size: const Size(420, 140),
      builder: () => receiptGoldenApp(
        body: const SkeletonConsentTile(
          initialValue: false,
        ),
      ),
    );
  });
}
