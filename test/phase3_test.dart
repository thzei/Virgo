import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/backup_service.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/biometric_calculator.dart';
import 'package:virgo_fitness_and_diet_tracker/core/widgets/info_bubble_button.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/meal_picker_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/meal_slot.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/widgets/custom_food_sheet.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/theme_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/user_profile_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/settings_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/workouts_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 3 - Custom Meal Insertion & Macro Logic', () {
    test('Custom FoodItem model serializes is_custom = 1 and dietary tags', () {
      const customFood = FoodItem(
        id: 101,
        name: 'Homemade Protein Oats',
        portionSize: '1 bowl (200g)',
        calories: 350.0,
        protein: 28.0,
        carbs: 42.0,
        fat: 7.0,
        isCustom: true,
        dietaryTags: ['halal', 'vegetarian'],
      );

      final map = customFood.toMap();
      expect(map['is_custom'], equals(1));
      expect(map['dietary_tags'], equals('halal,vegetarian'));

      final restored = FoodItem.fromMap(map);
      expect(restored.isCustom, isTrue);
      expect(restored.dietaryTags, contains('halal'));
      expect(restored.dietaryTags, contains('vegetarian'));
      expect(restored.calories, equals(350.0));
    });

    test('Strict calorie and macro input validation rules', () {
      expect(BiometricCalculator.isValidCalories(-5.0), isFalse);
      expect(BiometricCalculator.isValidCalories(0.0), isTrue);
      expect(BiometricCalculator.isValidCalories(400.0), isTrue);
      expect(BiometricCalculator.isValidCalories(5000.0), isTrue);
      expect(BiometricCalculator.isValidCalories(5001.0), isFalse);
    });
  });

  group('Phase 3 - MET Workout Burn & Fat Loss Calculations', () {
    test('Calculates live burn for Brisk Walking (MET 3.8) at 70kg for 45 mins', () {
      // (3.8 * 3.5 * 70 / 200) * 45 = (931 / 200) * 45 = 4.655 * 45 = 209.475 -> 209.5 kcal
      final burn = BiometricCalculator.calculateActivityBurn(
        metValue: 3.8,
        weightKg: 70.0,
        durationMinutes: 45,
      );
      expect(burn, equals(209.5));

      // Fat burn: 209.5 / 7.7 = 27.207 -> 27.2 g
      final fatGrams = BiometricCalculator.calculateFatBurnedGrams(burn);
      expect(fatGrams, equals(27.2));
    });

    test('Calculates live burn for Weight Lifting (MET 5.0) at 80kg for 60 mins', () {
      // (5.0 * 3.5 * 80 / 200) * 60 = (1400 / 200) * 60 = 7.0 * 60 = 420.0 kcal
      final burn = BiometricCalculator.calculateActivityBurn(
        metValue: 5.0,
        weightKg: 80.0,
        durationMinutes: 60,
      );
      expect(burn, equals(420.0));
      expect(BiometricCalculator.calculateFatBurnedGrams(burn), equals(54.5));
    });

    test('Calculates live burn for Jogging (MET 7.0) at 65kg for 30 mins', () {
      // (7.0 * 3.5 * 65 / 200) * 30 = (1592.5 / 200) * 30 = 7.9625 * 30 = 238.875 -> 238.9 kcal
      final burn = BiometricCalculator.calculateActivityBurn(
        metValue: 7.0,
        weightKg: 65.0,
        durationMinutes: 30,
      );
      expect(burn, equals(238.9));
    });
  });

  group('Phase 3 - JSON Export & Import Serialization', () {
    test('BackupData roundtrips profile, custom foods, and daily logs losslessly', () {
      const profile = UserProfile(
        gender: Gender.male,
        age: 29,
        heightCm: 178.0,
        weightKg: 75.0,
        activityLevel: ActivityLevel.veryActive,
        goal: FitnessGoal.weightGain,
        dietaryPreferences: ['halal'],
        isAthlete: false,
      );

      const customFoods = [
        FoodItem(
          id: 1,
          name: 'Homemade Roti Jala',
          portionSize: '3 pieces',
          calories: 220.0,
          protein: 5.0,
          carbs: 35.0,
          fat: 6.0,
          isCustom: true,
          dietaryTags: ['halal'],
        ),
      ];

      const dailyLogs = [
        DailyLog(
          id: 10,
          date: '2026-10-18',
          type: 'food',
          name: 'Nasi Lemak with Sambal & Egg',
          quantityOrDuration: 1.0,
          calories: 400.0,
        ),
        DailyLog(
          id: 11,
          date: '2026-10-18',
          type: 'activity',
          name: 'Jogging (30 min)',
          quantityOrDuration: 30.0,
          calories: 238.9,
        ),
      ];

      final backup = BackupData(
        exportedAt: '2026-10-18T12:00:00Z',
        version: 1,
        profile: profile,
        customFoods: customFoods,
        dailyLogs: dailyLogs,
      );

      final jsonStr = backup.toJson();
      expect(jsonStr, contains('Homemade Roti Jala'));
      expect(jsonStr, contains('Jogging (30 min)'));
      expect(jsonStr, contains('weight_kg'));

      final restoredBackup = BackupData.fromJson(jsonStr);
      expect(restoredBackup.version, equals(1));
      expect(restoredBackup.profile, equals(profile));
      expect(restoredBackup.customFoods.length, equals(1));
      expect(restoredBackup.customFoods.first.name, equals('Homemade Roti Jala'));
      expect(restoredBackup.dailyLogs.length, equals(2));
      expect(restoredBackup.dailyLogs.first.calories, equals(400.0));
      expect(restoredBackup.dailyLogs.last.calories, equals(238.9));
    });
  });

  group('Phase 3 - UI Screen Rendering Tests', () {
    testWidgets('AddCustomFoodDialog renders all input fields and dietary checkboxes', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AddCustomFoodDialog()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Custom Food'), findsOneWidget);
      expect(find.text('Food Name *'), findsOneWidget);
      expect(find.text('Serving Size Description *'), findsOneWidget);
      expect(find.text('Calories (kcal) *'), findsOneWidget);
      expect(find.text('Protein (g) *'), findsOneWidget);
      expect(find.text('Carbohydrates (g) *'), findsOneWidget);
      expect(find.text('Fat (g) *'), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('Vegetarian'), findsOneWidget);
      expect(find.text('Save Food'), findsOneWidget);
    });

    testWidgets('FoodSearchScreen renders clean title, search, quick tabs, and unified filter sheet', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: FoodSearchScreen(mealSlot: MealSlot.breakfast)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Search foods...'), findsOneWidget);
      expect(find.text('Recommended'), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Food Category'), findsOneWidget);
      expect(find.text('Rice & Noodles'), findsOneWidget);
      expect(find.text('Dietary Preferences'), findsOneWidget);
      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('Vegetarian'), findsOneWidget);
      expect(find.text('Lactose Free'), findsOneWidget);
      expect(find.text('Clear Filters'), findsOneWidget);
      expect(find.text('Apply'), findsOneWidget);
    });

    testWidgets('LogActivityScreen renders search and workout tiles', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LogActivityScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Log Exercise'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('SettingsScreen renders Biometric Profile and Offline Backup cards', (tester) async {
      const profile = UserProfile(
        gender: Gender.female,
        age: 30,
        heightCm: 162.0,
        weightKg: 58.0,
        activityLevel: ActivityLevel.lightlyActive,
        goal: FitnessGoal.maintenance,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith(() => _TestSettingsUserProfileNotifier(profile)),
            dailyLogProvider.overrideWith(() => _TestSettingsDailyLogNotifier()),
          ],
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Biometric Profile'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Haptic Feedback'), findsOneWidget);
      expect(find.text('Offline Data Backup & Restore'), findsOneWidget);
      expect(find.text('Export JSON'), findsOneWidget);
      expect(find.text('Restore Data'), findsOneWidget);
      expect(find.text('Health & Calculation Guide'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsNothing);
      expect(find.text('Save Biometrics'), findsNothing);

      // Tapping an InfoBubbleButton opens its contextual bubble cleanly
      await tester.tap(find.byType(InfoBubbleButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Activity Level (PAL)'), findsOneWidget);

      // Dismiss bubble by tapping overlay barrier
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Tapping Male (from initial Female) auto-saves immediately and shows quiet Saved indicator
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();
      final savedOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Saved'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(savedOpacity.opacity, equals(1.0));
    });

    testWidgets(
      'SettingsScreen persists CalculationProfile and DietaryPreferences to SharedPreferences',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        const initialProfile = UserProfile(
          gender: Gender.male,
          age: 26,
          heightCm: 175.0,
          weightKg: 70.0,
          activityLevel: ActivityLevel.sedentary,
          goal: FitnessGoal.maintenance,
          calculationProfile: CalculationProfile.asianStandard,
        );
        SharedPreferences.setMockInitialValues({
          'virgo_user_profile': jsonEncode(initialProfile.toMap()),
        });

        final container = ProviderContainer(
          overrides: [
            dailyLogProvider.overrideWith(() => _TestSettingsDailyLogNotifier()),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: SettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Dietary Preferences section & chips render cleanly in Settings
        expect(find.text('Dietary Preferences'), findsOneWidget);
        expect(find.text('Halal'), findsOneWidget);
        expect(find.text('Vegetarian'), findsOneWidget);
        expect(find.text('Lactose Free'), findsOneWidget);
        expect(find.text('Custom'), findsOneWidget);

        // Toggle Halal & Vegetarian dietary tags -> persists immediately
        await tester.ensureVisible(find.text('Halal'));
        await tester.tap(find.text('Halal'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Vegetarian'));
        await tester.tap(find.text('Vegetarian'));
        await tester.pumpAndSettle();

        expect(
          container.read(userProfileProvider).asData?.value?.dietaryPreferences,
          equals(['halal', 'vegetarian']),
        );

        // Switch Asian -> Global and verify persistence + fresh container reload
        await tester.ensureVisible(find.text('Global'));
        await tester.tap(find.text('Global'));
        await tester.pumpAndSettle();
        expect(
          container.read(userProfileProvider).asData?.value?.calculationProfile,
          equals(CalculationProfile.globalWho),
        );

        // Switch Global -> Athlete (empty Body Fat %) -> back to Global (must NOT fail stale validator!)
        await tester.ensureVisible(find.text('Athlete'));
        await tester.tap(find.text('Athlete'));
        await tester.pumpAndSettle();
        expect(
          container.read(userProfileProvider).asData?.value?.calculationProfile,
          equals(CalculationProfile.athlete),
        );

        await tester.ensureVisible(find.text('Global'));
        await tester.tap(find.text('Global'));
        await tester.pumpAndSettle();
        expect(
          container.read(userProfileProvider).asData?.value?.calculationProfile,
          equals(CalculationProfile.globalWho),
        );

        // Switch to Athlete and enter Body Fat % -> auto-saves Katch-McArdle BMR immediately
        await tester.ensureVisible(find.text('Athlete'));
        await tester.tap(find.text('Athlete'));
        await tester.pumpAndSettle();

        final bfField = find.widgetWithText(
          TextFormField,
          'Body Fat % (for Lean Body Mass)',
        );
        await tester.ensureVisible(bfField);
        await tester.enterText(bfField, '18');
        await tester.pumpAndSettle();

        final savedAthlete = container.read(userProfileProvider).asData?.value;
        expect(savedAthlete?.calculationProfile, equals(CalculationProfile.athlete));
        expect(savedAthlete?.bodyFatPercentage, equals(18.0));
        expect(savedAthlete?.dietaryPreferences, equals(['halal', 'vegetarian']));
        // Katch-McArdle: 370 + 21.6 * (70 * (1 - 0.18)) = 370 + 21.6 * 57.4 = 1609.8
        expect(container.read(bmrProvider), equals(1609.8));

        // Fresh container reading from SharedPreferences must NOT revert
        final reloaded = ProviderContainer();
        addTearDown(reloaded.dispose);
        final loadedProfile = await reloaded.read(userProfileProvider.future);
        expect(loadedProfile?.calculationProfile, equals(CalculationProfile.athlete));
        expect(loadedProfile?.bodyFatPercentage, equals(18.0));
        expect(loadedProfile?.dietaryPreferences, equals(['halal', 'vegetarian']));

        // Verify Haptic Feedback switch toggles hapticsEnabledProvider cleanly
        final hapticsSwitch = find.byType(Switch);
        await tester.ensureVisible(hapticsSwitch);
        expect(container.read(hapticsEnabledProvider), isTrue);
        await tester.tap(hapticsSwitch);
        await tester.pumpAndSettle();
        expect(container.read(hapticsEnabledProvider), isFalse);
      },
    );
  });
}

class _TestSettingsUserProfileNotifier extends UserProfileNotifier {
  final UserProfile initialProfile;
  _TestSettingsUserProfileNotifier(this.initialProfile);

  @override
  Future<UserProfile?> build() async => initialProfile;
}

class _TestSettingsDailyLogNotifier extends DailyLogNotifier {
  @override
  DailyLogState build() => const DailyLogState(logs: []);
}
