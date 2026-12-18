import 'package:flutter/material.dart';

/// App typography definitions and dynamic font resolution for English, Hindi, and Gujarati.
class AppTypography {
  AppTypography._();

  static const String fallbackFontFamily = 'sans-serif';

  /// Standard Material 3 TextTheme styled with harmonious scales.
  static TextTheme createTextTheme({
    Color textColor = const Color(0xFF1C1917),
  }) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
        color: textColor,
        height: 1.25,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.25,
        color: textColor,
        height: 1.3,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textColor,
        height: 1.35,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textColor,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textColor,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.normal,
        color: textColor,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: textColor,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: textColor,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        color: textColor,
      ),
    );
  }

  /// Resolve appropriate TextStyle based on active Locale.
  static TextStyle getLocalizedStyle(
    BuildContext context,
    TextStyle baseStyle,
  ) {
    final locale = Localizations.localeOf(context);
    switch (locale.languageCode) {
      case 'hi':
        return baseStyle.copyWith(
          fontFamilyFallback: const ['NotoSansDevanagari', 'sans-serif'],
          height: 1.55,
        );
      case 'gu':
        return baseStyle.copyWith(
          fontFamilyFallback: const ['NotoSansGujarati', 'sans-serif'],
          height: 1.55,
        );
      default:
        return baseStyle.copyWith(
          fontFamilyFallback: const ['Inter', 'Roboto', 'sans-serif'],
        );
    }
  }
}
