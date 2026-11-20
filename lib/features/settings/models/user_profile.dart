/// Role in Architecture: Domain Model (Settings Feature)
/// What it does: Defines the immutable UserProfile data class plus Gender,
/// CalculationProfile, ActivityLevel (PAL), and FitnessGoal enums.
library;

import 'package:flutter/foundation.dart';

enum Gender { male, female }

enum CalculationProfile {
  asianStandard('Asian Standard', 'Henry Oxford BMR & Asian BMI cutoffs'),
  globalWho('Global (WHO)', 'Mifflin-St Jeor BMR & WHO Global BMI cutoffs'),
  athlete('Athlete', 'Katch-McArdle BMR (using Lean Body Mass)');

  final String label;
  final String description;
  const CalculationProfile(this.label, this.description);
}

enum ActivityLevel {
  sedentary(1.2, 'Sedentary (little or no exercise)'),
  lightlyActive(1.375, 'Lightly Active (light exercise 1-3 days/week)'),
  moderatelyActive(1.55, 'Moderately Active (moderate exercise 3-5 days/week)'),
  veryActive(1.725, 'Very Active (hard exercise 6-7 days/week)');

  final double palMultiplier;
  final String description;
  const ActivityLevel(this.palMultiplier, this.description);
}

enum FitnessGoal {
  weightLoss(-400.0, 'Weight Loss (-400 kcal deficit)'),
  maintenance(0.0, 'Maintenance (Balanced Plate Split baseline)'),
  weightGain(400.0, 'Weight Gain (+400 kcal surplus)');

  final double calorieAdjustment;
  final String label;
  const FitnessGoal(this.calorieAdjustment, this.label);
}

/// Immutable user biometric & lifestyle profile persisted locally.
///
/// Using `@immutable` with `copyWith` ensures Riverpod detects profile changes
/// cleanly without mutating objects in place.
@immutable
class UserProfile {
  final Gender gender;
  final int age; // 12 <= age <= 100
  final double heightCm; // 80 <= height <= 250
  final double weightKg; // 25 <= weight <= 300
  final ActivityLevel activityLevel;
  final FitnessGoal goal;
  final double? bodyFatPercentage;
  final List<String> dietaryPreferences; // 'halal', 'vegetarian', 'lactose_free'
  final CalculationProfile calculationProfile;
  final bool isAthlete;

  const UserProfile({
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    this.activityLevel = ActivityLevel.sedentary,
    this.goal = FitnessGoal.maintenance,
    this.bodyFatPercentage,
    this.dietaryPreferences = const <String>[],
    this.calculationProfile = CalculationProfile.asianStandard,
    bool? isAthlete,
  }) : isAthlete = isAthlete ?? (calculationProfile == CalculationProfile.athlete);

  double get palMultiplier => activityLevel.palMultiplier;

  /// Returns a new [UserProfile] instance with only the specified fields changed.
  UserProfile copyWith({
    Gender? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    ActivityLevel? activityLevel,
    FitnessGoal? goal,
    double? bodyFatPercentage,
    List<String>? dietaryPreferences,
    CalculationProfile? calculationProfile,
    bool? isAthlete,
  }) {
    final effectiveProfile = calculationProfile ??
        (isAthlete != null
            ? (isAthlete
                ? CalculationProfile.athlete
                : CalculationProfile.asianStandard)
            : this.calculationProfile);
    final effectiveIsAthlete =
        isAthlete ?? (effectiveProfile == CalculationProfile.athlete);

    return UserProfile(
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goal: goal ?? this.goal,
      bodyFatPercentage: bodyFatPercentage ?? this.bodyFatPercentage,
      dietaryPreferences: dietaryPreferences ??
          List<String>.unmodifiable(this.dietaryPreferences),
      calculationProfile: effectiveProfile,
      isAthlete: effectiveIsAthlete,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gender': gender.name,
      'age': age,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel.name,
      'goal': goal.name,
      'body_fat_percentage': bodyFatPercentage,
      'dietary_preferences': dietaryPreferences.isEmpty
          ? null
          : dietaryPreferences.join(','),
      'calculation_profile': calculationProfile.name,
      'is_athlete': isAthlete ? 1 : 0,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final prefsRaw = map['dietary_preferences'] as String?;
    final prefs = prefsRaw != null && prefsRaw.trim().isNotEmpty
        ? prefsRaw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    CalculationProfile calcProfile = CalculationProfile.asianStandard;
    if (map['calculation_profile'] != null) {
      calcProfile = CalculationProfile.values.firstWhere(
        (e) => e.name == map['calculation_profile'],
        orElse: () => CalculationProfile.asianStandard,
      );
    } else if ((map['is_athlete'] as num?)?.toInt() == 1) {
      calcProfile = CalculationProfile.athlete;
    }

    return UserProfile(
      gender: Gender.values.firstWhere(
        (g) => g.name == map['gender'],
        orElse: () => Gender.male,
      ),
      age: (map['age'] as num).toInt(),
      heightCm: (map['height_cm'] as num).toDouble(),
      weightKg: (map['weight_kg'] as num).toDouble(),
      activityLevel: ActivityLevel.values.firstWhere(
        (e) => e.name == map['activity_level'],
        orElse: () => ActivityLevel.sedentary,
      ),
      goal: FitnessGoal.values.firstWhere(
        (e) => e.name == map['goal'],
        orElse: () => FitnessGoal.maintenance,
      ),
      bodyFatPercentage: (map['body_fat_percentage'] as num?)?.toDouble(),
      dietaryPreferences: prefs,
      calculationProfile: calcProfile,
      isAthlete: (map['is_athlete'] as num?)?.toInt() == 1 ||
          calcProfile == CalculationProfile.athlete,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          gender == other.gender &&
          age == other.age &&
          heightCm == other.heightCm &&
          weightKg == other.weightKg &&
          activityLevel == other.activityLevel &&
          goal == other.goal &&
          bodyFatPercentage == other.bodyFatPercentage &&
          listEquals(dietaryPreferences, other.dietaryPreferences) &&
          calculationProfile == other.calculationProfile &&
          isAthlete == other.isAthlete;

  @override
  int get hashCode =>
      gender.hashCode ^
      age.hashCode ^
      heightCm.hashCode ^
      weightKg.hashCode ^
      activityLevel.hashCode ^
      goal.hashCode ^
      bodyFatPercentage.hashCode ^
      Object.hashAll(dietaryPreferences) ^
      calculationProfile.hashCode ^
      isAthlete.hashCode;

  @override
  String toString() {
    return 'UserProfile(gender: $gender, age: $age, heightCm: $heightCm, weightKg: $weightKg, activityLevel: $activityLevel, goal: $goal, bodyFatPercentage: $bodyFatPercentage, dietaryPreferences: $dietaryPreferences, isAthlete: $isAthlete)';
  }
}
