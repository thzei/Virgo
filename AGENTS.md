# AGENTS.md — Offline Flutter Health & Nutrition Architecture

## 1. Antigravity Agent Directives (Low-Token & Bug-Free Enforcement)
- Response Density: Output only production-ready Dart code, atomic unified diffs, and precise file paths. Omit conversational filler and duplicate unchanged routines.
- Static Analysis Verification: Run `flutter analyze` immediately after generating code. Zero warnings and zero errors are permitted.
- Defensive Execution: Validate inputs prior to state mutation. Implement fallback guards for null or out-of-bound biometrics.
- State Immutability: Use immutable models with `@immutable` or `freezed`/copy patterns to prevent UI rendering desynchronization.

## 2. System Architecture & Offline Invariants
- Runtime Target: 100% Offline Single-User Local Mobile App (Flutter / Dart).
- Local Database Engine: SQLite via `sqflite` and `path`.
- Pre-seeded Assets: Bundle the Malaysian Food Composition Database (MyFCD) subset into `assets/db/preloaded_myfcd.db`[cite: 1].
- Asset Hydration: Copy `preloaded_myfcd.db` to the local application documents directory on first launch if uninitialized.
- Storage Management:
  - Food & Exercise logs: SQLite tables with indexed queries.
  - User Biometrics & State: Local encrypted key-value storage (`shared_preferences` or `hive`).
  - No Cloud Dependency: Provide manual local JSON/CSV export and import utilities using `path_provider` and `share_plus`.

## 3. Core Biometric & Nutrition Formulas
All calculations must strictly follow localized health frameworks:

- Body Mass Index (BMI)[cite: 1]:
  - Formula: BMI = Weight (kg) / [Height (m)]²[cite: 1].
  - Thresholds (Malaysian MOH Guidelines)[cite: 1]:
    - Underweight: < 18.5[cite: 1].
    - Normal: 18.5 – 22.9[cite: 1].
    - Overweight: 23.0 – 27.4[cite: 1].
    - Obese: >= 27.5[cite: 1].

- Basal Metabolic Rate (BMR)[cite: 1]:
  - Primary (Asian / Southeast Asian): Henry Oxford Equation[cite: 1].
    - Male (18–29): (15.057 * weightKg) + 692.2[cite: 1].
    - Male (30–59): (11.472 * weightKg) + 873.1[cite: 1].
    - Female (18–29): (14.818 * weightKg) + 486.6[cite: 1].
    - Female (30–59): (8.126 * weightKg) + 845.6[cite: 1].
  - Caucasian / General Secondary: Mifflin-St Jeor Equation[cite: 1].
  - Athletes (Global): Katch-McArdle Equation ($370 + [21.6 \times \text{LBM in kg}]$)[cite: 1].

- Total Daily Energy Expenditure (TDEE)[cite: 1]:
  - Formula: BMR * PAL Multiplier[cite: 1].
  - Physical Activity Levels (PAL)[cite: 1]:
    - Sedentary: 1.2[cite: 1].
    - Lightly Active: 1.375[cite: 1].
    - Moderately Active: 1.55[cite: 1].
    - Very Active: 1.725[cite: 1].

- Real-Time Activity Burn (MET Formula)[cite: 1]:
  - Formula: Burned Calories per Min = (MET * 3.5 * Weight in kg) / 200[cite: 1].
  - Fat Burn Reference: 1 gram body fat ≈ 7.7 Calories[cite: 1].

- Dynamic Calorie Balance Loop[cite: 1]:
  - Remaining Calories = Target Calories - Calories Eaten + Exercise Calories Burned[cite: 1].
  - Goal Calorie Adjustments:
    - Weight Loss: TDEE - (300 to 500 kcal)[cite: 1].
    - Weight Gain: TDEE + (300 to 500 kcal)[cite: 1].
    - Maintenance / Healthy Eating: Baseline TDEE calibrated to the "Suku Suku Separuh" (Quarter-Quarter-Half) plate architecture[cite: 1].

## 4. Database Schema Specifications
```sql
CREATE TABLE foods (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    portion_size TEXT NOT NULL,
    calories REAL NOT NULL,
    protein REAL NOT NULL,
    carbs REAL NOT NULL,
    fat REAL NOT NULL,
    is_custom INTEGER DEFAULT 0,
    dietary_tags TEXT -- Comma-separated: 'halal', 'vegetarian', 'lactose_free'[cite: 1]
);

CREATE TABLE activities (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    category TEXT NOT NULL,
    met_value REAL NOT NULL,
    target_focus TEXT -- 'muscle', 'stamina', 'balanced'[cite: 1]
);

CREATE TABLE daily_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    date TEXT NOT NULL, -- ISO-8601 YYYY-MM-DD
    type TEXT NOT NULL, -- 'food' or 'activity'
    item_id INTEGER,
    name TEXT NOT NULL,
    quantity_or_duration REAL NOT NULL,
    calories REAL NOT NULL,
    FOREIGN KEY(item_id) REFERENCES foods(id)
);
```
## 5. Input Validation Rules (Preventing Inaccurate Outputs)
- Height: 80 cm <= height <= 250 cm.

- Weight: 25 kg <= weight <= 300 kg.

- Age: 12 <= age <= 100.

- Calorie Inputs: 0 <= kcal <= 5000 per meal.

- Exercise Duration: 1 min <= duration <= 360 mins.

- Disallow NaN, infinite values, or unhandled nulls across all UI text fields.

### Configuration & Placement Options

* **Root Configuration (`AGENTS.md`):** Place the file at the project root (`<flutter-project>/AGENTS.md`). Antigravity automatically detects it and injects it into every session context.
* **Modular Rule (`.agents/rules/`):** If you prefer using Antigravity's structured rules directory, create `.agents/rules/offline_health.md` and add YAML frontmatter at the top:
  ```yaml
  ---
  trigger: always_on
  description: Offline Malaysian health and nutrition Flutter architecture rules
  ---