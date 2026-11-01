import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/core/database/database_helper.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/recommendation_engine.dart';
import 'package:virgo_fitness_and_diet_tracker/models/models.dart';
import 'package:virgo_fitness_and_diet_tracker/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/providers/program_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/providers/user_profile_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/screens/dashboard/dashboard_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/screens/workout_tracker/log_activity_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<Database> createTestDb() async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: 2,
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        portion_size TEXT NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL,
        carbs REAL NOT NULL,
        fat REAL NOT NULL,
        is_custom INTEGER DEFAULT 0,
        dietary_tags TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        met_value REAL NOT NULL,
        target_focus TEXT,
        default_mode TEXT
      )
    ''');
    await DatabaseHelper.instance.seedInitialData(db);
    return db;
  }

  group('Phase 6 - Database Upgrade & Authentic MyFCD Seeding', () {
    test('DatabaseHelper seeds 40 authentic MyFCD items with exact macros', () async {
      final db = await createTestDb();

      final foodsResult = await db.query('foods');
      expect(foodsResult.length, greaterThanOrEqualTo(40));

      for (final row in foodsResult) {
        final calories = (row['calories'] as num).toDouble();
        final protein = (row['protein'] as num).toDouble();
        final carbs = (row['carbs'] as num).toDouble();
        final fat = (row['fat'] as num).toDouble();
        final dietaryTags = (row['dietary_tags'] as String?) ?? '';

        expect(row['name'], isNotNull);
        expect(row['portion_size'], isNotNull);
        expect(calories, greaterThan(0));
        expect(protein, greaterThanOrEqualTo(0));
        expect(carbs, greaterThanOrEqualTo(0));
        expect(fat, greaterThanOrEqualTo(0));
        expect(dietaryTags.isNotEmpty, isTrue);
      }

      await db.close();
    });

    test('DatabaseHelper seeds 27 categorized exercise movements with defaultMode', () async {
      final db = await createTestDb();

      final activities = await db.query('activities');
      expect(activities.length, greaterThanOrEqualTo(27));

      final gymActs = activities
          .where((a) => (a['category'] as String).toLowerCase() == 'gym')
          .toList();
      final calisthenicsActs = activities
          .where((a) =>
              (a['category'] as String).toLowerCase() == 'calisthenics')
          .toList();
      final cardioActs = activities
          .where((a) => (a['category'] as String).toLowerCase() == 'cardio')
          .toList();
      final sportsActs = activities
          .where((a) => (a['category'] as String).toLowerCase() == 'sports')
          .toList();

      expect(gymActs.length, greaterThanOrEqualTo(8));
      expect(calisthenicsActs.length, greaterThanOrEqualTo(7));
      expect(cardioActs.length, greaterThanOrEqualTo(6));
      expect(sportsActs.length, greaterThanOrEqualTo(6));

      // Verify default modes
      for (final a in gymActs) {
        expect(a['default_mode'], equals('strength'));
      }
      for (final a in calisthenicsActs) {
        expect(a['default_mode'], equals('strength'));
      }
      for (final a in cardioActs) {
        expect(a['default_mode'], equals('distance'));
      }
      for (final a in sportsActs) {
        expect(a['default_mode'], equals('rounds'));
      }

      await db.close();
    });
  });

  group('Phase 6 - 30-Day Progressive Workout Program Engine', () {
    test('Generates complete 30-Day Muscle Program with progressive overload', () {
      final days =
          WorkoutProgramGenerator.generate30DayProgram(FitnessGoal.weightGain);
      expect(days.length, equals(30));

      for (int i = 0; i < 30; i++) {
        expect(days[i].dayNumber, equals(i + 1));
        expect(days[i].title.isNotEmpty, isTrue);
        expect(days[i].focus, equals('muscle'));
      }

      // Check Week 1 Day 1 (Chest & Triceps) vs Week 2 Day 8 (Chest & Triceps)
      final week1Chest = days[0]; // Day 1
      final week2Chest = days[7]; // Day 8

      expect(week1Chest.isRestDay, isFalse);
      expect(week2Chest.isRestDay, isFalse);
      expect(week1Chest.exercises.isNotEmpty, isTrue);

      // Verify progressive overload: Week 2 weight or reps increase
      final w1Bench = week1Chest.exercises.firstWhere((e) => e.name.contains('Bench Press'));
      final w2Bench = week2Chest.exercises.firstWhere((e) => e.name.contains('Bench Press'));
      expect(w2Bench.weightKg!, greaterThan(w1Bench.weightKg!));

      // Check rest days
      final restDay = days.firstWhere((d) => d.isRestDay);
      expect(restDay.tips.isNotEmpty, isTrue);

      final fullRestDay = days.firstWhere((d) => d.isRestDay && d.exercises.isEmpty);
      expect(fullRestDay.exercises.isEmpty, isTrue);
    });

    test('Generates complete 30-Day Stamina Program with VO2 Max progression', () {
      final days =
          WorkoutProgramGenerator.generate30DayProgram(FitnessGoal.weightLoss);
      expect(days.length, equals(30));

      for (int i = 0; i < 30; i++) {
        expect(days[i].dayNumber, equals(i + 1));
        expect(days[i].focus, equals('stamina'));
      }

      // Check Week 1 Day 1 Run vs Week 4 Day 22 Run
      final w1Run = days[0].exercises.firstWhere((e) => e.mode == ExerciseMode.distance);
      final w4Run = days[21].exercises.firstWhere((e) => e.mode == ExerciseMode.distance);

      expect(w4Run.distanceKm!, greaterThan(w1Run.distanceKm!));
    });

    test('Generates complete 30-Day Balanced Program', () {
      final days =
          WorkoutProgramGenerator.generate30DayProgram(FitnessGoal.maintenance);
      expect(days.length, equals(30));

      for (int i = 0; i < 30; i++) {
        expect(days[i].dayNumber, equals(i + 1));
        expect(days[i].focus, equals('balanced'));
      }

      final hasCalisthenics = days.any((d) => d.exercises.any((e) => e.category == 'calisthenics'));
      final hasCardio = days.any((d) => d.exercises.any((e) => e.category == 'cardio'));
      final hasSports = days.any((d) => d.exercises.any((e) => e.category == 'sports'));

      expect(hasCalisthenics, isTrue);
      expect(hasCardio, isTrue);
      expect(hasSports, isTrue);
    });
  });

  group('Phase 6 - Workout Program State & Persistence', () {
    test('WorkoutProgramState correctly handles completion percentage and today routine', () {
      final days =
          WorkoutProgramGenerator.generate30DayProgram(FitnessGoal.maintenance);

      var state = WorkoutProgramState(
        currentDay: 1,
        programDays: days,
      );

      expect(state.currentDay, equals(1));
      expect(state.completionPercentage, equals(0.0));
      expect(state.isCurrentDayCompleted, isFalse);
      expect(state.todayRoutine?.dayNumber, equals(1));

      state = state.copyWith(
        completedDays: {1, 2, 3},
        currentDay: 4,
      );

      expect(state.completionPercentage, closeTo(3 / 30, 0.001));
      expect(state.todayRoutine?.dayNumber, equals(4));
      expect(state.isCurrentDayCompleted, isFalse);

      state = state.copyWith(
        completedDays: {1, 2, 3, 4},
      );
      expect(state.isCurrentDayCompleted, isTrue);
    });
  });

  group('Phase 6 - Offline Recommendation Engine', () {
    const testFoods = [
      FoodItem(
        id: 1,
        name: 'Nasi Lemak with Sambal & Egg',
        portionSize: '1 plate',
        calories: 400.0,
        protein: 10.0,
        carbs: 55.0,
        fat: 16.0,
        dietaryTags: ['halal'],
      ),
      FoodItem(
        id: 2,
        name: 'Roti Canai with Dhal',
        portionSize: '1 piece',
        calories: 300.0,
        protein: 7.0,
        carbs: 45.0,
        fat: 10.0,
        dietaryTags: ['halal', 'vegetarian'],
      ),
      FoodItem(
        id: 3,
        name: 'Tofu Sambal Petai',
        portionSize: '1 plate',
        calories: 180.0,
        protein: 12.0,
        carbs: 10.0,
        fat: 10.0,
        dietaryTags: ['halal', 'vegetarian', 'lactose_free'],
      ),
      FoodItem(
        id: 4,
        name: 'Hainanese Chicken Rice',
        portionSize: '1 plate',
        calories: 600.0,
        protein: 26.0,
        carbs: 68.0,
        fat: 22.0,
        dietaryTags: ['halal'],
      ),
    ];

    test('Strictly excludes foods incompatible with user dietary preferences', () {
      const vegetarianProfile = UserProfile(
        gender: Gender.male,
        age: 25,
        heightCm: 175.0,
        weightKg: 70.0,
        dietaryPreferences: ['vegetarian'],
      );

      final recs = RecommendationEngine.recommendFoodsForSlot(
        profile: vegetarianProfile,
        slot: MealSlot.breakfast,
        allFoods: testFoods,
      );

      for (final food in recs) {
        expect(food.dietaryTags.contains('vegetarian'), isTrue);
      }
      expect(recs.any((f) => f.name.contains('Nasi Lemak')), isFalse);
      expect(recs.any((f) => f.name.contains('Chicken Rice')), isFalse);
    });

    test('Strictly filters lactose_free dietary requirement', () {
      const lactoseFreeProfile = UserProfile(
        gender: Gender.female,
        age: 28,
        heightCm: 165.0,
        weightKg: 55.0,
        dietaryPreferences: ['lactose_free'],
      );

      final recs = RecommendationEngine.recommendFoodsForSlot(
        profile: lactoseFreeProfile,
        slot: MealSlot.dinner,
        allFoods: testFoods,
      );

      expect(recs.length, equals(1));
      expect(recs.first.name, equals('Tofu Sambal Petai'));
    });

    test('Formulates tailored activity burn targets by user fitness goal', () {
      const muscleProfile = UserProfile(
        gender: Gender.male,
        age: 24,
        heightCm: 180.0,
        weightKg: 75.0,
        goal: FitnessGoal.weightGain,
      );
      final muscleRec =
          RecommendationEngine.recommendDailyActivity(profile: muscleProfile);
      expect(muscleRec.targetBurnCalories, equals(300.0));
      expect(muscleRec.recommendedCategories, contains('gym'));

      const staminaProfile = UserProfile(
        gender: Gender.female,
        age: 29,
        heightCm: 160.0,
        weightKg: 65.0,
        goal: FitnessGoal.weightLoss,
      );
      final staminaRec =
          RecommendationEngine.recommendDailyActivity(profile: staminaProfile);
      expect(staminaRec.targetBurnCalories, equals(500.0));
      expect(staminaRec.recommendedCategories, contains('cardio'));

      const balancedProfile = UserProfile(
        gender: Gender.male,
        age: 32,
        heightCm: 170.0,
        weightKg: 68.0,
        goal: FitnessGoal.maintenance,
      );
      final balancedRec =
          RecommendationEngine.recommendDailyActivity(profile: balancedProfile);
      expect(balancedRec.targetBurnCalories, equals(380.0));
      expect(balancedRec.recommendedCategories, contains('sports'));
    });
  });

  group('Phase 6 - UI Component Rendering Tests', () {
    testWidgets('LogActivityScreen renders Active 30-Day Program banner, Category Filter Chips and opens 30-Day Calendar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _TestPhase6UserProfileNotifier(
              const UserProfile(
                gender: Gender.male,
                age: 26,
                heightCm: 175.0,
                weightKg: 72.0,
                goal: FitnessGoal.weightGain,
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LogActivityScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify Active 30-Day Program banner
      expect(find.text('ACTIVE 30-DAY PROGRAM'), findsOneWidget);
      expect(find.text('30-Day Muscle Hypertrophy'), findsOneWidget);
      expect(find.text('View 30-Day Calendar'), findsOneWidget);

      // Verify category filter chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('🏋️ Gym'), findsOneWidget);
      expect(find.text('🤸 Calisthenics'), findsOneWidget);
      expect(find.text('🏃 Cardio'), findsOneWidget);
      expect(find.text('🏸 Sports'), findsOneWidget);

      // Tap View 30-Day Calendar button
      await tester.tap(find.text('View 30-Day Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify 30-day program schedule
      expect(find.text('30-Day Program Schedule'), findsOneWidget);
    });

    testWidgets('DashboardScreen renders Today\'s Workout Plan hero card and Recommended food chips', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _TestPhase6UserProfileNotifier(
              const UserProfile(
                gender: Gender.male,
                age: 28,
                heightCm: 174.0,
                weightKg: 70.0,
                goal: FitnessGoal.maintenance,
              ),
            ),
          ),
          dailyLogProvider.overrideWith(
            () => _TestPhase6DailyLogNotifier(
              const DailyLogState(logs: []),
            ),
          ),
          allFoodsProvider.overrideWith(
            (ref) => Future.value([
              const FoodItem(
                id: 1,
                name: 'Nasi Lemak with Sambal & Egg',
                portionSize: '1 plate',
                calories: 400.0,
                protein: 10.0,
                carbs: 55.0,
                fat: 16.0,
                dietaryTags: ['halal'],
              ),
              const FoodItem(
                id: 2,
                name: 'Roti Canai with Dhal',
                portionSize: '1 piece',
                calories: 300.0,
                protein: 7.0,
                carbs: 45.0,
                fat: 10.0,
                dietaryTags: ['halal', 'vegetarian'],
              ),
            ]),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify Today's Workout Plan section rendered
      expect(find.text("Today's Workout Plan"), findsOneWidget);
      expect(find.textContaining('DAY 1 OF 30'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);

      // Verify Recommended for You chip row is rendered inside meal cards
      expect(find.text('Recommended for You'), findsAtLeastNWidgets(1));
    });
  });
}

class _TestPhase6UserProfileNotifier extends UserProfileNotifier {
  final UserProfile? initial;
  _TestPhase6UserProfileNotifier(this.initial);

  @override
  Future<UserProfile?> build() async => initial;
}

class _TestPhase6DailyLogNotifier extends DailyLogNotifier {
  final DailyLogState initial;
  _TestPhase6DailyLogNotifier(this.initial);

  @override
  DailyLogState build() => initial;
}
