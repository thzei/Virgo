import 'package:flutter_test/flutter_test.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/biometric_calculator.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';

void main() {
  group('BiometricCalculator - Validation', () {
    test('Height validation within 80 cm <= height <= 250 cm', () {
      expect(BiometricCalculator.isValidHeight(79.9), isFalse);
      expect(BiometricCalculator.isValidHeight(80.0), isTrue);
      expect(BiometricCalculator.isValidHeight(170.0), isTrue);
      expect(BiometricCalculator.isValidHeight(250.0), isTrue);
      expect(BiometricCalculator.isValidHeight(250.1), isFalse);
      expect(BiometricCalculator.isValidHeight(null), isFalse);
      expect(BiometricCalculator.isValidHeight(double.nan), isFalse);
      expect(BiometricCalculator.isValidHeight(double.infinity), isFalse);
    });

    test('Weight validation within 25 kg <= weight <= 300 kg', () {
      expect(BiometricCalculator.isValidWeight(24.9), isFalse);
      expect(BiometricCalculator.isValidWeight(25.0), isTrue);
      expect(BiometricCalculator.isValidWeight(70.0), isTrue);
      expect(BiometricCalculator.isValidWeight(300.0), isTrue);
      expect(BiometricCalculator.isValidWeight(300.1), isFalse);
      expect(BiometricCalculator.isValidWeight(null), isFalse);
      expect(BiometricCalculator.isValidWeight(double.nan), isFalse);
      expect(BiometricCalculator.isValidWeight(double.infinity), isFalse);
    });

    test('Age validation within 12 <= age <= 100', () {
      expect(BiometricCalculator.isValidAge(11), isFalse);
      expect(BiometricCalculator.isValidAge(12), isTrue);
      expect(BiometricCalculator.isValidAge(35), isTrue);
      expect(BiometricCalculator.isValidAge(100), isTrue);
      expect(BiometricCalculator.isValidAge(101), isFalse);
      expect(BiometricCalculator.isValidAge(null), isFalse);
    });

    test('Calorie validation within 0 <= kcal <= 5000', () {
      expect(BiometricCalculator.isValidCalories(-1.0), isFalse);
      expect(BiometricCalculator.isValidCalories(0.0), isTrue);
      expect(BiometricCalculator.isValidCalories(650.0), isTrue);
      expect(BiometricCalculator.isValidCalories(5000.0), isTrue);
      expect(BiometricCalculator.isValidCalories(5000.1), isFalse);
      expect(BiometricCalculator.isValidCalories(null), isFalse);
    });

    test('Exercise duration validation within 1 min <= duration <= 360 mins', () {
      expect(BiometricCalculator.isValidExerciseDuration(0), isFalse);
      expect(BiometricCalculator.isValidExerciseDuration(1), isTrue);
      expect(BiometricCalculator.isValidExerciseDuration(45), isTrue);
      expect(BiometricCalculator.isValidExerciseDuration(360), isTrue);
      expect(BiometricCalculator.isValidExerciseDuration(361), isFalse);
      expect(BiometricCalculator.isValidExerciseDuration(null), isFalse);
    });
  });

  group('BiometricCalculator - BMI & MOH Thresholds', () {
    test('Calculates BMI accurately: Weight / (Height in m)^2', () {
      // 70 kg, 175 cm (1.75 m) -> 70 / (1.75 * 1.75) = 22.857 -> 22.9
      final bmi = BiometricCalculator.calculateBmi(
        weightKg: 70.0,
        heightCm: 175.0,
      );
      expect(bmi, equals(22.9));
    });

    test('Identifies Malaysian MOH BMI categories accurately', () {
      // Underweight: < 18.5
      expect(BiometricCalculator.getMohBmiCategory(18.4), equals(BmiCategory.underweight));
      // Normal: 18.5 – 22.9
      expect(BiometricCalculator.getMohBmiCategory(18.5), equals(BmiCategory.normal));
      expect(BiometricCalculator.getMohBmiCategory(22.9), equals(BmiCategory.normal));
      // Overweight: 23.0 – 27.4
      expect(BiometricCalculator.getMohBmiCategory(23.0), equals(BmiCategory.overweight));
      expect(BiometricCalculator.getMohBmiCategory(27.4), equals(BmiCategory.overweight));
      // Obese: >= 27.5
      expect(BiometricCalculator.getMohBmiCategory(27.5), equals(BmiCategory.obese));
      expect(BiometricCalculator.getMohBmiCategory(32.0), equals(BmiCategory.obese));
    });
  });

  group('BiometricCalculator - BMR Equations', () {
    test('Henry Oxford Equation for Male (18-29)', () {
      // Formula: (15.057 * 70.0) + 692.2 = 1053.99 + 692.2 = 1746.19 -> 1746.2
      final bmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.male,
        age: 25,
        weightKg: 70.0,
      );
      expect(bmr, equals(1746.2));
    });

    test('Henry Oxford Equation for Male (30-59)', () {
      // Formula: (11.472 * 70.0) + 873.1 = 803.04 + 873.1 = 1676.14 -> 1676.1
      final bmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.male,
        age: 40,
        weightKg: 70.0,
      );
      expect(bmr, equals(1676.1));
    });

    test('Henry Oxford Equation for Female (18-29)', () {
      // Formula: (14.818 * 55.0) + 486.6 = 814.99 + 486.6 = 1301.59 -> 1301.6
      final bmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.female,
        age: 22,
        weightKg: 55.0,
      );
      expect(bmr, equals(1301.6));
    });

    test('Henry Oxford Equation for Female (30-59)', () {
      // Formula: (8.126 * 60.0) + 845.6 = 487.56 + 845.6 = 1333.16 -> 1333.2
      final bmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.female,
        age: 45,
        weightKg: 60.0,
      );
      expect(bmr, equals(1333.2));
    });

    test('Mifflin-St Jeor Equation', () {
      // Male 70kg, 175cm, 30yo: (10 * 70) + (6.25 * 175) - (5 * 30) + 5 = 700 + 1093.75 - 150 + 5 = 1648.75 -> 1648.8
      final maleBmr = BiometricCalculator.calculateMifflinStJeorBmr(
        gender: Gender.male,
        age: 30,
        weightKg: 70.0,
        heightCm: 175.0,
      );
      expect(maleBmr, equals(1648.8));

      // Female 60kg, 160cm, 30yo: (10 * 60) + (6.25 * 160) - (5 * 30) - 161 = 600 + 1000 - 150 - 161 = 1289.0
      final femaleBmr = BiometricCalculator.calculateMifflinStJeorBmr(
        gender: Gender.female,
        age: 30,
        weightKg: 60.0,
        heightCm: 160.0,
      );
      expect(femaleBmr, equals(1289.0));
    });

    test('Katch-McArdle Equation with LBM', () {
      // 70kg at 20% body fat -> LBM = 56kg -> 370 + (21.6 * 56) = 370 + 1209.6 = 1579.6
      final lbm = BiometricCalculator.calculateLeanBodyMass(
        weightKg: 70.0,
        bodyFatPercentage: 20.0,
      );
      expect(lbm, equals(56.0));
      final bmr = BiometricCalculator.calculateKatchMcArdleBmr(leanBodyMassKg: lbm);
      expect(bmr, equals(1579.6));
    });
  });

  group('BiometricCalculator - TDEE, Activity Burn & Balance', () {
    test('Calculates TDEE using PAL multipliers correctly', () {
      const bmr = 1500.0;
      expect(BiometricCalculator.calculateTdee(bmr: bmr, activityLevel: ActivityLevel.sedentary), equals(1800.0));
      expect(BiometricCalculator.calculateTdee(bmr: bmr, activityLevel: ActivityLevel.lightlyActive), equals(2062.5));
      expect(BiometricCalculator.calculateTdee(bmr: bmr, activityLevel: ActivityLevel.moderatelyActive), equals(2325.0));
      expect(BiometricCalculator.calculateTdee(bmr: bmr, activityLevel: ActivityLevel.veryActive), equals(2587.5));
    });

    test('Real-time MET Activity Burn formula', () {
      // Formula: (MET * 3.5 * weightKg) / 200 * durationMinutes
      // Badminton (MET 4.5), 70kg, 60 minutes: (4.5 * 3.5 * 70) / 200 * 60 = 1102.5 / 200 * 60 = 5.5125 * 60 = 330.75 -> 330.8
      final burn = BiometricCalculator.calculateActivityBurn(
        metValue: 4.5,
        weightKg: 70.0,
        durationMinutes: 60,
      );
      expect(burn, equals(330.8));
    });

    test('Fat Burn reference: 1g body fat ≈ 7.7 kcal', () {
      // 385 kcal burned -> 385 / 7.7 = 50.0 g fat burned
      final grams = BiometricCalculator.calculateFatBurnedGrams(385.0);
      expect(grams, equals(50.0));
    });

    test('Dynamic Calorie Balance Loop and Target Calories', () {
      const tdee = 2000.0;
      // Target Calories
      expect(BiometricCalculator.calculateTargetCalories(tdee: tdee, goal: FitnessGoal.weightLoss), equals(1600.0));
      expect(BiometricCalculator.calculateTargetCalories(tdee: tdee, goal: FitnessGoal.maintenance), equals(2000.0));
      expect(BiometricCalculator.calculateTargetCalories(tdee: tdee, goal: FitnessGoal.weightGain), equals(2400.0));

      // Dynamic balance: target - eaten + burned
      // Target 2000, eaten 1500, burned 300 -> 2000 - 1500 + 300 = 800 remaining
      final remaining = BiometricCalculator.calculateRemainingCalories(
        targetCalories: 2000.0,
        caloriesEaten: 1500.0,
        exerciseCaloriesBurned: 300.0,
      );
      expect(remaining, equals(800.0));
    });
  });
}
