# Contributing to Virgo

Thank you for your interest in contributing to **Virgo**! Please follow the guidelines below so changes stay clean, offline-safe, and consistent with the codebase architecture.

---

## 1. Local Development Setup

```bash
git clone https://github.com/thzei/Virgo.git
cd Virgo
flutter pub get
flutter test
```

- **Flutter / Dart:** `Flutter 3.47+` / `Dart 3.13+`
- **Android Toolchain:** Compile/Target SDK 35+, Java 17

---

## 2. Architecture & Code Conventions

- **Feature-First Layering (`Data → Domain → Presentation`):**
  - Keep SQLite queries strictly inside [`lib/core/database/database_helper.dart`](lib/core/database/database_helper.dart) (never inside widget `build()` methods).
  - Keep calculations and rules pure inside `lib/core/utils/` and domain models.
  - Manage reactive UI state cleanly via **Riverpod** (`ref.watch` inside `build`, `ref.read` inside callbacks).
- **Immutability & Validation:**
  - Annotate state and domain models with `@immutable` and provide `copyWith` + value equality.
  - Validate user inputs before mutating state or persisting records.
- **UI & Performance Guardrails:**
  - Always use `.withValues(alpha: ...)` instead of deprecated `.withOpacity()`.
  - Never place `BackdropFilter` inside scrolling `ListView` / `SingleChildScrollView` items; keep frosted blur strictly on static floating overlays (navigation dock, AppBars, dialogs, bottom sheets).
  - Follow the **Neutral Carbon & Warm Stone** design tokens documented in [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md).
- **Documentation Integrity:**
  - Keep concise `/// Role in Architecture:` / `/// What it does:` file headers on new Dart files and preserve existing comments unless directly changed.

---

## 3. Pull Request Verification Checklist

Before opening a pull request, confirm all checks pass locally:

1. Zero `.withOpacity(` calls in `lib/`.
2. `flutter analyze` passes with **0 errors and 0 warnings**.
3. `flutter test` passes **100%** (add unit/widget tests for any new calculations, persistence logic, or UI interactions).
