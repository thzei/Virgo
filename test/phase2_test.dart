import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/biometric_calculator.dart';
import 'package:virgo_fitness_and_diet_tracker/features/dashboard/dashboard_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/onboarding/onboarding_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/user_profile_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 2 - Derived Biometric Providers', () {
    test('Calculates reactive metrics for Casual Male user', () async {
      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _TestUserProfileNotifier(
              const UserProfile(
                gender: Gender.male,
                age: 25,
                heightCm: 175.0,
                weightKg: 70.0,
                activityLevel: ActivityLevel.moderatelyActive,
                goal: FitnessGoal.weightLoss,
                isAthlete: false,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Await profile resolution
      await container.read(userProfileProvider.future);

      // BMI: 70 / 1.75^2 = 22.857 -> 22.9
      final bmi = container.read(bmiProvider);
      expect(bmi, equals(22.9));

      final category = container.read(bmiCategoryProvider);
      expect(category, equals(BmiCategory.normal));

      // BMR Henry Oxford Male 18-29: 15.057 * 70 + 692.2 = 1746.2
      final bmr = container.read(bmrProvider);
      expect(bmr, equals(1746.2));

      // TDEE: 1746.2 * 1.55 = 2706.6
      final tdee = container.read(tdeeProvider);
      expect(tdee, equals(2706.6));

      // Target Calories (Loss: TDEE - 400) = 2306.6
      final target = container.read(targetCaloriesProvider);
      expect(target, equals(2306.6));
    });

    test('Calculates reactive metrics for Athlete using Katch-McArdle', () async {
      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _TestUserProfileNotifier(
              const UserProfile(
                gender: Gender.female,
                age: 26,
                heightCm: 165.0,
                weightKg: 60.0,
                activityLevel: ActivityLevel.veryActive,
                goal: FitnessGoal.weightGain,
                bodyFatPercentage: 18.0,
                isAthlete: true,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(userProfileProvider.future);

      // LBM: 60 * (1 - 0.18) = 49.2 kg
      // Katch-McArdle: 370 + 21.6 * 49.2 = 370 + 1062.72 = 1432.7
      final bmr = container.read(bmrProvider);
      expect(bmr, equals(1432.7));

      // TDEE: 1432.7 * 1.725 = 2471.4
      final tdee = container.read(tdeeProvider);
      expect(tdee, equals(2471.4));

      // Target Calories (Gain: TDEE + 400) = 2871.4
      final target = container.read(targetCaloriesProvider);
      expect(target, equals(2871.4));
    });

    test('DailyLogState computes eaten, burned, and remaining calories', () {
      const logs = [
        DailyLog(
          id: 1,
          date: '2026-10-18',
          type: 'food',
          name: 'Nasi Lemak with Sambal & Egg',
          quantityOrDuration: 1.0,
          calories: 400.0,
        ),
        DailyLog(
          id: 2,
          date: '2026-10-18',
          type: 'food',
          name: 'Teh Tarik (1 cup)',
          quantityOrDuration: 1.0,
          calories: 140.0,
        ),
        DailyLog(
          id: 3,
          date: '2026-10-18',
          type: 'activity',
          name: 'Jogging',
          quantityOrDuration: 30.0,
          calories: 250.0,
        ),
      ];

      const state = DailyLogState(logs: logs);
      expect(state.totalCaloriesConsumed, equals(540.0));
      expect(state.totalCaloriesBurned, equals(250.0));
      expect(state.foodCount, equals(2));
      expect(state.activityCount, equals(1));
    });
  });

  group('Phase 2 - UI Rendering Tests', () {
    testWidgets('OnboardingScreen renders all form components', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify welcoming intro carousel on first launch with Virgo logo
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Personalized Daily Calories'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      // Advance past intro to biometric form
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Welcome to Virgo'), findsOneWidget);
      expect(find.text('Gender'), findsOneWidget);
      expect(find.text('Age'), findsOneWidget);
      expect(find.text('Height (cm)'), findsOneWidget);
      expect(find.text('Weight (kg)'), findsOneWidget);
      expect(find.text('Activity Level'), findsOneWidget);
      expect(find.text('Fitness Goal'), findsOneWidget);
      expect(find.text('Dietary Preferences'), findsOneWidget);
      expect(find.text('Calculation Profile'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.textContaining('Henry Oxford'), findsNothing);
      expect(find.textContaining('Mifflin-St Jeor'), findsNothing);
      expect(find.textContaining('Katch-McArdle'), findsNothing);
    });

    testWidgets('DashboardScreen renders summary cards with profile', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      const profile = UserProfile(
        gender: Gender.male,
        age: 28,
        heightCm: 175.0,
        weightKg: 70.0,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: FitnessGoal.maintenance,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith(
              () => _TestUserProfileNotifier(profile),
            ),
            dailyLogProvider.overrideWith(
              () => _TestDailyLogNotifier(const DailyLogState(logs: [])),
            ),
          ],
          child: const MaterialApp(
            home: DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Virgo'), findsOneWidget);
      expect(find.text('Daily Calorie Summary'), findsOneWidget);
      expect(find.text('Biometrics'), findsOneWidget);
      expect(find.text('Macro Breakdown'), findsOneWidget);
      expect(find.text('Log Meal'), findsAtLeastNWidgets(1));
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Log'), findsOneWidget);
    });
  });
}

class _TestUserProfileNotifier extends UserProfileNotifier {
  final UserProfile? initialProfile;
  _TestUserProfileNotifier(this.initialProfile);

  @override
  Future<UserProfile?> build() async => initialProfile;
}

class _TestDailyLogNotifier extends DailyLogNotifier {
  final DailyLogState initialState;
  _TestDailyLogNotifier(this.initialState);

  @override
  DailyLogState build() => initialState;
}
