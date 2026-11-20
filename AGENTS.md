# AGENTS.md — Virgo: Offline Flutter Fitness & Diet Architecture (v2)

## 1. Antigravity Agent Directives
- Output production-ready Dart code and atomic diffs.
- Run `flutter analyze` and `flutter test` after changes. Zero warnings and zero errors permitted.
- Validate all user inputs before state mutation. Use immutable models (`@immutable` / `copyWith`).
- Avoid `withOpacity()` deprecation warnings in Flutter 3.27+; use `.withValues(alpha: ...)` or explicit ARGB hex colors.

## 2. System Architecture & Offline Invariants
- 100% Offline Single-User Local Mobile App (Flutter / Dart / Riverpod / SQLite `sqflite`).
- Food & Exercise Library: Pre-seeded in SQLite with 50% Global Fitness Staples and 50% Authentic Malaysian MyFCD dishes.
- Backup & Restore: Support picking any external `.json` file via `file_picker` or selecting from local saved backups, and use `ConflictAlgorithm.replace` inside a SQLite transaction during import.

## 3. Dual-Standard Biometric & Nutrition Engine
Never display raw equation names (`Henry Oxford`, `Mifflin-St Jeor`, `Katch-McArdle`, `Suku Suku Separuh`, `BMR x PAL`) on main UI cards. Put scientific explanations inside the Settings "Health & Calculation Guide" and First-Launch Onboarding Tour.

- Calculation Profiles (Selectable in Onboarding & Settings):
  1. **Standard (Asian Calibration)**:
     - BMR: Henry Oxford Equation (Male 18-29: `15.057*W + 692.2`; Male 30-59: `11.472*W + 873.1`; Female 18-29: `14.818*W + 486.6`; Female 30-59: `8.126*W + 845.6`).
     - BMI Normal Range: `18.5 – 22.9` (Overweight `23.0 – 27.4`, Obese `>= 27.5`).
  2. **International (Global WHO)**:
     - BMR: Mifflin-St Jeor (`10*W + 6.25*H - 5*Age + s`, where `s = +5` male, `-161` female).
     - BMI Normal Range: `18.5 – 24.9` (Overweight `25.0 – 29.9`, Obese `>= 30.0`).
  3. **Athlete (Lean Mass)**:
     - BMR: Katch-McArdle (`370 + 21.6 * LBM`).

- Macro Split Modes (No cultural slogans):
  - **Balanced Fitness**: `50% Carbs / 25% Protein / 25% Fat` (Label: `Balanced Split`).
  - **Muscle Focus**: `40% Carbs / 35% Protein / 25% Fat` (Label: `High Protein`).
  - **Stamina Focus**: `55% Carbs / 20% Protein / 25% Fat` (Label: `Endurance Split`).

## 4. Database Invariants
- Built-in categories in `activities` are `'Gym'`, `'Calisthenics'`, `'Cardio'`, `'Sports'`, and `'Yoga & Mobility'`, plus any custom categories added by the user. Deduplicate default activities by `name` on initialization.
- Every food in `foods` must include explicit `food_category` (`'rice_noodles'`, `'protein_mains'`, `'snacks_fruits'`, `'drinks'`), `meal_slots`, and `health_tier` (`1` = clean whole food, `2` = balanced everyday dish, `3` = indulgent treat). The Recommendation Engine must NEVER recommend `health_tier == 3` as a goal recommendation.