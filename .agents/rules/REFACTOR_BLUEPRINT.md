# REFACTOR_BLUEPRINT.md — Virgo: Fitness & Diet Tracker

## 1. Architecture & Engineering Standards
- **Core Stack:** 100% offline, single-user Flutter/Dart app[cite: 69].
- **State & Pattern:** Riverpod (`flutter_riverpod`) with Unidirectional Data Flow (`Data -> Domain -> Presentation`), `@immutable` models, and `AsyncValue` error boundaries[cite: 69, 71].
- **Persistence:** SQLite (`sqflite`) for relational tables; `shared_preferences` for profile/theme/program state; `file_picker` + `share_plus` for external JSON backup/restore[cite: 20, 69, 71].
- **Quality Gates:** Zero warnings/errors on `flutter analyze`, 100% pass rate on `flutter test`, and strictly `.withValues(alpha: ...)` (never `.withOpacity()`)[cite: 69, 71].
- **Android Build:** Compile/Target SDK 35+, Java 17 Kotlin DSL, R8/ProGuard rules in `android/app/proguard-rules.pro`.

## 2. Target Feature-First Folder Structure (`lib/`)
Organize files by feature and layer so UI widgets never contain SQL queries or raw math:

lib/
├── main.dart                     # App shell, AmbientGlassBackground, Floating Pill Dock
├── core/
│   ├── database/                 # database_helper.dart, seed_foods.dart, seed_activities.dart
│   ├── theme/                    # app_theme.dart (Obsidian Dark, Warm Light, Semantic Colors)
│   ├── utils/                    # biometric_calculator.dart, backup_service.dart, validators.dart
│   └── widgets/                  # glass_card.dart (SpecularRimPainter), glass_segmented_control.dart
└── features/
    ├── dashboard/                # Calorie ring, nutrition summary, today's plan, biometrics
    ├── meals/                    # 5 meal slots, meal picker, serving sheet, custom food sheet
    ├── workouts/                 # PAL-adaptive 30-day program, activity library, exercise modals
    ├── summary/                  # Day / Week / Month views, bar charts, weight & BMI logs
    ├── onboarding/               # 3-slide intro carousel + initial biometric setup
    └── settings/                 # Profile editor, theme switcher, backup/restore, health guide

## 3. Database & Storage Invariants
- **Clean Re-Seeding:** On schema upgrade, wipe default rows (`WHERE is_custom = 0`) and deduplicate by `name` while preserving user-created items.
- **`foods` Table:** Must include explicit `food_category` (`rice_noodles`, `protein_mains`, `snacks_fruits`, `drinks`), `meal_slots`, `health_tier` (`1`=clean, `2`=everyday, `3`=treat), and `dietary_tags`[cite: 20, 69, 70].
  - *Rule:* Never guess food categories from `portion_size` strings[cite: 70]. Never recommend `health_tier == 3`[cite: 69].
- **`activities` Table:** Built-in categories (`Gym`, `Calisthenics`, `Cardio`, `Sports`, `Yoga & Mobility`) + custom categories; locked `exercise_mode` (`strength`, `distance`, `rounds`, `session`), `is_bodyweight`, and `met_value`[cite: 20, 69].
- **`daily_logs` & `weight_logs`:** Store clean item names (no `[Day X]` prefix). Wrap JSON restores in a SQLite transaction using `ConflictAlgorithm.replace`[cite: 69].

## 4. Core Domain Logic
- **Biometric Profiles** (Keep raw formula names strictly inside Onboarding & Health Guide)[cite: 69]:
  - **Asian:** Henry Oxford BMR + Normal BMI `18.5–22.9`[cite: 69].
  - **Global:** Mifflin-St Jeor BMR + Normal BMI `18.5–24.9`[cite: 69].
  - **Athlete:** Katch-McArdle BMR (Lean Body Mass) + Normal BMI `18.5–24.9`[cite: 69].
- **Energy & Macros:**
  - `TDEE = BMR * PAL` (`1.2`, `1.375`, `1.55`, `1.725`)[cite: 20]; `Burn/min = (MET * 3.5 * WeightKg) / 200`[cite: 20].
  - Splits: Balanced (`50C/25P/25F`), Muscle (`40C/35P/25F`), Stamina (`55C/20P/25F`)[cite: 69] — display as daily **gram targets**, not `% vs %`.
- **PAL-Adaptive 30-Day Program:**
  - Scale active days/week and volume by PAL (`1.2`: 3d/0.65x, `1.375`: 4d/0.85x, `1.55`: 5d/1.0x, `1.725`: 6d/1.25x).
  - Lock to max 1 completion per calendar date (`YYYY-MM-DD`).
  - Scheduled Rest Days check in at `0 kcal`; manual "Pause Today" logs `0 kcal` and keeps `currentDay` unchanged for tomorrow.
  - Checklist items start unchecked (`false`, no strikethrough) and strike through only when checked (`true`).
- **Validation Bounds:** Height `80–250 cm`, Weight `25–300 kg`, Age `12–100`, Meal `0–5000 kcal`, Duration `1–360 mins`[cite: 20].

## 5. Liquid Glass UI & Performance Rules
- **Themes:** Obsidian Dark (`#12141C`) & Warm Light (`#F3EFEA`) over static ambient radial glow (never pure `#000000` or `#FFFFFF`).
- **Optical Glass:** Use `0.9px` diagonal `SpecularRimPainter` gradient borders, borderless `LiquidGlassSegmentedControl` (no Material `SegmentedButton` checkmarks), and filled frosted input wells (`BorderSide.none`)[cite: 70, 71].
- **GPU Performance:** Apply `BackdropFilter(sigma: 16)` **only** to static overlays (floating pill dock with `extendBody: true`, transparent AppBars, modal sheets) — never inside `ListView.builder`[cite: 71].
- **Semantic Colors:** Burned/Fire (`#FF5A5F` Red), Carbs (`#FBBF24` Yellow), Protein/Primary (`#FF7E33` Orange), Fat (`#38BDF8` Blue), Target/Normal (`#34D399` Mint).
- **Layout Safety:** Vector icons only (zero emojis), `>= 48x48 dp` touch targets[cite: 71], `120px` bottom scroll padding to clear the floating dock, `85%` max height on tall bottom sheets, and `Expanded`/`Wrap` to prevent truncation[cite: 71].