/// Role in Architecture: Core Theme / Design Tokens
/// What it does: Centralizes Virgo's Obsidian Dark, Warm Light, and human-intuitive
/// semantic colors so all screens share one consistent visual palette.
library;

import 'package:flutter/material.dart';

/// Design tokens for the Liquid Glass theme and semantic fitness colors.
class AppColors {
  AppColors._();

  // --- Canvas & Surface Colors ---
  static const Color darkCanvas = Color(0xFF12141C);
  static const Color lightCanvas = Color(0xFFF3EFEA);

  static const Color darkSurface = Color(0xFF1E2230);
  static const Color darkGlassTop = Color(0xFF232736);
  static const Color darkGlassBottom = Color(0xFF1A1D28);
  static const Color lightSurface = Color(0xFFFAF8F5);
  static const Color lightRimMuted = Color(0xFFD6CFC4);
  static const Color lightCardBorder = Color(0xFFE2DCD3);

  // --- Neutral Ink Colors ---
  static const Color darkTextPrimary = Color(0xFFF5F5F7);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color lightTextPrimary = Color(0xFF1C1917);
  static const Color lightTextSecondary = Color(0xFF78716C);

  // --- Primary Brand & Semantic Colors (Dark / Light pairs) ---
  static const Color primaryDark = Color(0xFFFF7E33); // Sunset Orange
  static const Color primaryLight = Color(0xFFEA580C);
  static const Color focusBorderDark = Color(0xFFF47B38);
  static const Color focusBorderLight = Color(0xFFDF6020);

  static const Color carbsDark = Color(0xFFFBBF24); // Golden Grain Yellow
  static const Color carbsLight = Color(0xFFD97706);

  static const Color proteinDark = Color(0xFFFF7E33); // Sunset Orange
  static const Color proteinLight = Color(0xFFEA580C);

  static const Color fatDark = Color(0xFF38BDF8); // Crisp Sky Blue
  static const Color fatLight = Color(0xFF0284C7);

  static const Color burnedDark = Color(0xFFFF5A5F); // Flame Coral Red
  static const Color burnedLight = Color(0xFFE11D48);

  static const Color targetDark = Color(0xFF34D399); // Emerald Mint
  static const Color targetLight = Color(0xFF059669);

  static const Color eatenDark = Color(0xFFF59E0B); // Warm Amber
  static const Color eatenLight = Color(0xFFD97706);

  static Color primary(bool isDark) => isDark ? primaryDark : primaryLight;
  static Color protein(bool isDark) => isDark ? proteinDark : proteinLight;
  static Color carbs(bool isDark) => isDark ? carbsDark : carbsLight;
  static Color fat(bool isDark) => isDark ? fatDark : fatLight;
  static Color burned(bool isDark) => isDark ? burnedDark : burnedLight;
  static Color target(bool isDark) => isDark ? targetDark : targetLight;
  static Color eaten(bool isDark) => isDark ? eatenDark : eatenLight;
  static Color secondaryText(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;
}
