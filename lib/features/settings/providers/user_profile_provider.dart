/// Role in Architecture: State Management (Riverpod — Settings Feature)
/// What it does: Loads/saves UserProfile in SharedPreferences and derives reactive
/// BMI, BMR, TDEE, and daily Target Calorie providers for Dashboard and Planner screens.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../models/user_profile.dart';

const String _profileKey = 'virgo_user_profile';

/// Whether a saved user profile exists in SharedPreferences.
final hasUserProfileProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.containsKey(_profileKey);
});

/// Reactive async notifier for the user profile, persisted via SharedPreferences.
class UserProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_profileKey);
    if (json != null && json.isNotEmpty) {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return UserProfile.fromMap(map);
    }
    return null;
  }

  /// Saves profile to SharedPreferences and updates state.
  Future<void> saveProfile(UserProfile profile) async {
    final hadProfile = state.asData?.value != null;
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(profile.toMap());
    await prefs.setString(_profileKey, json);
    state = AsyncValue.data(profile);
    // Only re-check root onboarding routing when moving from no-profile -> has-profile.
    if (!hadProfile) {
      ref.invalidate(hasUserProfileProvider);
    }
  }

  /// Updates profile using an immutable modifier function.
  Future<void> updateProfile(
    UserProfile Function(UserProfile current) modifier,
  ) async {
    final current = state.value;
    if (current == null) return;
    final updated = modifier(current);
    await saveProfile(updated);
  }

  /// Clears the profile from storage.
  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
    state = const AsyncValue.data(null);
    ref.invalidate(hasUserProfileProvider);
  }
}

final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfile?>(
  UserProfileNotifier.new,
);

// --- Derived Biometric Providers (Automatically recompute when userProfileProvider changes) ---

/// Current BMI value derived from the user profile.
final bmiProvider = Provider<double>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.value;
  if (profile == null) return 0.0;
  try {
    return BiometricCalculator.calculateBmi(
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
    );
  } catch (_) {
    return 0.0;
  }
});

/// Current BMI category derived from BMI and CalculationProfile.
final bmiCategoryProvider = Provider<BmiCategory>((ref) {
  final bmi = ref.watch(bmiProvider);
  final profile = ref.watch(userProfileProvider).value;
  return BiometricCalculator.getBmiCategoryForProfile(
    bmi,
    profile?.calculationProfile ?? CalculationProfile.asianStandard,
  );
});

/// BMR calculated using selected CalculationProfile (Henry Oxford, Mifflin-St Jeor, or Katch-McArdle).
final bmrProvider = Provider<double>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.value;
  if (profile == null) return 0.0;

  try {
    if ((profile.isAthlete ||
            profile.calculationProfile == CalculationProfile.athlete) &&
        profile.bodyFatPercentage != null &&
        profile.bodyFatPercentage! > 0) {
      final lbm = BiometricCalculator.calculateLeanBodyMass(
        weightKg: profile.weightKg,
        bodyFatPercentage: profile.bodyFatPercentage!,
      );
      return BiometricCalculator.calculateKatchMcArdleBmr(
        leanBodyMassKg: lbm,
      );
    }

    switch (profile.calculationProfile) {
      case CalculationProfile.asianStandard:
      case CalculationProfile.athlete:
        return BiometricCalculator.calculateHenryOxfordBmr(
          gender: profile.gender,
          age: profile.age,
          weightKg: profile.weightKg,
        );
      case CalculationProfile.globalWho:
        return BiometricCalculator.calculateMifflinStJeorBmr(
          gender: profile.gender,
          age: profile.age,
          weightKg: profile.weightKg,
          heightCm: profile.heightCm,
        );
    }
  } catch (_) {
    return 0.0;
  }
});

/// Total Daily Energy Expenditure = BMR * PAL.
final tdeeProvider = Provider<double>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.value;
  if (profile == null) return 0.0;
  final bmr = ref.watch(bmrProvider);
  return BiometricCalculator.calculateTdee(
    bmr: bmr,
    activityLevel: profile.activityLevel,
  );
});

/// Target daily calorie budget based on fitness goal.
final targetCaloriesProvider = Provider<double>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.value;
  if (profile == null) return 0.0;
  final tdee = ref.watch(tdeeProvider);
  return BiometricCalculator.calculateTargetCalories(
    tdee: tdee,
    goal: profile.goal,
  );
});
