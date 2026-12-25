import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smartfinance/data/remote/core_api_client.dart';
import 'package:smartfinance/features/spaces/share_summary.dart';

import '../../helpers/golden.dart';

final space = SpaceDetailDto(
  id: 'private-space-id',
  name: 'Demo',
  myMemberId: 'payer-id',
  myRole: 'owner',
  inviteCode: 'never-include',
  inviteExpiresAt: DateTime.utc(2030),
  currency: 'IRR',
  totalSpentMinor: 9007199254740993,
  members: const [
    SpaceMemberDto(
      id: 'payer-id',
      nickname: 'Alpha',
      role: 'owner',
      kind: 'user',
      balanceMinor: -12500,
    ),
    SpaceMemberDto(
      id: 'receiver-id',
      nickname: 'Beta',
      role: 'member',
      kind: 'user',
      balanceMinor: 12500,
    ),
  ],
);
const plan = SettlementPlanDto(
  transfers: [
    SettlementTransferDto(
      fromMemberId: 'payer-id',
      toMemberId: 'receiver-id',
      amountMinor: 12500,
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Persian template preserves exact Rials and excludes private metadata',
    () async {
      final summary = await SettlementSummary.load(
        space,
        plan,
        const Locale('fa'),
      );
      expect(summary.text, contains('۹,۰۰۷,۱۹۹,۲۵۴,۷۴۰,۹۹۳ ریال'));
      expect(summary.text, contains('Alpha به Beta'));
      expect(summary.text, contains('۱۲,۵۰۰ ریال'));
      for (final value in [
        space.id,
        space.inviteCode,
        space.myMemberId,
        'receiver-id',
      ]) {
        expect(summary.text, isNot(contains(value)));
      }
    },
  );
  test('English empty plan has no invented payments', () async {
    final summary = await SettlementSummary.load(
      space,
      const SettlementPlanDto(transfers: []),
      const Locale('en'),
    );
    expect(summary.text, contains('No payments due'));
    expect(summary.text, contains('9,007,199,254,740,993 IRR'));
    expect(summary.text, isNot(contains('Alpha')));
  });
  test('unknown members never fall back to exposing identifiers', () async {
    await expectLater(
      SettlementSummary.load(
        space,
        const SettlementPlanDto(
          transfers: [
            SettlementTransferDto(
              fromMemberId: 'unknown',
              toMemberId: 'receiver-id',
              amountMinor: 1,
            ),
          ],
        ),
        const Locale('fa'),
      ),
      throwsFormatException,
    );
  });

  for (final result in ['success', 'dismissed', 'error']) {
    testWidgets('shares a real PNG and deletes the temporary file on $result', (
      tester,
    ) async {
      final summary = await tester.runAsync(
        () => SettlementSummary.load(space, plan, const Locale('fa')),
      );
      final key = GlobalKey();
      await tester.pumpWidget(
        receiptGoldenApp(
          body: SingleChildScrollView(
            child: SettlementSlip(summary: summary!, boundaryKey: key),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Alpha'), findsOneWidget);
      await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('test-slip-');
        try {
          var calls = 0;
          final share = shareSettlement(
            summary,
            key,
            temporaryDirectory: () async => root,
            send: (params) async {
              calls++;
              expect(params.text, summary.text);
              final file = params.files!.single;
              expect(file.mimeType, 'image/png');
              final bytes = await file.readAsBytes();
              expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
              final codec = await ui.instantiateImageCodec(bytes);
              final frame = await codec.getNextFrame();
              expect(frame.image.width, greaterThan(0));
              expect(frame.image.height, greaterThan(0));
              frame.image.dispose();
              codec.dispose();
              if (result == 'error') throw StateError('share failed');
              return ShareResult(
                '',
                result == 'success'
                    ? ShareResultStatus.success
                    : ShareResultStatus.dismissed,
              );
            },
          );
          if (result == 'error') {
            await expectLater(share, throwsStateError);
          } else {
            await share;
          }
          expect(calls, 1);
          expect(await root.list().toList(), isEmpty);
        } finally {
          await root.delete();
        }
      });
    });
  }
}
