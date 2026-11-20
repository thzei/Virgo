# FLUTTER_SE_GUIDE.md — Virgo Architecture & Beginner's Companion

Welcome to the **Virgo: Fitness and Diet Tracker** codebase! This guide connects Flutter & Riverpod idioms directly to core Software Engineering (SE) principles so anyone new to Flutter—or reviewing the project for a Software Engineering course—can navigate `lib/` confidently.

---

## 1. 5-Minute Flutter & Riverpod Crash Course

In Flutter, **everything you see on screen is a Widget** (a lightweight, immutable description of UI configuration). Here are the exact building blocks used throughout Virgo:

### A. `StatelessWidget` vs. `StatefulWidget`
- **`StatelessWidget`**: Use when a widget depends *only* on parameters passed into its constructor and never changes internally over time.
  - *Example in Virgo*: [`CalorieRingCard`](lib/features/dashboard/widgets/calorie_ring_card.dart) receives `target`, `consumed`, `burned`, and `remaining` via its constructor and renders the ring.
- **`StatefulWidget`**: Use when a widget manages short-lived, local UI state such as `TextEditingController`s, sliders, or checkboxes before saving.
  - *Example in Virgo*: [`AddCustomFoodDialog`](lib/features/meals/widgets/custom_food_sheet.dart) holds form controllers while the user types, or [`ProgramRoutineChecklistSheet`](lib/features/workouts/widgets/routine_checklist_sheet.dart) holds temporary checkbox booleans (`_checked`) and the `Gentle (-25%)` toggle before tapping Complete.

### B. `ConsumerWidget` & `ConsumerStatefulWidget` (Riverpod)
When a widget needs **shared application state** (like the user's biometric profile, today's meal/workout logs, or dark/light theme), swap `StatelessWidget` for **`ConsumerWidget`** or `StatefulWidget` for **`ConsumerStatefulWidget`**. That gives you a `WidgetRef ref` object to talk to Riverpod providers.

```dart
// Real example pattern from lib/main.dart (MyApp)
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. REACTIVE WATCH: Subscribes to themeModeProvider.
    // Whenever Obsidian / Warm Light changes, MaterialApp rebuilds automatically.
    final appThemeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appThemeMode.materialThemeMode,
      home: const _AppEntryPoint(),
    );
  }
}
```

### C. `ref.watch(...)` vs. `ref.read(...)` (Golden Rule)
- **Use `ref.watch(myProvider)` inside `build(...)`**: Subscribes the widget so Flutter automatically redraws when state changes.
- **Use `ref.read(myProvider.notifier).someAction()` inside callbacks (`onPressed`, `onDismissed`, `onSubmitted`)**: Reads the notifier *once* to execute an action without creating a build dependency.

```dart
// Inside LogMealScreen.build() -> WATCH state to redraw UI
final logState = ref.watch(dailyLogProvider);

// Inside an IconButton's onDelete callback -> READ notifier to trigger mutation
onDeleteLog: (id) {
  ref.read(dailyLogProvider.notifier).deleteLog(id);
}
```

### D. Immutability (`@immutable` + `copyWith`)
Rather than mutating fields in place (`profile.weightKg = 72.0;` ❌), Riverpod models and state classes are marked `@immutable` with `final` fields and a `copyWith(...)` method. Changing weight produces a **brand-new object** (`p.copyWith(weightKg: weight)` ✅). Because references change cleanly, Riverpod instantly knows which widgets must rebuild and bugs caused by aliasing vanish.
- *Examples*: `DailyLogState` in [`daily_log_provider.dart`](lib/features/meals/providers/daily_log_provider.dart), `UserProfile` in [`user_profile.dart`](lib/features/settings/models/user_profile.dart), and `WorkoutProgramState` in [`program_provider.dart`](lib/features/workouts/providers/program_provider.dart).

### E. Safe Async Rendering with `AsyncValue.when(...)`
Database queries and `SharedPreferences` reads are asynchronous. Riverpod's `AsyncNotifierProvider` / `FutureProvider` wraps results in `AsyncValue<T>`, forcing UI to handle all three states explicitly:

```dart
// Real example from lib/main.dart (_AppEntryPoint)
return hasProfile.when(
  loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
  error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
  data: (exists) => exists ? const MainNavigationScreen() : const OnboardingScreen(),
);
```

### F. Screen Navigation & Modal Bottom Sheets
- **Full-Screen Push (`Navigator.of(context).push`)**: Used when entering a dedicated sub-flow such as [`FoodSearchScreen`](lib/features/meals/meal_picker_screen.dart) or [`HealthGuideScreen`](lib/features/settings/health_guide_screen.dart).
- **Modal Bottom Sheets (`showModalBottomSheet`)**: Used for contextual quick inputs (serving multiplier in [`PortionMultiplierDialog`](lib/features/meals/widgets/serving_picker_sheet.dart), [`ExerciseLogSheet`](lib/features/workouts/widgets/exercise_log_sheet.dart), [`ProgramRoutineChecklistSheet`](lib/features/workouts/widgets/routine_checklist_sheet.dart)).

---

## 2. Software Engineering Theory Applied in Virgo

### 1. Layered Architecture (`Data -> Domain -> Presentation`)
Each module separates **how data is stored**, **what rules/formulas govern it**, and **how pixels are drawn**:
- **Data Layer**: SQLite CRUD & transactions in [`database_helper.dart`](lib/core/database/database_helper.dart), offline seed catalogs ([`seed_foods.dart`](lib/core/database/seed_foods.dart), [`seed_activities.dart`](lib/core/database/seed_activities.dart)), `@immutable` SQLite/JSON models (`FoodItem`, `DailyLog`, `Activity`, `UserProfile`, `WeightLog`), and JSON backup serialization ([`backup_service.dart`](lib/core/utils/backup_service.dart)).
- **Domain / Logic Layer**: Pure Dart business logic free of `BuildContext` and UI widgets — biometric equations & Asian/Global BMI cutoffs ([`biometric_calculator.dart`](lib/core/utils/biometric_calculator.dart)), range validation ([`validators.dart`](lib/core/utils/validators.dart)), calorie/workout MET math ([`activity_item.dart`](lib/features/workouts/models/activity_item.dart)), goal-aware meal recommender ([`recommendation_engine.dart`](lib/core/utils/recommendation_engine.dart)), and PAL-adaptive 30-day program scaling ([`workout_program.dart`](lib/features/workouts/models/workout_program.dart)).
- **Presentation Layer**: Feature screens, modals, Liquid Glass components, and Riverpod notifiers connecting UI events to Domain/Data operations.

### 2. Separation of Concerns (SoC)
- UI `build()` methods never contain raw SQL strings (`SELECT`, `INSERT`) or hardcoded metabolic formulas (`Henry Oxford`, `Mifflin-St Jeor`).
- Scientific explanations live exclusively inside the first-launch onboarding tour ([`onboarding_intro_carousel.dart`](lib/features/onboarding/widgets/onboarding_intro_carousel.dart)) and [`HealthGuideScreen`](lib/features/settings/health_guide_screen.dart), keeping everyday Dashboard cards clean and jargon-free.

### 3. High Cohesion & Low Coupling
- **Feature-First Organization (`lib/features/`)**: Everything for Meals (models, provider, screens, bottom sheets) sits together inside `lib/features/meals/`. You don't have to jump across three unrelated global folders to change one feature.
- **Cross-Cutting Reuse (`lib/core/`)**: Shared theme colors ([`app_colors.dart`](lib/core/theme/app_colors.dart)), Material themes ([`app_theme.dart`](lib/core/theme/app_theme.dart)), and optical glass wrappers ([`glass_card.dart`](lib/core/widgets/glass_card.dart), [`glass_segmented_control.dart`](lib/core/widgets/glass_segmented_control.dart)) live once in `core/` so semantic palette updates propagate everywhere.

### 4. Unidirectional Data Flow (UDF)
State flows in one predictable loop:
1. User taps a control in a **Widget** (Presentation).
2. Widget invokes a **Notifier method** via `ref.read(...)` (State Controller).
3. Notifier validates & delegates to **Domain / Data** (`BiometricCalculator`, `DatabaseHelper`).
4. Notifier emits a new **immutable state** (`state = ...`) or invalidates dependent providers.
5. Subscribed Widgets (`ref.watch`) redraw deterministically.

### 5. Database Integrity & Domain Invariants
- **No String Guessing**: Every food row carries explicit `food_category` (`rice_noodles`, `protein_mains`, `snacks_fruits`, `drinks`), `meal_slots`, and `health_tier` (`1`, `2`, or `3`). `RecommendationEngine.recommendFoodsForSlot` strictly excludes `health_tier == 3` treats.
- **Atomic Backup Restore**: `BackupService.restoreFromJson` runs inside a SQLite transaction using `ConflictAlgorithm.replace` so partial failures never corrupt local records.
- **PAL-Adaptive 30-Day Program**: `WorkoutProgramGenerator` dynamically schedules rest days and scales exercise sets/reps/distances by the user's PAL (`1.2`: 3d/wk @ 0.65x; `1.375`: 4d/wk @ 0.85x; `1.55`: 5d/wk @ 1.0x; `1.725`: 6d/wk @ 1.25x), enforces a strict 1-completion-per-date lock, logs `0 kcal` for rest/pause days, and keeps checklists unchecked until deliberately tapped.

### 6. Mobile GPU Performance Engineering (Liquid Glass)
- Real-time Gaussian blurs (`BackdropFilter(sigmaX: 16, sigmaY: 16)`) are expensive inside scrolling Android lists. Virgo applies `BackdropFilter` **strictly** to static floating overlays (the pill dock in [`lib/main.dart`](lib/main.dart) and modal bottom sheets), while scrolling items in `ListView.builder` ([`FoodListTile`](lib/features/meals/widgets/food_list_tile.dart), [`ActivityTile`](lib/features/workouts/widgets/workout_ui_helpers.dart)) use lightweight translucent surfaces and diagonal `SpecularRimPainter` strokes.

---

## 3. Refactored `lib/` Feature File Map

```text
lib/
├── main.dart                                # App startup, ProviderScope, AppTheme, MainNavigationScreen & Liquid Glass pill dock
├── core/
│   ├── database/
│   │   ├── database_helper.dart             # SQLite schema, migrations, deduplication, transactional backup & CRUD
│   │   ├── database_provider.dart           # Riverpod provider exposing DatabaseHelper.instance
│   │   ├── seed_activities.dart             # Default seeded workout catalog across 5 built-in categories
│   │   └── seed_foods.dart                  # Default seeded 50/50 Global + Malaysian MyFCD food catalog
│   ├── theme/
│   │   ├── app_colors.dart                  # Obsidian Dark (#12141C), Warm Light (#F3EFEA) & semantic color tokens
│   │   └── app_theme.dart                   # Light/Dark ThemeData (transparent AppBars, frosted InputDecoration)
│   ├── utils/
│   │   ├── backup_service.dart              # Offline JSON export, SAF folder picker save, and ConflictAlgorithm.replace restore
│   │   ├── biometric_calculator.dart        # Henry Oxford, Mifflin-St Jeor, Katch-McArdle BMR, BMI cutoffs & MET burn math
│   │   ├── recommendation_engine.dart       # Goal & slot-aware food recommender (filters dietary tags & excludes tier 3 treats)
│   │   └── validators.dart                  # Shared numeric bounds (height, weight, age, meal kcal, workout mins)
│   └── widgets/
│       ├── ambient_glass_background.dart    # Static radial ambient light backdrop under the 5-tab navigation stack
│       ├── glass_card.dart                  # SpecularRimPainter (0.9px diagonal rim) + translucent GlassCard container
│       └── glass_segmented_control.dart     # Borderless sliding-pill iOS-style segmented control
└── features/
    ├── onboarding/                          # First-launch 3-slide tour & initial biometric onboarding form
    │   ├── onboarding_screen.dart
    │   └── widgets/ (onboarding_intro_carousel.dart, onboarding_form_widgets.dart)
    ├── dashboard/                           # Daily energy home overview (ring, nutrition, today's plan, biometrics, workout logs)
    │   ├── dashboard_screen.dart
    │   └── widgets/ (calorie_ring_card.dart, today_nutrition_card.dart, today_workout_plan_card.dart, biometric_summary_card.dart, workout_log_item.dart)
    ├── meals/                               # Nutrition tracking, 5 meal slots, food library search & custom food creation
    │   ├── meals_screen.dart
    │   ├── meal_picker_screen.dart
    │   ├── models/ (food_item.dart, meal_slot.dart, daily_log.dart)
    │   ├── providers/ (daily_log_provider.dart)
    │   └── widgets/ (meal_slot_card.dart, food_list_tile.dart, serving_picker_sheet.dart, custom_food_sheet.dart)
    ├── workouts/                            # PAL-adaptive 30-day workout program, exercise library & mode-locked loggers
    │   ├── workouts_screen.dart
    │   ├── models/ (activity.dart, activity_item.dart, workout_program.dart, workout_program_templates.dart)
    │   ├── providers/ (activity_provider.dart, program_provider.dart)
    │   └── widgets/ (active_program_banner.dart, program_schedule_sheet.dart, routine_checklist_sheet.dart, exercise_log_sheet.dart, exercise_mode_forms.dart, edit_exercise_sheet.dart, custom_activity_sheet.dart, workout_ui_helpers.dart)
    ├── summary/                             # Historical analytics (Day strip, 7-day calorie chart, Month activity calendar, Weight/BMI)
    │   ├── summary_screen.dart
    │   ├── models/ (weight_log.dart)
    │   └── widgets/ (day_summary_view.dart, week_month_summary_view.dart, weekly_calorie_chart_card.dart, macro_adherence_card.dart, weight_tracking_card.dart)
    └── settings/                            # Biometric profile editor, Obsidian/Warm Light switcher, JSON backup & Health Guide
        ├── settings_screen.dart
        ├── health_guide_screen.dart
        ├── models/ (user_profile.dart)
        ├── providers/ (theme_provider.dart, user_profile_provider.dart)
        └── widgets/ (biometric_profile_card.dart, backup_restore_sheets.dart, health_guide_cards.dart)
```

---

## 4. End-to-End Walkthrough: Logging a Meal

To see every layer work together, follow what happens when a user logs **Breakfast**:

1. **User taps `+ Add` on Breakfast in [`MealsScreen`](lib/features/meals/meals_screen.dart)**:
   - `MealSlotSectionCard` invokes `onAddPressed`, calling `_openSearchForSlot(MealSlot.breakfast)`.
   - Flutter pushes [`FoodSearchScreen(mealSlot: MealSlot.breakfast)`](lib/features/meals/meal_picker_screen.dart) onto the navigation stack.

2. **Searching & Recommending ([`FoodSearchScreen`](lib/features/meals/meal_picker_screen.dart))**:
   - `_fetchFoods()` queries `DatabaseHelper.instance.searchFoods(...)` asynchronously (outside `build()`) applying dietary preference tags.
   - Because `'Recommended'` is the default category chip, `_computeDisplayedFoods` calls `RecommendationEngine.recommendFoodsForSlot(profile: effectiveProfile, slot: MealSlot.breakfast, allFoods: _foods)` ([`recommendation_engine.dart`](lib/core/utils/recommendation_engine.dart)), ranking breakfast-compatible whole/everyday foods while excluding `healthTier == 3`.

3. **Picking Servings ([`PortionMultiplierDialog`](lib/features/meals/widgets/serving_picker_sheet.dart))**:
   - Tapping a [`FoodListTile`](lib/features/meals/widgets/food_list_tile.dart) opens `PortionMultiplierDialog` as a frosted glass bottom sheet.
   - Local `_Stateful` state (`_servings` and `_slot`) live-scales calories, protein, carbs, and fat as the user taps `0.5x`–`2.0x` presets or the `-`/`+` stepper.

4. **Saving via Riverpod Notifier ([`DailyLogNotifier`](lib/features/meals/providers/daily_log_provider.dart))**:
   - Tapping `Log Meal` runs an event handler (not inside `build`):
     ```dart
     await ref.read(dailyLogProvider.notifier).addFoodLog(
       itemId: food.id,
       name: food.name,
       quantity: _servings,
       calories: double.parse(totalCalories.toStringAsFixed(1)),
       mealSlot: _slot,
     );
     ```
   - `addFoodLog` builds an `@immutable` `DailyLog(type: 'food', ...)` row, persists it to SQLite via `_db.insertDailyLog(log)` ([`database_helper.dart`](lib/core/database/database_helper.dart)), invalidates `recentFoodsProvider`, and calls `_loadTodayLogs()` to emit a fresh `DailyLogState`.

5. **Reactive Cross-Screen Rebuild (UDF Completion)**:
   - Every screen watching `dailyLogProvider`, `remainingCaloriesProvider`, or `todayMacroSummaryProvider` redraws automatically with zero manual callbacks:
     - [`LogMealScreen`](lib/features/meals/meals_screen.dart) updates Today's Nutrition Summary bar & the Breakfast card's item list and calorie subtotal.
     - [`DashboardScreen`](lib/features/dashboard/dashboard_screen.dart) updates the `CalorieRingCard` ("kcal remaining"), `Eaten` counter, and `TodayNutritionCard`.
     - [`AnalyticsScreen`](lib/features/summary/summary_screen.dart) listens to `dailyLogProvider` (`ref.listen(dailyLogProvider, ...)`) and reloads Day/Week/Month SQLite summaries immediately.
