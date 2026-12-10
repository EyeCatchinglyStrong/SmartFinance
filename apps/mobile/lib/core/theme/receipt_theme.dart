import 'package:flutter/material.dart';

import 'app_design_system.dart';
import 'receipt_tokens.dart';

/// Builds the Receipt Design System ThemeData (0px corners, warm paper, carbon ink).
abstract final class ReceiptTheme {
  /// Monospace LTR text style for wallet addresses, hashes, OTP codes, and tokens.
  static TextStyle monoStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) => TextStyle(
    fontFamily: ReceiptTokens.fontFamilyMono,
    fontFamilyFallback: const [ReceiptTokens.fontFamilySans],
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: ReceiptTokens.ink,
      onPrimary: ReceiptTokens.paper,
      secondary: ReceiptTokens.blue,
      onSecondary: ReceiptTokens.paper,
      surface: ReceiptTokens.paper,
      onSurface: ReceiptTokens.ink,
      error: ReceiptTokens.red,
      onError: ReceiptTokens.paper,
      outline: ReceiptTokens.fadedInk,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ReceiptTokens.paper,
      fontFamily: ReceiptTokens.fontFamilySans,
      extensions: const [AppDesignExtension.receiptV1],
      appBarTheme: const AppBarTheme(
        backgroundColor: ReceiptTokens.paper,
        foregroundColor: ReceiptTokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        color: ReceiptTokens.paper,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ReceiptTokens.ink, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ReceiptTokens.ink,
          foregroundColor: ReceiptTokens.paper,
          minimumSize: const Size.fromHeight(52),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: ReceiptTokens.ink, width: 2),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ReceiptTokens.ink,
          minimumSize: const Size.fromHeight(48),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          side: const BorderSide(color: ReceiptTokens.ink, width: 2),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ReceiptTokens.ink),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ReceiptTokens.fadedInk),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ReceiptTokens.ink, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: ReceiptTokens.ink,
        thickness: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        side: WidgetStateBorderSide.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          return BorderSide(
            color: isDisabled
                ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
                : ReceiptTokens.ink,
            width: ReceiptTokens.actionControlBorderWidth,
          );
        }),
        fillColor: WidgetStateProperty.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          final isSelected = states.contains(WidgetState.selected);
          if (isDisabled) {
            return isSelected
                ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
                : ReceiptTokens.paper;
          }
          return isSelected ? ReceiptTokens.ink : ReceiptTokens.paper;
        }),
        checkColor: const WidgetStatePropertyAll(ReceiptTokens.paper),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          if (isDisabled) {
            return ReceiptTokens.fadedInk.withValues(alpha: 0.45);
          }
          return ReceiptTokens.ink;
        }),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          final isSelected = states.contains(WidgetState.selected);
          if (isDisabled) {
            return isSelected
                ? ReceiptTokens.paper
                : ReceiptTokens.fadedInk.withValues(alpha: 0.45);
          }
          return isSelected ? ReceiptTokens.paper : ReceiptTokens.ink;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          final isSelected = states.contains(WidgetState.selected);
          if (isDisabled) {
            return isSelected
                ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
                : ReceiptTokens.paper;
          }
          return isSelected ? ReceiptTokens.ink : ReceiptTokens.paper;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          final isDisabled = states.contains(WidgetState.disabled);
          return isDisabled
              ? ReceiptTokens.fadedInk.withValues(alpha: 0.45)
              : ReceiptTokens.ink;
        }),
        trackOutlineWidth: const WidgetStatePropertyAll(
          ReceiptTokens.actionControlBorderWidth,
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  static ButtonStyle secondaryButtonStyle({required double height}) =>
      _variantButtonStyle(
        height: height,
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ReceiptTokens.paper;
          }
          if (states.contains(WidgetState.pressed)) {
            return Color.alphaBlend(
              ReceiptTokens.ink.withValues(alpha: 0.12),
              ReceiptTokens.paper,
            );
          }
          return ReceiptTokens.paper;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ReceiptTokens.fadedInk.withValues(alpha: 0.55);
          }
          return ReceiptTokens.ink;
        }),
        overlayColor: ReceiptTokens.ink.withValues(alpha: 0.08),
        side: WidgetStateProperty.resolveWith((states) {
          final disabled = states.contains(WidgetState.disabled);
          return BorderSide(
            color: disabled
                ? ReceiptTokens.fadedInk.withValues(alpha: 0.4)
                : ReceiptTokens.ink,
            width: ReceiptTokens.actionBorderWidth,
          );
        }),
      );

  static ButtonStyle destructiveButtonStyle({required double height}) =>
      _variantButtonStyle(
        height: height,
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ReceiptTokens.redTint;
          }
          if (states.contains(WidgetState.pressed)) {
            return ReceiptTokens.redText;
          }
          return ReceiptTokens.red;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ReceiptTokens.redText.withValues(alpha: 0.65);
          }
          return ReceiptTokens.paper;
        }),
        overlayColor: ReceiptTokens.paper.withValues(alpha: 0.14),
        side: WidgetStateProperty.resolveWith((states) {
          final disabled = states.contains(WidgetState.disabled);
          return BorderSide(
            color: disabled
                ? ReceiptTokens.red.withValues(alpha: 0.4)
                : ReceiptTokens.red,
            width: ReceiptTokens.actionBorderWidth,
          );
        }),
      );

  static ButtonStyle ghostButtonStyle({required double height}) =>
      _variantButtonStyle(
        height: height,
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return ReceiptTokens.ink.withValues(alpha: 0.10);
          }
          return ReceiptTokens.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return ReceiptTokens.fadedInk.withValues(alpha: 0.55);
          }
          return ReceiptTokens.ink;
        }),
        overlayColor: ReceiptTokens.ink.withValues(alpha: 0.08),
        side: const WidgetStatePropertyAll(BorderSide.none),
      );

  static ButtonStyle _variantButtonStyle({
    required double height,
    required WidgetStateProperty<Color> backgroundColor,
    required WidgetStateProperty<Color> foregroundColor,
    required Color overlayColor,
    required WidgetStateProperty<BorderSide> side,
  }) => ButtonStyle(
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    overlayColor: WidgetStatePropertyAll(overlayColor),
    elevation: const WidgetStatePropertyAll(0),
    shadowColor: const WidgetStatePropertyAll(ReceiptTokens.transparent),
    surfaceTintColor: const WidgetStatePropertyAll(ReceiptTokens.transparent),
    minimumSize: WidgetStatePropertyAll(Size.fromHeight(height)),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    ),
    side: side,
    textStyle: const WidgetStatePropertyAll(
      TextStyle(
        fontFamily: ReceiptTokens.fontFamilySans,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
