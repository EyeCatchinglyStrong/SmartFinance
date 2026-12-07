import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';
import 'package:smartfinance/ui/receipt/surface/receipt_slip.dart';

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
}
