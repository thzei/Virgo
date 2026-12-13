/// Role in Architecture: Core Theme / Design Tokens
/// What it does: Centralizes Virgo's True Neutral Carbon dark, Warm Stone light,
/// Ember Orange primary accent, and data-only semantic palette tokens.
library;

import 'package:flutter/material.dart';

/// Design tokens for the Neutral Carbon & Apple Matte Frosted Glass theme.
class AppColors {
  AppColors._();

  // --- Layer 0/1/2 Surface Tokens (Dark: Neutral Carbon, Light: Warm Stone) ---
  static const Color darkCanvas = Color(0xFF111112); // Layer 0
  static const Color darkSurface = Color(0xFF1A1A1C); // Layer 1
  static const Color darkWell = Color(0xFF242427); // Layer 2
  static const Color darkElevatedThumb = Color(0xFF2E2E32);

  static const Color lightCanvas = Color(0xFFF5F4F1); // Layer 0
  static const Color lightSurface = Color(0xFFFFFFFF); // Layer 1
  static const Color lightWell = Color(0xFFECEAE4); // Layer 2

  // Legacy-friendly aliases mapped cleanly to Neutral Carbon & Warm Stone.
  static const Color darkGlassTop = darkSurface;
  static const Color darkGlassBottom = darkSurface;
  static const Color darkMatteTop = darkSurface;
  static const Color darkMatteBottom = darkSurface;
  static const Color lightMatteSurface = lightSurface;
  static const Color lightRimMuted = Color(0xFFD4D0C8);
  static const Color lightCardBorder = Color(0x12000000);

  /// Instrument-grade fixed-width numerals so live kcal & macro counters
  /// never jitter horizontally while animating.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  // --- Neutral Ink Colors ---
  static const Color darkTextPrimary = Color(0xFFF2F2F4);
  static const Color darkTextSecondary = Color(0xFF8E8E93);
  static const Color lightTextPrimary = Color(0xFF18181B);
  static const Color lightTextSecondary = Color(0xFF71717A);

  // --- Single Brand Accent (Ember Orange) ---
  static const Color primaryDark = Color(0xFFF97316);
  static const Color primaryLight = Color(0xFFEA580C);
  static const Color focusBorderDark = primaryDark;
  static const Color focusBorderLight = primaryLight;

  // --- Data-Only Semantic Colors (Dark / Light pairs) ---
  static const Color carbsDark = Color(0xFFEAB308); // Amber
  static const Color carbsLight = Color(0xFFCA8A04);

  static const Color proteinDark = Color(0xFFF97316); // Ember Orange
  static const Color proteinLight = Color(0xFFEA580C);

  static const Color fatDark = Color(0xFF38BDF8); // Sky Blue
  static const Color fatLight = Color(0xFF0284C7);

  static const Color burnedDark = Color(0xFFEF4444); // Coral Red
  static const Color burnedLight = Color(0xFFDC2626);

  static const Color targetDark = Color(0xFF10B981); // Mint
  static const Color targetLight = Color(0xFF059669);

  static const Color eatenDark = Color(0xFFEAB308); // Amber
  static const Color eatenLight = Color(0xFFD97706);

  // --- Convenience Accessors ---
  static Color canvas(bool isDark) => isDark ? darkCanvas : lightCanvas;
  static Color surface(bool isDark) => isDark ? darkSurface : lightSurface;
  static Color well(bool isDark) => isDark ? darkWell : lightWell;
  static Color hairline(bool isDark) => isDark
      ? Colors.white.withValues(alpha: 0.07)
      : Colors.black.withValues(alpha: 0.07);
  static Color primaryText(bool isDark) =>
      isDark ? darkTextPrimary : lightTextPrimary;
  static Color secondaryText(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;

  static Color primary(bool isDark) => isDark ? primaryDark : primaryLight;
  static Color protein(bool isDark) => isDark ? proteinDark : proteinLight;
  static Color carbs(bool isDark) => isDark ? carbsDark : carbsLight;
  static Color fat(bool isDark) => isDark ? fatDark : fatLight;
  static Color burned(bool isDark) => isDark ? burnedDark : burnedLight;
  static Color target(bool isDark) => isDark ? targetDark : targetLight;
  static Color eaten(bool isDark) => isDark ? eatenDark : eatenLight;
}
