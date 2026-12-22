import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Educore-inspired theme for ShikshaHub.
/// Deep navy hero + warm cream content + periwinkle CTA + multi-pastel accents.
class AppTheme {
  AppTheme._();

  // === Core brand colors ===
  static const Color navy = Color(0xFF0F172A);      // Hero background, dark sections
  static const Color navyLight = Color(0xFF1E293B); // Card on dark
  static const Color cream = Color(0xFFFDFBF7);     // Page background
  static const Color creamDark = Color(0xFFF5F0E8); // Muted surface
  static const Color ink = Color(0xFF1A1A1A);       // Primary text on light
  static const Color inkSoft = Color(0xFF475569);   // Secondary text
  static const Color muted = Color(0xFF94A3B8);     // Tertiary / placeholders

  // === Accent colors ===
  static const Color periwinkle = Color(0xFFA5B4FC); // Primary CTA
  static const Color periwinkleDark = Color(0xFF818CF8);
  static const Color lavender = Color(0xFFC7D2FE);

  // === Pastel category palette (Educore-style) ===
  static const Color skyBg = Color(0xFFDBEAFE);
  static const Color skyFg = Color(0xFF3B82F6);
  static const Color yellowBg = Color(0xFFFEF9C3);
  static const Color yellowFg = Color(0xFFEAB308);
  static const Color pinkBg = Color(0xFFFCE7F3);
  static const Color pinkFg = Color(0xFFEC4899);
  static const Color mintBg = Color(0xFFD1FAE5);
  static const Color mintFg = Color(0xFF10B981);
  static const Color iceBg = Color(0xFFE0F2FE);
  static const Color iceFg = Color(0xFF0EA5E9);
  static const Color coralBg = Color(0xFFFEE2E2);
  static const Color coralFg = Color(0xFFEF4444);
  static const Color violetBg = Color(0xFFEDE9FE);
  static const Color violetFg = Color(0xFF8B5CF6);
  static const Color amberBg = Color(0xFFFEF3C7);
  static const Color amberFg = Color(0xFFF59E0B);

  // Legacy compat (used by existing admin screens)
  static const Color coral = periwinkleDark;
  static const Color coralDark = periwinkleDark;
  static const Color coralLight = lavender;
  static const Color emerald = mintFg;
  static const Color amber = amberFg;
  static const Color rose = coralFg;
  static const Color violet = violetFg;
  static const Color cyan = iceFg;

 

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: periwinkleDark,
      primary: periwinkleDark,
      secondary: navy,
      surface: cream,
      onSurface: ink,
      error: coralFg,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: cream,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        base.textTheme.copyWith(
          displayLarge: GoogleFonts.plusJakartaSans(
            fontSize: 56,
            fontWeight: FontWeight.w800,
            color: ink,
            height: 1.05,
            letterSpacing: -0.03,
          ),
          displayMedium: GoogleFonts.plusJakartaSans(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            color: ink,
            height: 1.1,
            letterSpacing: -0.02,
          ),
          displaySmall: GoogleFonts.plusJakartaSans(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: ink,
            height: 1.15,
          ),
          headlineLarge: GoogleFonts.plusJakartaSans(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          headlineMedium: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          titleLarge: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
          bodyLarge: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            color: inkSoft,
            height: 1.5,
          ),
          bodyMedium: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: inkSoft,
            height: 1.5,
          ),
          labelLarge: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ink.withAlpha(8)),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: periwinkleDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: ink.withAlpha(25), width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ink.withAlpha(12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: ink.withAlpha(12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: periwinkleDark, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: creamDark,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: inkSoft,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: ink.withAlpha(10),
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Returns a pastel (bg, fg) pair for a given category.
  static (Color, Color) categoryColors(String category) {
    switch (category.toLowerCase()) {
      case 'physics':
        return (skyBg, skyFg);
      case 'chemistry':
        return (mintBg, mintFg);
      case 'biology':
        return (iceBg, iceFg);
      case 'mathematics':
        return (amberBg, amberFg);
      case 'social science':
        return (pinkBg, pinkFg);
      case 'computer science':
        return (violetBg, violetFg);
      case 'economics':
        return (yellowBg, yellowFg);
      default:
        return (creamDark, inkSoft);
    }
  }
}
