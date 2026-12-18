<div align="center">

<img src="assets/icon/virgo_logo.png" width="96" alt="Virgo Logo" />

# Virgo

**100% Offline Fitness, Nutrition & Adaptive Workout Tracker**

[![Flutter CI](https://github.com/thzei/Virgo/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/thzei/Virgo/actions/workflows/flutter_ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.47%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![State](https://img.shields.io/badge/State-Riverpod%203-00B4D8)](https://riverpod.dev)
[![Storage](https://img.shields.io/badge/Storage-SQLite%20Offline-4479A1?logo=sqlite&logoColor=white)](https://pub.dev/packages/sqflite)
[![License: MIT](https://img.shields.io/badge/License-MIT-F97316.svg)](LICENSE)

</div>

---

Virgo is a privacy-first mobile fitness and diet tracker built with **Flutter**, **Riverpod**, and **SQLite**. Everything runs locally on your device—no accounts, no cloud sync, and no tracking. It pairs calibrated nutrition targets with a Global + Malaysian (`MyFCD`) food catalog and a 30-day workout plan that adapts to your activity level.

---

## Key Features

- **Personalized Calories & Biometrics**
  Choose between **Asian Standard (MOH)**, **Global (WHO)**, or **Athlete (Lean Mass)** profiles to calculate BMI thresholds, BMR, and daily calorie targets tailored to your body.

- **5-Slot Meal Tracking & Local Food Library**
  Plan meals across `Breakfast`, `Lunch`, `Afternoon Snack`, `Dinner`, and `Late Snack` using a pre-seeded 50/50 Global + Malaysian (`MyFCD`) food catalog. Log servings in one tap with Undo, create custom foods, and filter with built-in or custom dietary tags (`Halal`, `Vegetarian`, `Lactose Free`, and more).

- **Adaptive 30-Day Workout Program**
  Automatically scales weekly training days (`3–6 days/week`) and exercise volume to your Physical Activity Level (PAL). Includes a one-tap `Gentle (-25%)` day option, scheduled rest days, manual pauses (`0 kcal`), same-day completion locking, and 4 exercise loggers (`Distance`, `Strength & Reps`, `Rounds & Count`, `Yoga & Mobility`).

- **Progress & Analytics (`Stats`)**
  Review your progress across `Day`, `Week`, and `Month` views with a 7-day calorie balance chart, macro adherence tracking, an activity calendar, and Weight & BMI history.

- **Offline Privacy & JSON Backups**
  All meals, workouts, custom tags, and biometric logs stay in local SQLite storage. Export your full dataset as a `.json` file or restore from any backup inside a safe database transaction.

- **Calm Matte Glass UI**
  Switch between **Neutral Carbon** (Dark) and **Warm Stone** (Light) themes with smooth circular reveal transitions, a 5-tab floating navigation dock (`Today`, `Meals`, `Train`, `Stats`, `Settings`), swipe-to-remove rows with Undo, and tactile haptics.

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `3.47+` (with Dart `3.13+`)
- Android Studio / Android SDK (Compile & Target SDK `35+`, Java `17`) or Xcode for iOS

### Run Locally

```bash
# 1. Clone the repository
git clone https://github.com/thzei/Virgo.git
cd Virgo

# 2. Install packages
flutter pub get

# 3. Run on a connected device or emulator
flutter run
```

### Run Checks & Release Build

```bash
# Static analysis (must report 0 errors and 0 warnings)
flutter analyze

# Full unit and widget test suite
flutter test

# Build a release Android APK with split debug symbols
flutter build apk --release --split-debug-info=./build/app/outputs/symbols
```

---

## Architecture & Project Layout

Virgo follows a **Feature-First Layered Architecture (`Data → Domain → Presentation`)** with Unidirectional Data Flow (UDF):

```mermaid
flowchart LR
    UI["Presentation Layer<br/>Screens & Matte Glass UI"] -->|ref.read actions| Notifiers["State Management<br/>Riverpod AsyncNotifiers"]
    Notifiers -->|validates & computes| Domain["Domain Logic<br/>Calculators & Program Rules"]
    Notifiers -->|CRUD & transactions| Data["Data Layer<br/>SQLite & SharedPreferences"]
    Data -->|@immutable models| Notifiers
    Notifiers -->|ref.watch reactive state| UI
```

```text
Virgo/
├── .github/                  # GitHub Actions CI & Issue/PR templates
├── assets/
│   ├── db/                   # Preloaded MyFCD SQLite database
│   └── icon/                 # App & launcher icon assets
├── docs/                     # Architecture, Health Engine & Design System guides
├── lib/
│   ├── main.dart             # App entry point, ProviderScope & 5-tab navigation shell
│   ├── core/                 # SQLite helper, seed catalogs, themes, calculators & shared UI
│   └── features/
│       ├── onboarding/       # Welcome tour & initial biometric setup
│       ├── dashboard/        # Today's calorie ring, macros, workout plan & biometrics
│       ├── meals/            # 5 meal slots, food search/filters & custom food sheets
│       ├── workouts/         # PAL-adaptive 30-day program, exercise library & loggers
│       ├── summary/          # Day / Week / Month charts, macro adherence & weight logs
│       └── settings/         # Biometric profile, dietary tags, theme, backup & guide
└── test/                     # Unit & widget tests for calculators, models, UI & SQLite
```

---

## Tech Stack

| Layer | Packages & Tools |
| :--- | :--- |
| **Framework & Language** | Flutter `3.47+`, Dart `3.13+` (`@immutable` models, `sealed` classes) |
| **State Management** | `flutter_riverpod` |
| **Local Storage** | `sqflite`, `path`, `shared_preferences` |
| **Formatting & Backups** | `intl`, `file_picker`, `share_plus`, `path_provider` |
| **Testing & Linting** | `flutter_test`, `sqflite_common_ffi`, `flutter_lints` |

---

## Documentation

| Guide | What It Covers |
| :--- | :--- |
| [**`docs/HEALTH_AND_CALCULATIONS.md`**](docs/HEALTH_AND_CALCULATIONS.md) | BMR/TDEE equations, Asian vs. WHO BMI cutoffs, PAL scaling, macro splits & MET formulas |
| [**`docs/DESIGN_SYSTEM.md`**](docs/DESIGN_SYSTEM.md) | Neutral Carbon & Warm Stone tokens, GPU-safe frosted overlay rules & shared UI controls |
| [**`docs/FLUTTER_SE_GUIDE.md`**](docs/FLUTTER_SE_GUIDE.md) | Flutter & Riverpod walkthrough, SE principles, `lib/` map & end-to-end UDF trace |
| [**`CONTRIBUTING.md`**](CONTRIBUTING.md) | Local setup, code conventions, UI guardrails & PR verification checklist |

---

## Contributing

Contributions, bug reports, and feature ideas are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) before opening a pull request.

## License

This project is licensed under the **MIT License** — see [`LICENSE`](LICENSE) for details.
