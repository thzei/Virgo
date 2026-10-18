import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/biometric_calculator.dart';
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
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(profile.toMap());
    await prefs.setString(_profileKey, json);
    state = AsyncValue.data(profile);
    // Also invalidate hasUserProfileProvider so routing re-checks
    ref.invalidate(hasUserProfileProvider);
  }

  /// Updates profile with a modifier function.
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

// --- Derived Biometric Providers ---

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

/// Current MOH BMI category derived from BMI.
final bmiCategoryProvider = Provider<BmiCategory>((ref) {
  final bmi = ref.watch(bmiProvider);
  return BiometricCalculator.getMohBmiCategory(bmi);
});

/// BMR calculated using Henry Oxford (Casual) or Katch-McArdle (Athlete).
final bmrProvider = Provider<double>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  final profile = profileAsync.value;
  if (profile == null) return 0.0;

  try {
    if (profile.isAthlete && profile.bodyFatPercentage != null) {
      final lbm = BiometricCalculator.calculateLeanBodyMass(
        weightKg: profile.weightKg,
        bodyFatPercentage: profile.bodyFatPercentage!,
      );
      return BiometricCalculator.calculateKatchMcArdleBmr(
        leanBodyMassKg: lbm,
      );
    }
    return BiometricCalculator.calculateHenryOxfordBmr(
      gender: profile.gender,
      age: profile.age,
      weightKg: profile.weightKg,
    );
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
