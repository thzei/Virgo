# Contributing to Virgo

Thank you for helping improve **Virgo**! Because Virgo is a **100% offline** health and workout app, contributions should keep user data private, local storage reliable, and the interface smooth on mobile devices.

---

## 1. Ways to Contribute

- **Report a Bug:** Open an issue using the [Bug Report template](.github/ISSUE_TEMPLATE/bug_report.md) with reproduction steps, device/OS details, theme, and calculation profile.
- **Suggest a Feature:** Use the [Feature Request template](.github/ISSUE_TEMPLATE/feature_request.md) and explain how it fits Virgo's offline-first design.
- **Submit a Pull Request:** Fork the repository, create a focused branch, make your changes, and run the checks below before opening a PR.

---

## 2. Local Development Setup

### Prerequisites
- **Flutter SDK:** `3.47+` (`Dart 3.13+`)
- **Android Toolchain:** Compile & Target SDK `35+`, Java `17` (or Xcode for iOS)

### Setup Commands

```bash
# 1. Clone your fork and create a working branch
git clone https://github.com/thzei/Virgo.git
cd Virgo
git checkout -b feat/your-change

# 2. Install packages and run the existing test suite
flutter pub get
flutter test

# 3. Launch the app on a connected device or emulator
flutter run
```

---

## 3. Where Code Lives

Virgo uses a **Feature-First Layered Architecture (`Data → Domain → Presentation`)**:

- **Data (`lib/core/database/`, `lib/core/utils/backup_service.dart`):** SQLite schema, migrations, seed catalogs, and atomic JSON backup/restore.
- **Domain (`lib/core/utils/`, `lib/features/*/models/`):** Pure Dart biometric formulas, validation bounds, meal recommendations, and workout scaling—no Flutter `BuildContext` or UI code.
- **Presentation (`lib/features/*/`, `lib/core/widgets/`, `lib/core/theme/`):** Screens, modal sheets, Riverpod notifiers, and Neutral Carbon / Warm Stone UI components.

For a deeper walkthrough, see [`docs/FLUTTER_SE_GUIDE.md`](docs/FLUTTER_SE_GUIDE.md) and [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md).

---

## 4. Engineering & UI Guidelines

- **Keep SQLite out of UI widgets:** Put all queries and transactions inside [`lib/core/database/database_helper.dart`](lib/core/database/database_helper.dart) so screens stay testable and easy to read.
- **Prefer immutable models & validated inputs:** Mark domain/state models `@immutable` with `copyWith` and value equality, and validate numeric inputs before updating state or writing to SQLite.
- **Follow Riverpod conventions:** Use `ref.watch(...)` inside `build()` to react to state changes, and `ref.read(...)` inside callbacks (`onPressed`, `onDismissed`, `onSubmitted`).
- **Avoid deprecated color APIs:** Always use `.withValues(alpha: ...)` instead of `.withOpacity(...)` for Flutter `3.27+` compatibility.
- **Keep scrolling at 60fps:** Never place `BackdropFilter` inside `ListView` or `SingleChildScrollView` items. Reserve frosted blur for static floating overlays (navigation dock, AppBars, dialogs, and bottom sheets).
- **Respect biometric & nutrition invariants:**
  - Keep raw formula names (`Henry Oxford`, `Mifflin-St Jeor`, `Katch-McArdle`) inside Onboarding and the Health Guide—not on main dashboard cards.
  - Never recommend `health_tier == 3` treats in the meal recommender.
  - Always compute BMI categories through `BiometricCalculator.getBmiCategoryForProfile` so Dashboard and Stats stay consistent.
- **Document new files cleanly:** Add a brief `/// Role in Architecture:` and `/// What it does:` header to new Dart files, and preserve existing unrelated comments.

---

## 5. Pull Request Checklist

Run these checks locally before submitting your PR (they also run automatically in [Flutter CI](.github/workflows/flutter_ci.yml)):

```bash
flutter analyze
flutter test
```

Before requesting review, confirm:

1. Zero `.withOpacity(` calls exist in `lib/`.
2. `flutter analyze` passes with **0 errors and 0 warnings**.
3. `flutter test` passes **100%** (include unit or widget tests for new calculations, persistence changes, or UI behavior).
4. No network calls, telemetry, or cloud dependencies were introduced.
5. Changes align with the [Pull Request template](.github/PULL_REQUEST_TEMPLATE.md).

---

## Further Reading

- [`docs/FLUTTER_SE_GUIDE.md`](docs/FLUTTER_SE_GUIDE.md) — Architecture walkthrough & file map
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — Colors, frosted glass rules & shared widgets
- [`docs/HEALTH_AND_CALCULATIONS.md`](docs/HEALTH_AND_CALCULATIONS.md) — Biometric formulas, PAL scaling & MET references
