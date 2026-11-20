/// Role in Architecture: Domain Logic / Input Validation
/// What it does: Centralizes biometric and logging validation bounds (height,
/// weight, age, meal calories, exercise duration) shared across calculators and UI forms.
library;

/// Validation rules and safe range checks for all user-entered biometric and log values.
class Validators {
  Validators._();

  static const double minHeightCm = 80.0;
  static const double maxHeightCm = 250.0;
  static const double minWeightKg = 25.0;
  static const double maxWeightKg = 300.0;
  static const int minAge = 12;
  static const int maxAge = 100;
  static const double minCalorieMeal = 0.0;
  static const double maxCalorieMeal = 5000.0;
  static const int minExerciseMinutes = 1;
  static const int maxExerciseMinutes = 360;

  static bool isValidHeight(double? heightCm) {
    if (heightCm == null || heightCm.isNaN || heightCm.isInfinite) return false;
    return heightCm >= minHeightCm && heightCm <= maxHeightCm;
  }

  static bool isValidWeight(double? weightKg) {
    if (weightKg == null || weightKg.isNaN || weightKg.isInfinite) return false;
    return weightKg >= minWeightKg && weightKg <= maxWeightKg;
  }

  static bool isValidAge(int? age) {
    if (age == null) return false;
    return age >= minAge && age <= maxAge;
  }

  static bool isValidCalories(double? kcal) {
    if (kcal == null || kcal.isNaN || kcal.isInfinite) return false;
    return kcal >= minCalorieMeal && kcal <= maxCalorieMeal;
  }

  static bool isValidExerciseDuration(int? minutes) {
    if (minutes == null) return false;
    return minutes >= minExerciseMinutes && minutes <= maxExerciseMinutes;
  }
}
