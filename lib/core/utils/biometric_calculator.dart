/// Role in Architecture: Domain Logic / Biometric & Energy Engine
/// What it does: Computes BMI categories (Asian MOH & Global WHO), BMR equations
/// (Henry Oxford, Mifflin-St Jeor, Katch-McArdle), TDEE, MET burns, and calorie budgets.
library;

import '../../features/settings/models/user_profile.dart';
import 'validators.dart';

enum BmiCategory {
  underweight('Underweight', 'BMI < 18.5 (Risk of nutritional deficiency)'),
  normal('Normal', 'BMI 18.5 – 22.9 (Healthy range / Low risk)'),
  overweight(
    'Overweight',
    'BMI 23.0 – 27.4 (Increased risk of chronic disease)',
  ),
  obese(
    'Obese',
    'BMI ≥ 27.5 (High risk according to Asian Biometric Standard)',
  );

  final String label;
  final String description;
  const BmiCategory(this.label, this.description);
}

class BiometricCalculator {
  BiometricCalculator._();

  // Input validation bounds delegated to Validators (AGENTS.md bounds)
  static const double minHeightCm = Validators.minHeightCm;
  static const double maxHeightCm = Validators.maxHeightCm;
  static const double minWeightKg = Validators.minWeightKg;
  static const double maxWeightKg = Validators.maxWeightKg;
  static const int minAge = Validators.minAge;
  static const int maxAge = Validators.maxAge;
  static const double minCalorieMeal = Validators.minCalorieMeal;
  static const double maxCalorieMeal = Validators.maxCalorieMeal;
  static const int minExerciseMinutes = Validators.minExerciseMinutes;
  static const int maxExerciseMinutes = Validators.maxExerciseMinutes;

  // 1 gram body fat ≈ 7.7 kcal
  static const double kcalPerGramFat = 7.7;

  // Validation functions
  static bool isValidHeight(double? heightCm) =>
      Validators.isValidHeight(heightCm);

  static bool isValidWeight(double? weightKg) =>
      Validators.isValidWeight(weightKg);

  static bool isValidAge(int? age) => Validators.isValidAge(age);

  static bool isValidCalories(double? kcal) => Validators.isValidCalories(kcal);

  static bool isValidExerciseDuration(int? minutes) =>
      Validators.isValidExerciseDuration(minutes);

  /// Calculates Body Mass Index (BMI).
  /// Formula: Weight (kg) / [Height (m)]²
  static double calculateBmi({
    required double weightKg,
    required double heightCm,
  }) {
    if (!isValidWeight(weightKg)) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'Weight must be between $minWeightKg kg and $maxWeightKg kg.',
      );
    }
    if (!isValidHeight(heightCm)) {
      throw ArgumentError.value(
        heightCm,
        'heightCm',
        'Height must be between $minHeightCm cm and $maxHeightCm cm.',
      );
    }

    final heightMeters = heightCm / 100.0;
    final bmi = weightKg / (heightMeters * heightMeters);
    if (bmi.isNaN || bmi.isInfinite) return 0.0;
    return double.parse(bmi.toStringAsFixed(1));
  }

  /// Evaluates BMI category based on Malaysian Ministry of Health (MOH) Guidelines:
  /// - Underweight: < 18.5
  /// - Normal: 18.5 – 22.9
  /// - Overweight: 23.0 – 27.4
  /// - Obese: >= 27.5
  static BmiCategory getMohBmiCategory(double bmi) {
    if (bmi < 18.5) {
      return BmiCategory.underweight;
    } else if (bmi < 23.0) {
      return BmiCategory.normal;
    } else if (bmi < 27.5) {
      return BmiCategory.overweight;
    } else {
      return BmiCategory.obese;
    }
  }

  /// Evaluates BMI category based on Global WHO Guidelines:
  /// - Underweight: < 18.5
  /// - Normal: 18.5 – 24.9
  /// - Overweight: 25.0 – 29.9
  /// - Obese: >= 30.0
  static BmiCategory getWhoBmiCategory(double bmi) {
    if (bmi < 18.5) {
      return BmiCategory.underweight;
    } else if (bmi < 25.0) {
      return BmiCategory.normal;
    } else if (bmi < 30.0) {
      return BmiCategory.overweight;
    } else {
      return BmiCategory.obese;
    }
  }

  /// Evaluates BMI category consistently using the user's chosen [CalculationProfile].
  /// - Asian Standard: MOH cutoffs (Normal 18.5 – 22.9)
  /// - Global WHO & Athlete: WHO cutoffs (Normal 18.5 – 24.9)
  static BmiCategory getBmiCategoryForProfile(
    double bmi,
    CalculationProfile profile,
  ) {
    switch (profile) {
      case CalculationProfile.asianStandard:
        return getMohBmiCategory(bmi);
      case CalculationProfile.globalWho:
      case CalculationProfile.athlete:
        return getWhoBmiCategory(bmi);
    }
  }

  /// Primary BMR Equation for Asian / Southeast Asian populations: Henry Oxford Equation.
  /// - Male (18–29): (15.057 * weightKg) + 692.2
  /// - Male (30–59): (11.472 * weightKg) + 873.1
  /// - Female (18–29): (14.818 * weightKg) + 486.6
  /// - Female (30–59): (8.126 * weightKg) + 845.6
  /// Extended brackets (10-17 and >=60) follow standard Henry Oxford constants.
  static double calculateHenryOxfordBmr({
    required Gender gender,
    required int age,
    required double weightKg,
  }) {
    if (!isValidWeight(weightKg)) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'Weight must be between $minWeightKg kg and $maxWeightKg kg.',
      );
    }
    if (!isValidAge(age)) {
      throw ArgumentError.value(
        age,
        'age',
        'Age must be between $minAge and $maxAge.',
      );
    }

    double bmr;
    if (gender == Gender.male) {
      if (age < 18) {
        bmr = (17.686 * weightKg) + 658.2;
      } else if (age <= 29) {
        bmr = (15.057 * weightKg) + 692.2;
      } else if (age <= 59) {
        bmr = (11.472 * weightKg) + 873.1;
      } else {
        bmr = (11.711 * weightKg) + 587.7;
      }
    } else {
      if (age < 18) {
        bmr = (13.384 * weightKg) + 692.6;
      } else if (age <= 29) {
        bmr = (14.818 * weightKg) + 486.6;
      } else if (age <= 59) {
        bmr = (8.126 * weightKg) + 845.6;
      } else {
        bmr = (9.082 * weightKg) + 658.5;
      }
    }

    return double.parse(bmr.toStringAsFixed(1));
  }

  /// Caucasian / General Secondary: Mifflin-St Jeor Equation.
  /// - Male: (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5
  /// - Female: (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161
  static double calculateMifflinStJeorBmr({
    required Gender gender,
    required int age,
    required double weightKg,
    required double heightCm,
  }) {
    if (!isValidWeight(weightKg)) throw ArgumentError('Invalid weightKg');
    if (!isValidHeight(heightCm)) throw ArgumentError('Invalid heightCm');
    if (!isValidAge(age)) throw ArgumentError('Invalid age');

    final s = gender == Gender.male ? 5.0 : -161.0;
    final bmr = (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + s;
    return double.parse(bmr.toStringAsFixed(1));
  }

  /// Athletes (Global): Katch-McArdle Equation.
  /// BMR = 370 + [21.6 * Lean Body Mass in kg]
  static double calculateKatchMcArdleBmr({required double leanBodyMassKg}) {
    if (leanBodyMassKg <= 0 ||
        leanBodyMassKg.isNaN ||
        leanBodyMassKg.isInfinite) {
      throw ArgumentError('Invalid lean body mass');
    }
    final bmr = 370.0 + (21.6 * leanBodyMassKg);
    return double.parse(bmr.toStringAsFixed(1));
  }

  /// Lean Body Mass derivation helper.
  static double calculateLeanBodyMass({
    required double weightKg,
    required double bodyFatPercentage,
  }) {
    if (!isValidWeight(weightKg)) throw ArgumentError('Invalid weightKg');
    if (bodyFatPercentage < 0 || bodyFatPercentage > 100) {
      throw ArgumentError('Body fat percentage must be between 0 and 100');
    }
    final lbm = weightKg * (1.0 - (bodyFatPercentage / 100.0));
    return double.parse(lbm.toStringAsFixed(1));
  }

  /// Total Daily Energy Expenditure (TDEE).
  /// Formula: BMR * PAL Multiplier
  static double calculateTdee({
    required double bmr,
    required ActivityLevel activityLevel,
  }) {
    if (bmr <= 0 || bmr.isNaN || bmr.isInfinite) return 0.0;
    final tdee = bmr * activityLevel.palMultiplier;
    return double.parse(tdee.toStringAsFixed(1));
  }

  /// Real-Time Activity Burn (MET Formula):
  /// - Burned Calories per Min = (MET * 3.5 * Weight in kg) / 200
  /// - Total Burned = Burned Calories per Min * duration (minutes)
  static double calculateActivityBurn({
    required double metValue,
    required double weightKg,
    required int durationMinutes,
  }) {
    if (metValue <= 0 || metValue.isNaN || metValue.isInfinite) return 0.0;
    if (!isValidWeight(weightKg)) return 0.0;
    if (!isValidExerciseDuration(durationMinutes)) return 0.0;

    final caloriesPerMin = (metValue * 3.5 * weightKg) / 200.0;
    final totalCalories = caloriesPerMin * durationMinutes;
    return double.parse(totalCalories.toStringAsFixed(1));
  }

  /// Fat Burn Reference: 1 gram body fat ≈ 7.7 Calories.
  static double calculateFatBurnedGrams(double caloriesBurned) {
    if (caloriesBurned <= 0 ||
        caloriesBurned.isNaN ||
        caloriesBurned.isInfinite) {
      return 0.0;
    }
    return double.parse((caloriesBurned / kcalPerGramFat).toStringAsFixed(1));
  }

  /// Target Calorie Budget calculation based on fitness goal:
  /// - Weight Loss: TDEE - (300 to 500 kcal, default -400)
  /// - Weight Gain: TDEE + (300 to 500 kcal, default +400)
  /// - Maintenance: Baseline TDEE (Suku Suku Separuh calibrated)
  static double calculateTargetCalories({
    required double tdee,
    required FitnessGoal goal,
    double? customAdjustmentKcal,
  }) {
    if (tdee <= 0 || tdee.isNaN || tdee.isInfinite) return 0.0;

    double adjustment = goal.calorieAdjustment;
    if (customAdjustmentKcal != null &&
        !customAdjustmentKcal.isNaN &&
        !customAdjustmentKcal.isInfinite) {
      // Validate custom adjustment within 300 to 500 range
      if (goal == FitnessGoal.weightLoss) {
        adjustment = -customAdjustmentKcal.abs().clamp(300.0, 500.0);
      } else if (goal == FitnessGoal.weightGain) {
        adjustment = customAdjustmentKcal.abs().clamp(300.0, 500.0);
      } else {
        adjustment = 0.0;
      }
    }

    final target = (tdee + adjustment).clamp(500.0, 8000.0);
    return double.parse(target.toStringAsFixed(1));
  }

  /// Dynamic Calorie Balance Loop:
  /// Remaining Calories = Target Calories - Calories Eaten + Exercise Calories Burned
  static double calculateRemainingCalories({
    required double targetCalories,
    required double caloriesEaten,
    required double exerciseCaloriesBurned,
  }) {
    final remaining =
        targetCalories - caloriesEaten + exerciseCaloriesBurned;
    if (remaining.isNaN || remaining.isInfinite) return 0.0;
    return double.parse(remaining.toStringAsFixed(1));
  }
}
