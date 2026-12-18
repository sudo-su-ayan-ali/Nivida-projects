import 'package:flutter/material.dart';

/// Design tokens representing the Bharat Yatra color palette.
class AppColors {
  AppColors._();

  // Core brand palette
  static const Color saffronPrimary = Color(0xFFD95D00);
  static const Color marigoldSecondary = Color(0xFFF59E0B);
  static const Color peacockTeal = Color(0xFF0D7C85);
  static const Color satvikGreen = Color(0xFF16A34A);
  static const Color aartiAmber = Color(0xFFFFB300);

  // Surfaces & Neutrals
  static const Color templeStoneSurface = Color(0xFFF7F5F0);
  static const Color darkSlate = Color(0xFF1C1917);
  static const Color stoneBorder = Color(0xFFE5E0D8);
  static const Color subtleGrey = Color(0xFF78716C);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color errorRed = Color(0xFFDC2626);

  // Dark theme surfaces
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkBorder = Color(0xFF2C2C2C);
}

/// ThemeExtension providing easy access to Bharat Yatra domain-specific colors.
@immutable
class YatraCustomColors extends ThemeExtension<YatraCustomColors> {
  final Color saffronPrimary;
  final Color marigoldSecondary;
  final Color peacockTeal;
  final Color satvikGreen;
  final Color aartiAmber;
  final Color templeStoneSurface;
  final Color subtleGrey;

  const YatraCustomColors({
    required this.saffronPrimary,
    required this.marigoldSecondary,
    required this.peacockTeal,
    required this.satvikGreen,
    required this.aartiAmber,
    required this.templeStoneSurface,
    required this.subtleGrey,
  });

  static const light = YatraCustomColors(
    saffronPrimary: AppColors.saffronPrimary,
    marigoldSecondary: AppColors.marigoldSecondary,
    peacockTeal: AppColors.peacockTeal,
    satvikGreen: AppColors.satvikGreen,
    aartiAmber: AppColors.aartiAmber,
    templeStoneSurface: AppColors.templeStoneSurface,
    subtleGrey: AppColors.subtleGrey,
  );

  static const dark = YatraCustomColors(
    saffronPrimary: Color(0xFFFF8533),
    marigoldSecondary: Color(0xFFFBBF24),
    peacockTeal: Color(0xFF14B8A6),
    satvikGreen: Color(0xFF22C55E),
    aartiAmber: Color(0xFFFCD34D),
    templeStoneSurface: AppColors.darkSurface,
    subtleGrey: Color(0xFFA8A29E),
  );

  @override
  YatraCustomColors copyWith({
    Color? saffronPrimary,
    Color? marigoldSecondary,
    Color? peacockTeal,
    Color? satvikGreen,
    Color? aartiAmber,
    Color? templeStoneSurface,
    Color? subtleGrey,
  }) {
    return YatraCustomColors(
      saffronPrimary: saffronPrimary ?? this.saffronPrimary,
      marigoldSecondary: marigoldSecondary ?? this.marigoldSecondary,
      peacockTeal: peacockTeal ?? this.peacockTeal,
      satvikGreen: satvikGreen ?? this.satvikGreen,
      aartiAmber: aartiAmber ?? this.aartiAmber,
      templeStoneSurface: templeStoneSurface ?? this.templeStoneSurface,
      subtleGrey: subtleGrey ?? this.subtleGrey,
    );
  }

  @override
  YatraCustomColors lerp(ThemeExtension<YatraCustomColors>? other, double t) {
    if (other is! YatraCustomColors) return this;
    return YatraCustomColors(
      saffronPrimary: Color.lerp(saffronPrimary, other.saffronPrimary, t)!,
      marigoldSecondary: Color.lerp(
        marigoldSecondary,
        other.marigoldSecondary,
        t,
      )!,
      peacockTeal: Color.lerp(peacockTeal, other.peacockTeal, t)!,
      satvikGreen: Color.lerp(satvikGreen, other.satvikGreen, t)!,
      aartiAmber: Color.lerp(aartiAmber, other.aartiAmber, t)!,
      templeStoneSurface: Color.lerp(
        templeStoneSurface,
        other.templeStoneSurface,
        t,
      )!,
      subtleGrey: Color.lerp(subtleGrey, other.subtleGrey, t)!,
    );
  }
}
