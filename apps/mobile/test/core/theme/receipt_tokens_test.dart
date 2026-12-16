import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/theme/receipt_theme.dart';
import 'package:smartfinance/core/theme/receipt_tokens.dart';

void main() {
  group('ReceiptTokens palette', () {
    test('paper, ink, fadedInk, desk, and yellow markers match DESIGN.md', () {
      final expectedBaseColors = <(String, Color, int)>[
        ('paper', ReceiptTokens.paper, 0xFFF3F1EA),
        ('ink', ReceiptTokens.ink, 0xFF1E1E1A),
        ('fadedInk', ReceiptTokens.fadedInk, 0xFF5E5D53),
        ('desk', ReceiptTokens.desk, 0xFF2A2926),
        ('yellow', ReceiptTokens.yellow, 0xFFF4DE6B),
        ('softYellow', ReceiptTokens.softYellow, 0xFFF6EBB4),
      ];

      for (final (name, actual, expectedArgb) in expectedBaseColors) {
        expect(actual.toARGB32(), expectedArgb, reason: '$name mismatch');
      }
    });

    test('all six stamp ink triplets (ink, tint, text) match DESIGN.md', () {
      final expectedStamps = <(String, Color, int, Color, int, Color, int)>[
        (
          'green',
          ReceiptTokens.green,
          0xFF1F7A4D,
          ReceiptTokens.greenTint,
          0xFFE3EFDF,
          ReceiptTokens.greenText,
          0xFF14543A,
        ),
        (
          'teal',
          ReceiptTokens.teal,
          0xFF0E7C86,
          ReceiptTokens.tealTint,
          0xFFDDEFF0,
          ReceiptTokens.tealText,
          0xFF0A5A62,
        ),
        (
          'amber',
          ReceiptTokens.amber,
          0xFFA8480A,
          ReceiptTokens.amberTint,
          0xFFF7E7D6,
          ReceiptTokens.amberText,
          0xFF7A3406,
        ),
        (
          'purple',
          ReceiptTokens.purple,
          0xFF6A3FA0,
          ReceiptTokens.purpleTint,
          0xFFECE4F4,
          ReceiptTokens.purpleText,
          0xFF4D2A78,
        ),
        (
          'blue',
          ReceiptTokens.blue,
          0xFF2A3F9E,
          ReceiptTokens.blueTint,
          0xFFE4E8F6,
          ReceiptTokens.blueText,
          0xFF1F2F78,
        ),
        (
          'red',
          ReceiptTokens.red,
          0xFFB3261E,
          ReceiptTokens.redTint,
          0xFFF8E1DE,
          ReceiptTokens.redText,
          0xFF8A1F18,
        ),
      ];

      for (final (
        name,
        ink,
        inkArgb,
        tint,
        tintArgb,
        text,
        textArgb,
      ) in expectedStamps) {
        expect(ink.toARGB32(), inkArgb, reason: '$name ink mismatch');
        expect(tint.toARGB32(), tintArgb, reason: '$name tint mismatch');
        expect(text.toARGB32(), textArgb, reason: '$name text mismatch');
      }
    });
  });

  group('ReceiptTokens type scale', () {
    test('type scale tokens match DESIGN.md sizes, heights, and weights', () {
      final expectedTypeScale = <(String, TextStyle, double, double?, FontWeight)>[
        ('displayStyle', ReceiptTokens.displayStyle, 48.0, 56.0 / 48.0, FontWeight.w700),
        ('title1Style', ReceiptTokens.title1Style, 32.0, 40.0 / 32.0, FontWeight.w700),
        ('title2Style', ReceiptTokens.title2Style, 24.0, 32.0 / 24.0, FontWeight.w600),
        ('title3Style', ReceiptTokens.title3Style, 18.0, 28.0 / 18.0, FontWeight.w600),
        ('bodyLargeStyle', ReceiptTokens.bodyLargeStyle, 16.0, 26.0 / 16.0, FontWeight.w400),
        ('bodyStyle', ReceiptTokens.bodyStyle, 14.0, 22.0 / 14.0, FontWeight.w400),
        ('captionStyle', ReceiptTokens.captionStyle, 12.0, 18.0 / 12.0, FontWeight.w500),
        ('labelStyle', ReceiptTokens.labelStyle, 12.0, null, FontWeight.w600),
      ];

      for (final (name, style, size, height, weight) in expectedTypeScale) {
        expect(style.fontSize, size, reason: '$name fontSize');
        if (height != null) {
          expect(style.height, closeTo(height, 1e-6), reason: '$name height');
        } else {
          expect(style.height, isNull, reason: '$name height');
        }
        expect(style.fontWeight, weight, reason: '$name fontWeight');
        expect(
          style.fontFamily,
          'IBM Plex Sans Arabic',
          reason: '$name fontFamily',
        );
      }
    });

    test('currencyStyle enforces tabular figures and weight 700', () {
      const style = ReceiptTokens.currencyStyle;
      expect(style.fontWeight, FontWeight.w700);
      expect(style.fontFamily, 'IBM Plex Sans Arabic');
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('ReceiptTheme.light()', () {
    test('configures IBM Plex Sans Arabic font and paper/ink color roles', () {
      final theme = ReceiptTheme.light();

      expect(theme.textTheme.bodyMedium?.fontFamily, 'IBM Plex Sans Arabic');
      expect(theme.textTheme.titleLarge?.fontFamily, 'IBM Plex Sans Arabic');
      expect(theme.scaffoldBackgroundColor.toARGB32(), 0xFFF3F1EA);

      expect(theme.colorScheme.primary.toARGB32(), 0xFF1E1E1A);
      expect(theme.colorScheme.onPrimary.toARGB32(), 0xFFF3F1EA);
      expect(theme.colorScheme.secondary.toARGB32(), 0xFF2A3F9E);
      expect(theme.colorScheme.surface.toARGB32(), 0xFFF3F1EA);
      expect(theme.colorScheme.onSurface.toARGB32(), 0xFF1E1E1A);
      expect(theme.colorScheme.error.toARGB32(), 0xFFB3261E);
      expect(theme.colorScheme.outline.toARGB32(), 0xFF5E5D53);
    });

    test('enforces zero border radius on cards, buttons, and inputs', () {
      final theme = ReceiptTheme.light();

      final cardShape = theme.cardTheme.shape;
      expect(cardShape, isA<RoundedRectangleBorder>());
      expect((cardShape! as RoundedRectangleBorder).borderRadius, BorderRadius.zero);

      final elevatedShape = theme.elevatedButtonTheme.style?.shape?.resolve({});
      expect(elevatedShape, isA<RoundedRectangleBorder>());
      expect(
        (elevatedShape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.zero,
      );

      final outlinedShape = theme.outlinedButtonTheme.style?.shape?.resolve({});
      expect(outlinedShape, isA<RoundedRectangleBorder>());
      expect(
        (outlinedShape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.zero,
      );

      final inputBorders = <InputBorder?>[
        theme.inputDecorationTheme.border,
        theme.inputDecorationTheme.enabledBorder,
        theme.inputDecorationTheme.focusedBorder,
      ];
      for (final border in inputBorders) {
        expect(border, isA<OutlineInputBorder>());
        expect((border! as OutlineInputBorder).borderRadius, BorderRadius.zero);
      }
    });
  });
}
