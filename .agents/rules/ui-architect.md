---
trigger: always_on
description: iPhone iOS Liquid Glass optical rim lighting, gradient borders, and explicit database category rules
---

# DESIGN.md — iPhone Liquid Glass & Clean Database Architecture

## 1. Ban Solid Uniform Borders (`Border.all` Anti-Pattern)
- NEVER use solid uniform `Border.all(color: ...)` with opaque grey or solid orange on cards, segmented controls, filter chips, bottom navigation pills, or input fields.
- **Specular Gradient Rim (`SpecularRimPainter`)**:
  * Paint card and pill borders using a `CustomPainter` (`RRect` stroke width `0.9px`) with a diagonal `LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight)`:
    - Dark Mode Rim Stops: `[Colors.white.withValues(alpha: 0.38), Colors.white.withValues(alpha: 0.04), Colors.white.withValues(alpha: 0.15)]`
    - Light Mode Rim Stops: `[Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.30), Color(0xFFD6CFC4).withValues(alpha: 0.40)]`
  * Layer a subtle top-left inner gloss gradient (`Colors.white.withValues(alpha: 0.08)` at `topLeft` to `Colors.transparent` at `center`).

## 2. Borderless Liquid Glass Controls (No Material Wireframes)
- **NO Material `SegmentedButton`**: Never use Flutter's `SegmentedButton`. Always use a custom **iOS Sliding Glass Pill Track (`LiquidGlassSegmentedControl`)** with a recessed translucent well (`BorderRadius.circular(16)`, zero outer border, zero divider lines) and a floating translucent thumb capsule.
- **Frosted Input Wells**: Never use `OutlineInputBorder` with solid grey strokes. Use filled frosted wells (`filled: true`, `BorderRadius.circular(14)`, `BorderSide.none`).
- **Transparent Frosted AppBars**: Every `AppBar` must set `backgroundColor: Colors.transparent`, `surfaceTintColor: Colors.transparent`, `scrolledUnderElevation: 0`.

## 3. Explicit Database Category Invariants (No String Guessing)
- NEVER infer food categories by matching strings like `"cup"`, `"glass"`, or `"bowl"` in `portion_size`.
- Every row in `foods` MUST store an explicit `food_category` column (`'rice_noodles'`, `'protein_mains'`, `'snacks_fruits'`, `'drinks'`) and `meal_slots` column (`'breakfast,lunch,afternoon_snack,dinner,late_snack'`).

## 4. Human-Intuitive Semantic Color Palette
- **Primary Brand & Protein (Sunset Orange)**: `Color(0xFFFF7E33)` (Dark) / `Color(0xFFEA580C)` (Light)
- **Carbohydrates (Golden Grain Yellow)**: `Color(0xFFFBBF24)` (Dark) / `Color(0xFFD97706)` (Light)
- **Fat (Crisp Sky Blue)**: `Color(0xFF38BDF8)` (Dark) / `Color(0xFF0284C7)` (Light)
- **Calories Burned / Fire Icon (Flame Coral Red)**: `Color(0xFFFF5A5F)` (Dark) / `Color(0xFFE11D48)` (Light)
- **Target / Goal Flag & Normal Status (Emerald Mint)**: `Color(0xFF34D399)` (Dark) / `Color(0xFF059669)` (Light)
- **Calories Eaten / Fork Icon (Warm Amber)**: `Color(0xFFF59E0B)` (Dark) / `Color(0xFFD97706)` (Light)
- **Workout Modal Summary Card**: Never use a flat solid green box. Use a translucent `GlassCard` with Flame Red (`#FF5A5F`) for Calories Burned, Golden Yellow (`#FBBF24`) for Duration, and Sky Blue (`#38BDF8`) for Est. Fat Burn.