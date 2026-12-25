import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/app_design_system.dart';
import 'package:smartfinance/core/theme/calm_tokens.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/receipt.dart';

void main() {
  testWidgets('slip keeps child within paper surface at narrow width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(280, 600));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ReceiptSlip(edge: ReceiptEdge.both, child: Text('رسید')),
        ),
      ),
    );
    expect(find.text('رسید'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow both-edge slip paints a continuous outline', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(280, 600));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: ValueKey('slip-boundary'),
              child: SizedBox(
                width: 280,
                child: ReceiptSlip(
                  edge: ReceiptEdge.both,
                  child: SizedBox(height: 40),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('slip-boundary')),
    );
    final capture = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      return (
        image: image,
        pixels: await image.toByteData(format: ui.ImageByteFormat.rawRgba),
      );
    });
    final image = capture!.image;
    final pixels = capture.pixels;
    expect(pixels, isNotNull);
    final borderColor = ReceiptTokens.fadedInk.toARGB32();
    final borderRed = (borderColor >> 16) & 0xff;
    final borderGreen = (borderColor >> 8) & 0xff;
    final borderBlue = borderColor & 0xff;

    bool hasBorderNear(double x, double y) {
      final centerX = x.round();
      final centerY = y.round();
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final sampleX = (centerX + dx).clamp(0, image.width - 1);
          final sampleY = (centerY + dy).clamp(0, image.height - 1);
          final offset = (sampleY * image.width + sampleX) * 4;
          if ((pixels!.getUint8(offset) - borderRed).abs() < 100 &&
              (pixels.getUint8(offset + 1) - borderGreen).abs() < 100 &&
              (pixels.getUint8(offset + 2) - borderBlue).abs() < 100) {
            return true;
          }
        }
      }
      return false;
    }

    expect(hasBorderNear(1, 20), isTrue, reason: 'left straight segment');
    expect(hasBorderNear(279, 20), isTrue, reason: 'right straight segment');
    expect(hasBorderNear(2, 3), isTrue, reason: 'top zigzag');
    expect(hasBorderNear(2, image.height - 3), isTrue, reason: 'bottom zigzag');
    expect(
      pixels!.getUint8((1 * image.width + 1) * 4 + 3),
      0,
      reason: 'stroke is clipped outside the top zigzag',
    );
    image.dispose();
  });

  test('ZigzagClipper centers remainder for 103 px width and constrains tiny heights', () {
    const clipper = ZigzagClipper(ReceiptEdge.both);

    final path103 = clipper.getClip(const Size(103, 40));
    expect(path103.getBounds(), const Rect.fromLTRB(0, 0, 103, 40));
    // 103 / 8 = 12 full teeth -> 96 px -> remainder 7 px -> 3.5 px inset on each edge.
    expect(path103.contains(const Offset(3.5, 4)), isTrue);
    expect(path103.contains(const Offset(3.5, 1)), isFalse);
    expect(path103.contains(const Offset(7.5, 1)), isTrue);
    expect(path103.contains(const Offset(99.5, 1)), isFalse);

    // Tiny height (4 px with both edges) must constrain tear to 2 px per edge.
    final tinyBoth = clipper.getClip(const Size(40, 4));
    expect(tinyBoth.getBounds().top, greaterThanOrEqualTo(0));
    expect(tinyBoth.getBounds().bottom, lessThanOrEqualTo(4));

    const topClipper = ZigzagClipper(ReceiptEdge.top);
    final tinyTop = topClipper.getClip(const Size(40, 2));
    expect(tinyTop.getBounds().top, greaterThanOrEqualTo(0));
    expect(tinyTop.getBounds().bottom, lessThanOrEqualTo(2));

    expect(clipper.getClip(Size.zero).getBounds(), Rect.zero);
  });

  testWidgets('ReceiptSlip supports none, top, bottom, both and 103 px width', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ReceiptSlip(edge: ReceiptEdge.none, child: Text('بدون برش')),
              ReceiptSlip(edge: ReceiptEdge.top, child: Text('بالا')),
              ReceiptSlip(edge: ReceiptEdge.bottom, child: Text('پایین')),
              SizedBox(
                width: 103,
                child: ReceiptSlip(
                  edge: ReceiptEdge.both,
                  child: Text('باریک'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('بدون برش'), findsOneWidget);
    expect(find.text('بالا'), findsOneWidget);
    expect(find.text('پایین'), findsOneWidget);
    expect(find.text('باریک'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ReceiptSlip renders Calm v2 card surface with CalmTokens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [AppDesignExtension.calmV2]),
        home: const Scaffold(
          body: ReceiptSlip(child: Text('کارت آرام')),
        ),
      ),
    );

    expect(find.text('کارت آرام'), findsOneWidget);
    expect(find.byType(ClipPath), findsNothing);

    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ReceiptSlip),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, CalmTokens.card);
    expect(decoration.borderRadius, BorderRadius.circular(CalmTokens.radius));
    expect(decoration.boxShadow, CalmTokens.cardShadow);
    expect(container.padding, CalmTokens.cardPadding);
    expect(tester.takeException(), isNull);
  });
}
