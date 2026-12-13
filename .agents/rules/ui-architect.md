# DESIGN.md — Neutral Carbon, Apple Matte Frosted Glass & Clean Database Architecture

## 1. True Neutral Carbon & Warm Stone Palette (90 / 8 / 2 Color Discipline)
- **Dark Mode (True Neutral Carbon):**
  * Layer 0 Canvas (`AmbientGlassBackground`): `Color(0xFF111112)` (solid neutral carbon — zero purple cast, zero background blobs)
  * Layer 1 Surface (`GlassCard`): `Color(0xFF1A1A1C)`
  * Layer 2 Recessed Well / Input / Track: `Color(0xFF242427)`
  * Hairline Divider / Card Edge: `Colors.white.withValues(alpha: 0.07)` (`0.75px`)
  * Primary / Secondary Text: `Color(0xFFF2F2F4)` / `Color(0xFF8E8E93)`
- **Light Mode (Warm Stone):**
  * Layer 0 Canvas (`AmbientGlassBackground`): `Color(0xFFF5F4F1)`
  * Layer 1 Surface (`GlassCard`): `Color(0xFFFFFFFF)`
  * Layer 2 Recessed Well / Input / Track: `Color(0xFFECEAE4)`
  * Hairline Divider / Card Edge: `Colors.black.withValues(alpha: 0.07)` (`0.75px`)
  * Primary / Secondary Text: `Color(0xFF18181B)` / `Color(0xFF71717A)`
- **90 / 8 / 2 Color Discipline:**
  * **Primary Brand Accent (1 Color):** Clean Ember Orange `Color(0xFFF97316)` (Dark) / `Color(0xFFEA580C)` (Light) used strictly for primary CTAs, active tab state, and key focus highlights.
  * **Data-Only Semantics:** Flame Red (`#EF4444`), Amber (`#EAB308`), Ember Orange (`#F97316`), Sky Blue (`#38BDF8`), and Emerald Mint (`#10B981`) live **only inside data visualizations** (progress bars, calorie ring, chart series, small status dots) — NEVER as loud card borders or colored card backgrounds.
  * **Tabular Numerals:** Apply `AppColors.tabularFigures` (`FontFeature.tabularFigures()`) on all live calorie, macro, biometric, BMI, and weight readouts.

## 2. Spatial Depth Rule & Grouped Hairline Lists
- **Flat Layer-1 Scrollable Content (`GlassCard`, `useBlur: false` default):** Scrollable cards use clean flat Layer-1 fills (`#1A1A1C` Dark / `#FFFFFF` Light) with subtle `0.75px` hairlines (`alpha: 0.07`), zero heavy shadows, and zero pixel noise.
- **Grouped Hairline Lists:** Multi-item directories (Daily Meal Slots, Meal Picker Food Library, Workouts Activity Library, Settings Sections, Summary Day Logs) belong inside ONE grouped Layer-1 `ClipRRect(borderRadius: BorderRadius.circular(18))` container separated internally by `0.75px` `HairlineDivider`s (`indent: 16, endIndent: 16`) with quiet uppercase `SectionHeaderLabel` headers above sections.
- **Clean Swipe-to-Remove (`Dismissible`):** Clip grouped `Dismissible` rows inside `ClipRRect(borderRadius: BorderRadius.circular(18))` with a flat Coral Red (`#EF4444`) `secondaryBackground` strip, white icon + `"Remove"` label, medium impact haptic, no redundant row trash button, and a matte SnackBar with an `"Undo"` action.
- **Symmetrical Unified Filter Architecture (Meals & Train):** Avoid horizontally scrolling filter chip strips. Both `FoodSearchScreen` and `LogActivityScreen` use `+ Custom` in the AppBar, a search bar + `Icons.tune_rounded` filter button (opening a `MatteFrostedSheet` with `Clear` / `Apply`), and a non-scrolling `Recommended | Recent | All` `LiquidGlassSegmentedControl`. Meals `+` button supports 1-tap `1.0x` quick-logging with Undo; Settings auto-saves discrete taps and numeric blur/submit cleanly without a manual save button.
- **Frosted Glass Strictly on Floating Overlays:** Apply `BackdropFilter(sigmaX: 22, sigmaY: 22)` + whisper-subtle `MatteNoiseTexture` grain (`0.018` Dark / `0.014` Light) + satin `SpecularRimPainter` ONLY on static floating overlays (`MetaballNavBar`, `MatteFrostedSheet`, `showMatteDialog`, scrolled `MatteFrostedAppBar`). NEVER place `BackdropFilter` inside scrolling `ListView` items.
- **Global Theme Consistency:** Explicitly override M3 `ColorScheme` surface containers to neutral tokens (preventing seed purple tints) and configure `SnackBarThemeData`, `DialogThemeData`, `BottomSheetThemeData`, and `InputDecorationTheme` (`BorderSide.none`) in `AppTheme`.

## 3. Controls, Repeatable Circular Reveal & Wide Stadium Liquid Drop Dock
- **NO Material `SegmentedButton`:** Always use `LiquidGlassSegmentedControl` (`260ms`, `Curves.easeOutCubic` sliding pill over Layer-2 well with `0.75px` hairline, haptics, and optional tap `Offset` forwarding).
- **Repeatable Telegram-Style Circular Reveal (`ThemeRevealOverlay`):**
  * Captures the outgoing root `RepaintBoundary` frame and animates an inverted expanding circle (`PathFillType.evenOdd`, `450ms`, `Curves.easeInOutCubic`) from tap coordinates on both the Dashboard Sun/Moon toggle and Settings theme picker (`themeAnimationDuration: Duration.zero` on `MaterialApp`).
  * Uses a monotonic generation token + `finally` cleanup (never a `dismissed` status listener) so switching themes works reliably across unlimited toggles.
- **Wide Stadium Slidable Taskbar (`MetaballNavBar`):**
  * 5 crisp 1-word tabs: `Today`, `Meals`, `Train`, `Stats`, `Settings`.
  * Generous floating pill (`margin: EdgeInsets.fromLTRB(12, 0, 12, 16)`, `height: 68`, `BorderRadius.circular(34)`) with a wide stadium active capsule (`width: (dockWidth / 5) - 6`, `height: 54`, `cornerRadius: 27`, clean Ember tint `alpha: 0.16` Dark / `0.14` Light, zero harsh outline).
  * Dual coupled springs render ONE closed continuous cubic-Bezier liquid drop silhouette (`_LiquidDropIndicatorPainter`): taps switch immediately, horizontal drags move the droplet (`hoveredIndex`) **without** switching pages until release (`onHorizontalDragEnd`), and cancels snap back cleanly.
- **Tactile Micro-Interactions:** Use `MattePressScale` (`0.97`, `130ms`) and `MatteSwipeDeleteBackground`.

## 4. Explicit Database & Biometric Invariants
- NEVER infer food categories by matching strings in `portion_size`; every food stores explicit `food_category` (`'rice_noodles'`, `'protein_mains'`, `'snacks_fruits'`, `'drinks'`) and `meal_slots`.
- **BMI Profile Parity:** Always evaluate BMI categories via `BiometricCalculator.getBmiCategoryForProfile(bmi, calculationProfile)` across both Dashboard (`BiometricSummaryCard`) and Summary (`WeightTrackingCard`).
