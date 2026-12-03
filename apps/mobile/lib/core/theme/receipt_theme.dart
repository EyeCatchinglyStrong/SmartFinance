import 'package:flutter/material.dart';

import 'receipt_tokens.dart';

/// Builds the Receipt Design System ThemeData (0px corners, warm paper, carbon ink).
abstract final class ReceiptTheme {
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
    );
  }
}
