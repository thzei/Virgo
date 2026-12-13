import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/core/database/database_helper.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/backup_service.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/biometric_calculator.dart';
import 'package:virgo_fitness_and_diet_tracker/core/widgets/metaball_nav_bar.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/user_profile_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/summary/models/weight_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/summary/summary_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/summary/widgets/weight_tracking_card.dart';
import 'package:virgo_fitness_and_diet_tracker/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseHelper.instance;
    await db.clearAllLogs();
    await db.clearAllWeightLogs();
  });

  group('Phase 4 - 7-Day Log Grouping & Macro Calculations', () {
    test('getSummariesForLastDays returns continuous 7 days with correct net calories', () async {
      final db = DatabaseHelper.instance;
      final refDate = DateTime(2026, 10, 18);

      // Insert log on 2026-10-18 (day 7)
      await db.insertDailyLog(
        const DailyLog(
          date: '2026-10-18',
          type: 'food',
          name: 'Nasi Lemak',
          quantityOrDuration: 1.0,
          calories: 400.0,
        ),
      );
      await db.insertDailyLog(
        const DailyLog(
          date: '2026-10-18',
          type: 'activity',
          name: 'Jogging',
          quantityOrDuration: 30.0,
          calories: 200.0,
        ),
      );

      // Insert log on 2026-10-16 (day 5)
      await db.insertDailyLog(
        const DailyLog(
          date: '2026-10-16',
          type: 'food',
          name: 'Chicken Rice',
          quantityOrDuration: 1.0,
          calories: 600.0,
        ),
      );

      final summaries = await db.getSummariesForLastDays(7, refDate);
      expect(summaries.length, equals(7));

      // Day 1 should be 2026-10-12, Day 7 should be 2026-10-18
      expect(summaries.first.date, equals('2026-10-12'));
      expect(summaries.last.date, equals('2026-10-18'));

      // Check day 7 (2026-10-18): 400 eaten, 200 burned, 200 net
      final day7 = summaries.last;
      expect(day7.caloriesEaten, equals(400.0));
      expect(day7.caloriesBurned, equals(200.0));
      expect(day7.netCalories, equals(200.0));
      expect(day7.foodCount, equals(1));
      expect(day7.activityCount, equals(1));

      // Check day 5 (2026-10-16): 600 eaten, 0 burned, 600 net
      final day5 = summaries.firstWhere((s) => s.date == '2026-10-16');
      expect(day5.caloriesEaten, equals(600.0));
      expect(day5.caloriesBurned, equals(0.0));
      expect(day5.netCalories, equals(600.0));

      // Check missing day (2026-10-17) has zeroed values
      final day6 = summaries.firstWhere((s) => s.date == '2026-10-17');
      expect(day6.caloriesEaten, equals(0.0));
      expect(day6.caloriesBurned, equals(0.0));
      expect(day6.netCalories, equals(0.0));
      expect(day6.foodCount, equals(0));
    });

    test('getMacroSummaryBetweenDates computes macro split and protects against zero division', () async {
      final db = DatabaseHelper.instance;

      // 1. Zero division test on empty database
      final emptySummary = await db.getMacroSummaryBetweenDates('2026-10-01', '2026-10-18');
      expect(emptySummary.carbsPercent, equals(0.0));
      expect(emptySummary.proteinPercent, equals(0.0));
      expect(emptySummary.fatPercent, equals(0.0));
      expect(emptySummary.totalCarbsGrams, equals(0.0));

      // 2. Insert custom food item with known macros
      final foodId = await db.insertFood(
        const FoodItem(
          name: 'Balanced Meal',
          portionSize: '1 serving',
          calories: 500.0,
          protein: 25.0, // 25g * 4 = 100 kcal (20%)
          carbs: 62.5,   // 62.5g * 4 = 250 kcal (50%)
          fat: 16.67,    // 16.67g * 9 = 150 kcal (30%)
          isCustom: true,
        ),
      );

      // Log 1 serving
      await db.insertDailyLog(
        DailyLog(
          date: '2026-10-18',
          type: 'food',
          itemId: foodId,
          name: 'Balanced Meal',
          quantityOrDuration: 1.0,
          calories: 500.0,
        ),
      );

      final macroSummary = await db.getMacroSummaryBetweenDates('2026-10-18', '2026-10-18');
      expect(macroSummary.totalProteinGrams, equals(25.0));
      expect(macroSummary.totalCarbsGrams, equals(62.5));
      expect(macroSummary.carbsPercent, closeTo(50.0, 0.5));
      expect(macroSummary.proteinPercent, closeTo(20.0, 0.5));
      expect(macroSummary.fatPercent, closeTo(30.0, 0.5));
    });
  });

  group('Phase 4 - Weight Logging & MOH Biometric Recalculations', () {
    test('insertWeightLog and getWeightLogs retrieve entries in descending date order', () async {
      final db = DatabaseHelper.instance;

      await db.insertWeightLog(const WeightLog(date: '2026-10-10', weightKg: 72.0));
      await db.insertWeightLog(const WeightLog(date: '2026-10-15', weightKg: 71.0));
      await db.insertWeightLog(const WeightLog(date: '2026-10-18', weightKg: 70.2));

      final logs = await db.getWeightLogs();
      expect(logs.length, equals(3));
      expect(logs[0].date, equals('2026-10-18'));
      expect(logs[0].weightKg, equals(70.2));
      expect(logs[1].date, equals('2026-10-15'));
      expect(logs[2].date, equals('2026-10-10'));
    });

    test('Weight updates recalculate Malaysian MOH BMI category and Henry Oxford BMR', () {
      const height = 170.0; // cm

      // 1. Initial weight 70 kg -> Overweight per Malaysian MOH (>= 23.0 and < 27.5)
      final initialBmi = BiometricCalculator.calculateBmi(weightKg: 70.0, heightCm: height);
      expect(initialBmi, equals(24.2));
      expect(BiometricCalculator.getMohBmiCategory(initialBmi), equals(BmiCategory.overweight));

      // 2. Updated weight 64 kg -> Normal per Malaysian MOH (18.5 - 22.9)
      final updatedBmi = BiometricCalculator.calculateBmi(weightKg: 64.0, heightCm: height);
      expect(updatedBmi, equals(22.1));
      expect(BiometricCalculator.getMohBmiCategory(updatedBmi), equals(BmiCategory.normal));

      // 3. Henry Oxford BMR for Male (18-29): (15.057 * weight) + 692.2
      final initialBmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.male,
        age: 25,
        weightKg: 70.0,
      );
      // (15.057 * 70) + 692.2 = 1053.99 + 692.2 = 1746.19 -> 1746.2
      expect(initialBmr, closeTo(1746.2, 0.2));

      final updatedBmr = BiometricCalculator.calculateHenryOxfordBmr(
        gender: Gender.male,
        age: 25,
        weightKg: 64.0,
      );
      // (15.057 * 64) + 692.2 = 963.648 + 692.2 = 1655.85 -> 1655.8
      expect(updatedBmr, closeTo(1655.8, 0.2));
      expect(updatedBmr < initialBmr, isTrue);
    });
  });

  group('Phase 4 - Defensive Parsing & Transaction Safety', () {
    test('BackupService.restoreFromJson throws FormatException on invalid or corrupted JSON', () async {
      final db = DatabaseHelper.instance;

      // 1. Invalid syntax
      expect(
        () async => await BackupService.restoreFromJson(
          jsonStr: '{ corrupted_payload: missing_quotes ',
          db: db,
        ),
        throwsA(isA<FormatException>()),
      );

      // 2. Array instead of JSON map
      expect(
        () async => await BackupService.restoreFromJson(
          jsonStr: '[1, 2, 3]',
          db: db,
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('Batch daily logs insert and delete with transaction safety', () async {
      final db = DatabaseHelper.instance;
      final logs = List.generate(
        5,
        (i) => DailyLog(
          date: '2026-10-18',
          type: 'food',
          name: 'Food item $i',
          quantityOrDuration: 1.0,
          calories: 100.0 * (i + 1),
        ),
      );

      await db.insertDailyLogsBatch(logs);

      final retrieved = await db.getDailyLogsByDate('2026-10-18');
      expect(retrieved.length, equals(5));

      final ids = retrieved.map((l) => l.id!).toList();
      await db.deleteDailyLogsBatch(ids);

      final remaining = await db.getDailyLogsByDate('2026-10-18');
      expect(remaining, isEmpty);
    });
  });

  group('Phase 4 - UI Shell & Screen Navigation Tests', () {
    testWidgets('MainNavigationScreen renders all 5 destinations and switches tabs', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      const profile = UserProfile(
        gender: Gender.male,
        age: 26,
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
            home: MainNavigationScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify all 5 navigation destinations exist
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Meals'), findsOneWidget);
      expect(find.text('Train'), findsOneWidget);
      expect(find.text('Stats'), findsOneWidget);
      final settingsNavTab = find.descendant(
        of: find.byType(MetaballNavBar),
        matching: find.text('Settings'),
      );
      expect(settingsNavTab, findsOneWidget);

      // Tap on Settings tab (index 4)
      await tester.tap(settingsNavTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Biometric Profile'), findsOneWidget);

      // Tap on Train tab (index 2)
      await tester.tap(find.text('Train'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Log Exercise'), findsOneWidget);

      // Advance timers to clear sqflite's internal 10-second lock detection timer
      await tester.pump(const Duration(seconds: 11));
    });

    testWidgets('AnalyticsScreen renders 7-Day Chart, Suku Suku Separuh, and Weight card', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      const profile = UserProfile(
        gender: Gender.male,
        age: 26,
        heightCm: 175.0,
        weightKg: 70.0,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: FitnessGoal.maintenance,
      );

      final mockSummaries = [
        const DailySummary(
          date: '2026-10-18',
          caloriesEaten: 1800.0,
          caloriesBurned: 300.0,
          netCalories: 1500.0,
          foodCount: 3,
          activityCount: 1,
        ),
      ];

      const mockMacros = MacroSummary(
        totalCarbsGrams: 200.0,
        totalProteinGrams: 80.0,
        totalFatGrams: 50.0,
        carbsPercent: 50.0,
        proteinPercent: 25.0,
        fatPercent: 25.0,
      );

      const mockWeights = [
        WeightLog(id: 1, date: '2026-10-18', weightKg: 70.0),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileProvider.overrideWith(
              () => _TestUserProfileNotifier(profile),
            ),
          ],
          child: MaterialApp(
            home: AnalyticsScreen(
              initialSummaries: mockSummaries,
              initialMacroSummary: mockMacros,
              initialWeightLogs: mockWeights,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Summary'), findsOneWidget);
      expect(find.text('7-Day Calorie Balance'), findsOneWidget);
      expect(find.text('Macro Balance'), findsOneWidget);
      expect(find.text('Balanced Plate'), findsOneWidget);
      expect(find.text('Weight & BMI'), findsOneWidget);
      expect(find.text('Log Weight'), findsOneWidget);

      // Tap on Log Weight button in card header and verify dialog opens
      await tester.tap(find.text('Log Weight'));
      await tester.pumpAndSettle();
      expect(find.text('Log Weight'), findsAtLeastNWidgets(1));
      expect(find.text('Weight (kg)'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      // Cancel dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('WeightTrackingCard matches Dashboard BMI status for Global WHO vs Asian profiles', (tester) async {
      // 74.0 kg @ 175 cm -> BMI 24.2
      // Global WHO: Normal (18.5-24.9), Asian Standard: Overweight (23.0-27.4)
      const weightLogs = [WeightLog(id: 1, date: '2026-10-18', weightKg: 74.0)];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeightTrackingCard(
              weightLogs: weightLogs,
              profile: const UserProfile(
                gender: Gender.male,
                age: 26,
                heightCm: 175.0,
                weightKg: 74.0,
                calculationProfile: CalculationProfile.globalWho,
              ),
              onLogWeightPressed: () {},
              onDeleteWeight: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('24.2'), findsOneWidget);
      expect(find.text('Normal'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WeightTrackingCard(
              weightLogs: weightLogs,
              profile: const UserProfile(
                gender: Gender.male,
                age: 26,
                heightCm: 175.0,
                weightKg: 74.0,
                calculationProfile: CalculationProfile.asianStandard,
              ),
              onLogWeightPressed: () {},
              onDeleteWeight: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('24.2'), findsOneWidget);
      expect(find.text('Overweight'), findsOneWidget);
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
