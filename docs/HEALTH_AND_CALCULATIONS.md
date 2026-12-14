# Health Engine, Biometric Formulas & Training Reference

This document mirrors the scientific methodology built into [`HealthGuideScreen`](../lib/features/settings/health_guide_screen.dart), implemented across [`BiometricCalculator`](../lib/core/utils/biometric_calculator.dart), [`WorkoutCalculator`](../lib/features/workouts/models/activity_item.dart), [`WorkoutProgramGenerator`](../lib/features/workouts/models/workout_program.dart), and [`RecommendationEngine`](../lib/core/utils/recommendation_engine.dart).

---

## 1. Calculation Profiles (BMR & BMI Calibration)

Virgo supports three selectable calculation profiles in Onboarding and Settings so BMI thresholds and Basal Metabolic Rate (BMR) match the user's physiology:

| Profile | BMR Equation | Healthy BMI | Overweight BMI | Obese BMI | Best For |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Asian Standard** | Henry Oxford Equation | `18.5 – 22.9` | `23.0 – 27.4` | `>= 27.5` | Southeast Asian & Asian adults (MOH guidelines) |
| **Global (WHO)** | Mifflin-St Jeor Equation | `18.5 – 24.9` | `25.0 – 29.9` | `>= 30.0` | International WHO standard cutoffs |
| **Athlete** | Katch-McArdle Equation (with Body Fat %) | `18.5 – 24.9` | `25.0 – 29.9` | `>= 30.0` | Resistance trainees & muscular individuals |

### BMR Equations

- **Henry Oxford (Asian Standard)** — where $W$ is weight in `kg`:
  - Male `18–29`: $15.057 \times W + 692.2$
  - Male `30–59`: $11.472 \times W + 873.1$
  - Female `18–29`: $14.818 \times W + 486.6$
  - Female `30–59`: $8.126 \times W + 845.6$
- **Mifflin-St Jeor (Global WHO)** — where $W$ is weight (`kg`), $H$ is height (`cm`):
  - $\text{BMR} = (10 \times W) + (6.25 \times H) - (5 \times \text{Age}) + s$ ($s = +5$ male, $-161$ female)
- **Katch-McArdle (Athlete Lean Mass)**:
  - $\text{LBM} = W \times (1 - \text{BodyFat\%} / 100)$
  - $\text{BMR} = 370 + 21.6 \times \text{LBM}$

> Both the Home Biometrics strip ([`BiometricSummaryCard`](../lib/features/dashboard/widgets/biometric_summary_card.dart)) and Summary Weight tracker ([`WeightTrackingCard`](../lib/features/summary/widgets/weight_tracking_card.dart)) evaluate BMI status through `BiometricCalculator.getBmiCategoryForProfile` for strict consistency.

---

## 2. Daily Energy Balance & Macro Splits

### Total Daily Energy Expenditure (TDEE) & Target Budget
$$\text{TDEE} = \text{BMR} \times \text{PAL Multiplier}$$
$$\text{Remaining Calories} = \text{Target Calories} - \text{Calories Eaten} + \text{Exercise Burned}$$

| Fitness Goal | UI Label | Daily Target Adjustment | Macro Split (Carbs / Protein / Fat) | Focus |
| :--- | :--- | :---: | :---: | :--- |
| Maintenance | `Balanced` | `TDEE + 0 kcal` | `50% / 25% / 25%` (`Balanced Split`) | Metabolic stability & everyday health |
| Weight Gain | `Muscle` | `TDEE + 400 kcal` | `40% / 35% / 25%` (`High Protein`) | Lean hypertrophy & muscle recovery |
| Weight Loss | `Stamina` | `TDEE - 400 kcal` | `55% / 20% / 25%` (`Endurance Split`) | Sustainable deficit & aerobic fuel |

---

## 3. Physical Activity Level (PAL) & 30-Day Program Adaptation

Selecting a PAL level calibrates **both** daily TDEE and the **30-Day Progressive Workout Program**:

| Activity Level | PAL Multiplier | Active Days / Week | Volume Scale | Scheduled Recovery Pattern |
| :--- | :---: | :---: | :---: | :--- |
| **Sedentary** | `1.20` | 3 days/wk | `0.65x` | Even days + Sundays (never two heavy days in a row) |
| **Lightly Active** | `1.375` | 4 days/wk | `0.85x` | Alternating recovery rhythm (Days 3, 6, 7, 10, ...) |
| **Moderately Active** | `1.55` | 5 days/wk | `1.00x` | Mid-week + Sunday recovery (Days 4, 7, 11, 14, ...) |
| **Very Active** | `1.725` | 6 days/wk | `1.25x` | Weekly Sunday recovery (Days 7, 14, 21, 28) |

### Program Rules & Safeguards
- **Gentle Override**: Tapping `Gentle (-25%)` inside any day's checklist immediately lowers that day's sets/reps/duration by 25%.
- **Scheduled Rest vs. Manual Pause**: Scheduled rest days check in at `0 kcal`; pausing an active workout day keeps the user on the same day for tomorrow (`0 kcal` logged) rather than advancing or logging fake burn.
- **Strict Date Lock**: Completing a workout day locks progression until the next calendar day.

---

## 4. Exercise Energy Expenditure (MET Formulas)

Virgo computes real-time calorie burn from the clinical Metabolic Equivalent of Task (MET) formula:
$$\text{Burn (kcal/min)} = \frac{\text{MET} \times 3.5 \times \text{Weight (kg)}}{200}$$

1. **Distance (`Running`, `Walking`, `Cycling`)**: Auto-calculates speed (`km/h`) and pace (`min/km`) with dynamic MET scaling (`2.8` slow walk up to `13.5` fast run).
2. **Strength & Reps (`Gym`, `Calisthenics`)**: Splits active lifting time (`sets × reps × 3.5s` at high MET `6.0`) and rest intervals (`(sets - 1) × restSec` at recovery MET `1.5`), inheriting user bodyweight automatically when load is `0 kg`.
3. **Rounds & Count (`Jump Rope`, `Sports`)**: Rope cadence (`~110 skips/min` at `11.8 MET`) or sport match intensity (`4.5 MET` casual vs `7.0 MET` competitive).
4. **Timed Sessions (`Yoga & Mobility`)**: Duration-based session burn scaled dynamically by user bodyweight.
5. **Fat Oxidation Reference**: $1\text{ g body fat} \approx 7.7\text{ kcal}$.

---

## 5. Scientific References

1. **WHO Expert Consultation on Asian BMI** — *The Lancet (2004)*: [pubmed.ncbi.nlm.nih.gov/14726171](https://pubmed.ncbi.nlm.nih.gov/14726171/)
2. **Henry Oxford BMR Equations** — *Public Health Nutrition (2005)*: [pubmed.ncbi.nlm.nih.gov/16277825](https://pubmed.ncbi.nlm.nih.gov/16277825/)
3. **Mifflin-St Jeor Resting Energy Equation** — *Am J Clin Nutr (1990)*: [pubmed.ncbi.nlm.nih.gov/2305711](https://pubmed.ncbi.nlm.nih.gov/2305711/)
4. **Compendium of Physical Activities (METs)**: [pacompendium.com](https://pacompendium.com/)
5. **Malaysian Food Composition Database (MyFCD)** — *Ministry of Health Malaysia*: [myfcd.moh.gov.my](https://myfcd.moh.gov.my/)
