---
trigger: always_on
description: Samsung Health & Mi Fitness inspired UI/UX design rules for Virgo Tracker
---

# UI/UX Architecture Rules (Samsung Health & Mi Fitness Reference)

## 1. Visual Hierarchy & Anti-Truncation Laws
- NEVER allow section titles (`Biometrics`, `Macro Adherence`, `Weight & BMI Tracker`) to truncate with `...`. Use responsive layouts, wrap badges to a secondary row or trailing compact chip, and keep titles on their own full-width header line if needed.
- NEVER display raw math formulas (`Remaining = Target - Eaten + Burned`, `BMR x PAL`) or academic citations (`Henry Oxford`, `Asian Standard`) on Dashboard or Analytics cards.
- In list cards (e.g., Activity Library), never place wide badges next to multi-word titles in a single cramped Row. Put category/mode tags in the subtitle row below the title so exercise names render cleanly on 1 line.

## 2. Color & Surface Tokens (AMOLED Dark Mode)
- Scaffold Background: `Color(0xFF090A0F)`
- Elevated Card Surface: `Color(0xFF151821)` with subtle border `Color(0xFF222634)` and `BorderRadius.circular(20)`
- Primary Accent (Green / Target): `Color(0xFF4ADE80)`
- Calorie / Food Accent (Orange): `Color(0xFFFB923C)`
- Exercise / Burn Accent (Cyan/Blue): `Color(0xFF38BDF8)`
- Primary Text: `Color(0xFFF8FAFC)` | Secondary Muted Text: `Color(0xFF94A3B8)`

## 3. Domain Interaction Invariants
- **Locked Exercise Modes**: Exercises must open strictly in their assigned `exercise_mode` (`strength`, `distance`, or `rounds`). Never show a `[Distance | Strength | Rounds]` switcher on a predefined exercise like Barbell Deadlift. Provide a small `Edit` icon button in the modal top-right only for customizing default sets/reps/rest or unit overrides.
- **Meals Tab Structure**: Default view shows Today's Calorie & Macro Progress (Samsung Health style Actual vs. Recommended bars) + the 5 Meal Slot summary cards (`Breakfast`, `Lunch`, `Afternoon Snack`, `Dinner`, `Late Snack`). Hide the raw food database list until the user taps `+` on a meal slot or activates the search bar.