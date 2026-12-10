import 'package:flutter/material.dart';

import 'app_design_system.dart';
import 'calm_tokens.dart';
import 'receipt_tokens.dart';

/// Builds the Calm money (v2) Material 3 ThemeData.
abstract final class CalmTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: CalmTokens.primary,
      onPrimary: CalmTokens.card,
      primaryContainer: CalmTokens.primary50,
      onPrimaryContainer: CalmTokens.primaryDark,
      secondary: CalmTokens.teal,
      onSecondary: CalmTokens.card,
      surface: CalmTokens.card,
      onSurface: CalmTokens.ink,
      onSurfaceVariant: CalmTokens.muted,
      error: CalmTokens.red,
      onError: CalmTokens.card,
      outline: CalmTokens.line,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: CalmTokens.bg,
      fontFamily: ReceiptTokens.fontFamilySans,
      extensions: const [AppDesignExtension.calmV2],
      appBarTheme: const AppBarTheme(
        backgroundColor: CalmTokens.bg,
        foregroundColor: CalmTokens.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: CalmTokens.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radius),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CalmTokens.primary,
          foregroundColor: CalmTokens.card,
          minimumSize: const Size.fromHeight(CalmTokens.buttonHeight),
          shape: const StadiumBorder(),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: ReceiptTokens.fontFamilySans,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: CalmTokens.primary50,
          foregroundColor: CalmTokens.primary,
          minimumSize: const Size.fromHeight(CalmTokens.buttonHeight),
          shape: const StadiumBorder(),
          side: BorderSide.none,
          textStyle: const TextStyle(
            fontFamily: ReceiptTokens.fontFamilySans,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CalmTokens.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
          borderSide: const BorderSide(color: CalmTokens.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
          borderSide: const BorderSide(color: CalmTokens.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
          borderSide: const BorderSide(color: CalmTokens.primary, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: CalmTokens.line,
        thickness: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: CalmTokens.muted, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return CalmTokens.primary;
          return CalmTokens.card;
        }),
        checkColor: const WidgetStatePropertyAll(CalmTokens.card),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return CalmTokens.primary;
          return CalmTokens.muted;
        }),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(CalmTokens.card),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return CalmTokens.primary;
          return CalmTokens.switchOff;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 34,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
        headlineLarge: TextStyle(
          fontSize: 26,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          height: 1.35,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
        headlineSmall: TextStyle(
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
        titleLarge: TextStyle(
          fontSize: 15,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: CalmTokens.ink,
        ),
        bodyLarge: TextStyle(
          fontSize: 14,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: CalmTokens.ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 13,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: CalmTokens.ink2,
        ),
        labelLarge: TextStyle(
          fontSize: 12,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: CalmTokens.ink,
        ),
        bodySmall: TextStyle(
          fontSize: 11,
          height: 1.5,
          fontWeight: FontWeight.w500,
          color: CalmTokens.muted,
        ),
      ),
    );
  }

  static ButtonStyle secondaryButtonStyle({double height = 46}) =>
      ElevatedButton.styleFrom(
        backgroundColor: CalmTokens.primary50,
        foregroundColor: CalmTokens.primary,
        minimumSize: Size.fromHeight(height),
        shape: const StadiumBorder(),
        elevation: 0,
      );

  static ButtonStyle destructiveButtonStyle({double height = 46}) =>
      ElevatedButton.styleFrom(
        backgroundColor: CalmTokens.red50,
        foregroundColor: CalmTokens.redDark,
        minimumSize: Size.fromHeight(height),
        shape: const StadiumBorder(),
        elevation: 0,
      );

  static ButtonStyle ghostButtonStyle({double height = 36}) =>
      ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: CalmTokens.muted,
        minimumSize: Size.fromHeight(height),
        shape: const StadiumBorder(),
        elevation: 0,
      );
}
