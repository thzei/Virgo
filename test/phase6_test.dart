import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/core/database/database_helper.dart';
import 'package:virgo_fitness_and_diet_tracker/core/utils/recommendation_engine.dart';
import 'package:virgo_fitness_and_diet_tracker/features/dashboard/dashboard_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/dashboard/widgets/workout_log_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/meal_slot.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/user_profile_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/models/activity.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/models/activity_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/models/workout_program.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/providers/activity_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/providers/program_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/widgets/workout_ui_helpers.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/workouts_screen.dart';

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
      version: 3,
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
        dietary_tags TEXT,
        food_category TEXT NOT NULL DEFAULT 'protein_mains',
        meal_slots TEXT NOT NULL DEFAULT 'lunch,dinner',
        health_tier INTEGER NOT NULL DEFAULT 1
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

    test('Sedentary (1.2) scales 30-day program volume (0.65x) and schedules more recovery days than Moderately Active (1.55)', () {
      final sedentaryDays = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.maintenance,
        activityLevel: ActivityLevel.sedentary,
        palMultiplier: ActivityLevel.sedentary.palMultiplier,
      );
      final moderateDays = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.maintenance,
        activityLevel: ActivityLevel.moderatelyActive,
        palMultiplier: ActivityLevel.moderatelyActive.palMultiplier,
      );

      expect(sedentaryDays.length, equals(30));
      expect(moderateDays.length, equals(30));

      final sedentaryRestCount = sedentaryDays.where((d) => d.isRestDay).length;
      final moderateRestCount = moderateDays.where((d) => d.isRestDay).length;
      expect(sedentaryRestCount, greaterThan(moderateRestCount));
      expect(sedentaryRestCount, equals(17));
      expect(moderateRestCount, equals(8));

      // Every rest day logs 0 extra calories
      for (final rDay in sedentaryDays.where((d) => d.isRestDay)) {
        expect(rDay.exercises, isEmpty);
        expect(rDay.estimatedTotalCalories, equals(0.0));
      }

      // Day 1 volume scaling: 0.65x sets/reps for Sedentary vs Moderate
      final sedDay1 = sedentaryDays.first;
      final modDay1 = moderateDays.first;
      expect(sedDay1.isRestDay, isFalse);
      final sedPushup = sedDay1.exercises.firstWhere((e) => e.name.contains('Push-ups'));
      final modPushup = modDay1.exercises.firstWhere((e) => e.name.contains('Push-ups'));
      expect(sedPushup.sets, equals(2));
      expect(sedPushup.reps, equals(8));
      expect(modPushup.sets, equals(3));
      expect(modPushup.reps, equals(12));

      // Verify Sedentary Weight Loss Day 1 swaps heavy run for Brisk Walking (1.5 km, 18 mins, ~95 kcal)
      final sedentaryStamina = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.weightLoss,
        activityLevel: ActivityLevel.sedentary,
      );
      final sedCardio = sedentaryStamina.first.exercises.first;
      expect(sedCardio.name, equals('Brisk Walking'));
      expect(sedCardio.distanceKm, equals(1.5));
      expect(sedCardio.durationMinutes, equals(18.0));
      expect(sedCardio.estimatedCalories, equals(95.0));
    });

    test('All 4 PAL tiers adapt rest days, volume scaling, and preserve non-running cardio', () {
      final lightDays = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.weightLoss,
        activityLevel: ActivityLevel.lightlyActive,
        palMultiplier: 1.375,
      );
      final modDays = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.weightLoss,
        activityLevel: ActivityLevel.moderatelyActive,
        palMultiplier: 1.55,
      );
      final veryActiveDays = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.maintenance,
        activityLevel: ActivityLevel.veryActive,
        palMultiplier: 1.725,
      );

      expect(lightDays.where((d) => d.isRestDay).length, equals(12));
      expect(modDays.where((d) => d.isRestDay).length, equals(8));
      expect(veryActiveDays.where((d) => d.isRestDay).length, equals(4));

      // Lightly Active swaps running on Day 1 to Light Jog / Brisk Walk (2.5 km, 20m, ~140 kcal)
      final lightDay1Run = lightDays[0].exercises.first;
      expect(lightDay1Run.name, equals('Light Jog / Brisk Walk'));
      expect(lightDay1Run.distanceKm, equals(2.5));
      expect(lightDay1Run.durationMinutes, equals(20.0));
      expect(lightDay1Run.estimatedCalories, equals(140.0));

      // Lightly Active preserves non-running cardio (Day 2 Stationary Bike) and scales 0.85x
      final lightDay2Bike = lightDays[1].exercises.first;
      final modDay2Bike = modDays[1].exercises.first;
      expect(lightDay2Bike.name, equals('Stationary Bike'));
      expect(lightDay2Bike.distanceKm!, lessThan(modDay2Bike.distanceKm!));

      // Very Active scales maintenance Day 1 to 4 sets and +25% reps
      final modMaint = WorkoutProgramGenerator.generate30DayProgram(
        FitnessGoal.maintenance,
        activityLevel: ActivityLevel.moderatelyActive,
      );
      final vaPushup = veryActiveDays[0]
          .exercises
          .firstWhere((e) => e.name.contains('Push-ups'));
      final modPushup = modMaint[0]
          .exercises
          .firstWhere((e) => e.name.contains('Push-ups'));
      expect(vaPushup.sets, equals(4));
      expect(vaPushup.reps, equals((modPushup.reps! * 1.25).round()));

      // Badge labels
      expect(
        WorkoutProgramGenerator.palAdaptationBadgeLabel(ActivityLevel.sedentary),
        equals('Paced for Sedentary • 3 days/wk'),
      );
      expect(
        WorkoutProgramGenerator.palAdaptationBadgeLabel(ActivityLevel.lightlyActive),
        equals('Paced for Lightly Active • 4 days/wk'),
      );
      expect(
        WorkoutProgramGenerator.palAdaptationBadgeLabel(ActivityLevel.moderatelyActive),
        equals('Paced for Moderate • 5 days/wk'),
      );
      expect(
        WorkoutProgramGenerator.palAdaptationBadgeLabel(ActivityLevel.veryActive),
        equals('Paced for Very Active • 6 days/wk'),
      );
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

    test('Differentiates scheduled rest check-in vs unscheduled pause and enforces same-day lock', () async {
      final db = await createTestDb();
      await db.execute('''
        CREATE TABLE IF NOT EXISTS daily_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          type TEXT NOT NULL,
          item_id INTEGER,
          name TEXT NOT NULL,
          quantity_or_duration REAL NOT NULL,
          calories REAL NOT NULL,
          meal_slot TEXT,
          exercise_mode TEXT,
          distance_km REAL,
          sets_count INTEGER,
          reps_count INTEGER,
          weight_lifted_kg REAL,
          rounds_count INTEGER,
          skips_count INTEGER,
          logged_at TEXT
        )
      ''');
      DatabaseHelper.instance.setDatabase(db);
      addTearDown(() async {
        DatabaseHelper.instance.setDatabase(null);
        await db.close();
      });

      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _TestPhase6UserProfileNotifier(
              const UserProfile(
                gender: Gender.male,
                age: 28,
                heightCm: 174.0,
                weightKg: 70.0,
                activityLevel: ActivityLevel.sedentary,
                goal: FitnessGoal.maintenance,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Wait for user profile & initial preferences load with active listener
      container.listen(workoutProgramProvider, (_, _) {});
      await container.read(userProfileProvider.future);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final notifier = container.read(workoutProgramProvider.notifier);

      // 1. Unscheduled Pause on Active Day 1: pauses without completing Day 1 or logging kcal
      final paused = await notifier.takeRestDayToday();
      expect(paused, isTrue);
      var progState = container.read(workoutProgramProvider);
      expect(progState.isPausedToday, isTrue);
      expect(progState.isCompletedToday, isFalse);
      expect(progState.currentDay, equals(1));
      expect(progState.completedDays, isEmpty);
      expect(await db.query('daily_logs'), isEmpty);

      // Resume Workout clears pause
      await notifier.resumeWorkoutToday();
      progState = container.read(workoutProgramProvider);
      expect(progState.isPausedToday, isFalse);
      expect(progState.currentDay, equals(1));

      // 2. Scheduled Rest Day Check-In on Sedentary Day 2: marks Day 2 complete with 0 kcal
      await notifier.setCurrentDay(2);
      expect(container.read(workoutProgramProvider).todayRoutine?.isRestDay, isTrue);
      final checkedIn = await notifier.checkInScheduledRestDay();
      expect(checkedIn, isTrue);
      progState = container.read(workoutProgramProvider);
      expect(progState.isCompletedToday, isTrue);
      expect(progState.completedDays, contains(2));
      expect(progState.currentDay, equals(3));
      expect(await db.query('daily_logs'), isEmpty);

      // 3. Same-Day Lock strictly blocks further completion or day switching today
      expect(await notifier.completeDay(3), isFalse);
      expect(await notifier.logAndCompleteRoutine(), isFalse);
      expect(await notifier.checkInScheduledRestDay(), isFalse);
      await notifier.setCurrentDay(4);
      progState = container.read(workoutProgramProvider);
      expect(progState.currentDay, equals(3));
      expect(progState.completedDays.contains(3), isFalse);
      expect(progState.completedDays.contains(4), isFalse);

      // 4. Undo today clears lock and allows logging Day 1 routine
      await notifier.undoToday();
      await notifier.setCurrentDay(1);
      final logged = await notifier.logAndCompleteRoutine();
      expect(logged, isTrue);
      progState = container.read(workoutProgramProvider);
      expect(progState.isCompletedToday, isTrue);
      expect(progState.completedDays, contains(1));
      expect(progState.currentDay, equals(2));
      final logs = await db.query('daily_logs');
      expect(logs, isNotEmpty);
      expect(logs.every((r) => r['meal_slot'] == 'Day 1 Routine'), isTrue);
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

    test('Breakfast recommendations exclude heavy lunch/dinner dishes like Asam Laksa and Bak Kut Teh', () {
      const mixedFoods = [
        FoodItem(
          id: 1,
          name: 'Asam Laksa Penang',
          portionSize: '1 bowl (380g)',
          calories: 420.0,
          protein: 19.5,
          carbs: 64.0,
          fat: 10.0,
          dietaryTags: ['halal'],
          foodCategory: 'rice_noodles',
          mealSlots: 'lunch,dinner',
          healthTier: 1,
        ),
        FoodItem(
          id: 2,
          name: 'Bak Kut Teh (Herbal Chicken Claypot)',
          portionSize: '1 bowl (350g)',
          calories: 390.0,
          protein: 32.0,
          carbs: 12.0,
          fat: 24.0,
          dietaryTags: ['halal'],
          foodCategory: 'protein_mains',
          mealSlots: 'dinner',
          healthTier: 2,
        ),
        FoodItem(
          id: 3,
          name: 'Half-Boiled Eggs (2 eggs)',
          portionSize: '2 eggs (100g)',
          calories: 143.0,
          protein: 12.6,
          carbs: 0.8,
          fat: 9.5,
          dietaryTags: ['halal', 'vegetarian'],
          foodCategory: 'protein_mains',
          mealSlots: 'breakfast,late_snack',
          healthTier: 1,
        ),
        FoodItem(
          id: 4,
          name: 'Rolled Oats with Berries',
          portionSize: '1 bowl (180g)',
          calories: 160.0,
          protein: 5.0,
          carbs: 29.0,
          fat: 2.5,
          dietaryTags: ['halal', 'vegetarian'],
          foodCategory: 'snacks_fruits',
          mealSlots: 'breakfast,late_snack',
          healthTier: 1,
        ),
      ];

      const profile = UserProfile(
        gender: Gender.male,
        age: 26,
        heightCm: 175.0,
        weightKg: 70.0,
        goal: FitnessGoal.weightLoss,
      );

      final breakfastRecs = RecommendationEngine.recommendFoodsForSlot(
        profile: profile,
        slot: MealSlot.breakfast,
        allFoods: mixedFoods,
        limit: 8,
      );

      expect(breakfastRecs, isNotEmpty);
      expect(breakfastRecs.any((f) => f.name.contains('Laksa')), isFalse);
      expect(breakfastRecs.any((f) => f.name.contains('Bak Kut Teh')), isFalse);
      expect(
        breakfastRecs.any((f) => f.name.contains('Eggs') || f.name.contains('Oats')),
        isTrue,
      );
    });

    test('Full seeded DB returns 6-10 slot-appropriate Tier 1/2 recommendations per MealSlot', () async {
      final db = await createTestDb();
      final rows = await db.query('foods');
      final allFoods = rows.map(FoodItem.fromMap).toList();
      await db.close();

      const profile = UserProfile(
        gender: Gender.male,
        age: 26,
        heightCm: 175.0,
        weightKg: 70.0,
        goal: FitnessGoal.maintenance,
      );

      for (final slot in MealSlot.values) {
        final recs = RecommendationEngine.recommendFoodsForSlot(
          profile: profile,
          slot: slot,
          allFoods: allFoods,
          limit: 8,
        );
        expect(
          recs.length,
          inInclusiveRange(6, 10),
          reason: 'Expected 6-10 recommendations for ${slot.label}',
        );
        expect(
          recs.any((f) => f.healthTier >= 3),
          isFalse,
          reason: 'Tier 3 treats must never be recommended for ${slot.label}',
        );
        if (slot == MealSlot.breakfast) {
          expect(recs.any((f) => f.name.contains('Laksa')), isFalse);
          expect(recs.any((f) => f.name.contains('Bak Kut Teh')), isFalse);
        }
        if (slot == MealSlot.lateSnack) {
          expect(recs.every((f) => f.calories < 200.0), isTrue);
        }
      }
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
            activityProvider.overrideWith(
              (ref) => Future.value(const [
                Activity(
                  id: 1,
                  name: 'Barbell Bench Press',
                  category: 'Gym',
                  metValue: 6.0,
                  defaultMode: 'strength',
                ),
                Activity(
                  id: 2,
                  name: 'Push-ups (Standard)',
                  category: 'Calisthenics',
                  metValue: 8.0,
                  defaultMode: 'strength',
                  isBodyweight: true,
                ),
              ]),
            ),
            activityCategoriesProvider.overrideWith(
              (ref) => Future.value(
                DatabaseHelper.builtInWorkoutCategories,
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

      // Verify Active 30-Day Program banner & + Custom in AppBar
      expect(find.text('ACTIVE 30-DAY PROGRAM'), findsOneWidget);
      expect(find.text('30-Day Muscle Hypertrophy'), findsOneWidget);
      expect(find.text('View 30-Day Calendar'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);

      // Verify symmetrical quick toggle & unified Filter button
      expect(find.text('Recommended'), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      // Open unified Filter Workouts sheet & verify all category pills
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('Calisthenics'), findsOneWidget);
      expect(find.text('Cardio'), findsOneWidget);
      expect(find.text('Sports'), findsOneWidget);
      expect(find.text('Yoga & Mobility'), findsOneWidget);
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      // Tap View 30-Day Calendar button
      await tester.tap(find.text('View 30-Day Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify 30-day program schedule
      expect(find.text('30-Day Program Schedule'), findsOneWidget);
    });

    testWidgets('DashboardScreen renders Today\'s Workout Plan hero card, PAL badge, and cleans up duplicate recommendation strip', (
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

      // Verify Today's Workout Plan section rendered with PAL badge
      expect(find.text("Today's Workout Plan"), findsOneWidget);
      expect(find.textContaining('DAY 1 OF 30'), findsOneWidget);
      expect(find.text('Paced for Sedentary • 3 days/wk'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);

      // Verify unified Energy & Nutrition is rendered without duplicate recommendation strips
      expect(find.text('Daily Calorie Summary'), findsOneWidget);
      expect(find.text('Macro Breakdown'), findsOneWidget);
      expect(find.text('Recommended for You'), findsNothing);
    });

    testWidgets(
      '30-Day Routine Checklist starts with all exercises unchecked (false) and no strikethrough, and applies strikethrough only when checked (true)',
      (tester) async {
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
            allFoodsProvider.overrideWith((ref) => Future.value(const [])),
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

        // Open Day 1 Routine Checklist Modal from Dashboard
        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();

        expect(find.text('DAY 1 ROUTINE'), findsOneWidget);

        // 1. All checkboxes must start UNCHECKED (false)
        final initialCheckboxes =
            tester.widgetList<Checkbox>(find.byType(Checkbox)).toList();
        expect(initialCheckboxes.isNotEmpty, isTrue);
        for (final cb in initialCheckboxes) {
          expect(cb.value, isFalse);
        }

        // Verify the first exercise title has NO strikethrough (TextDecoration.none)
        final routine = container.read(workoutProgramProvider).todayRoutine!;
        final firstExName = routine.exercises.first.name;
        final uncheckedText = tester.widget<Text>(find.text(firstExName).first);
        expect(uncheckedText.style?.decoration, equals(TextDecoration.none));

        // 2. Check the first exercise -> strikethrough (TextDecoration.lineThrough) applied ONLY when checked (true)
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();

        final updatedCheckboxes =
            tester.widgetList<Checkbox>(find.byType(Checkbox)).toList();
        expect(updatedCheckboxes.first.value, isTrue);

        final checkedText = tester.widget<Text>(find.text(firstExName).first);
        expect(
          checkedText.style?.decoration,
          equals(TextDecoration.lineThrough),
        );
      },
    );

    testWidgets(
      'Checklist modal displays Warm Light checkbox visibility and Gentle (-25%) toggle reduces exercise volume',
      (tester) async {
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
                  activityLevel: ActivityLevel.moderatelyActive,
                  goal: FitnessGoal.maintenance,
                ),
              ),
            ),
            dailyLogProvider.overrideWith(
              () => _TestPhase6DailyLogNotifier(
                const DailyLogState(logs: []),
              ),
            ),
            allFoodsProvider.overrideWith((ref) => Future.value(const [])),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: ThemeData.light(useMaterial3: true),
              home: const DashboardScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();

        expect(find.text('Pace: Standard (PAL)'), findsOneWidget);
        expect(find.text('Gentle (-25%)'), findsOneWidget);

        // Verify Warm Light unchecked checkbox has visible fill and 1px border
        final firstCheckbox = tester.widget<Checkbox>(find.byType(Checkbox).first);
        expect(
          firstCheckbox.fillColor?.resolve(<WidgetState>{}),
          equals(Colors.black.withValues(alpha: 0.09)),
        );
        final resolvedSide = WidgetStateProperty.resolveAs(
          firstCheckbox.side,
          <WidgetState>{},
        );
        expect(resolvedSide?.color, equals(Colors.black.withValues(alpha: 0.22)));
        expect(resolvedSide?.width, equals(1.0));

        // Verify standard volume inside checklist modal before toggling Gentle (-25%)
        expect(find.textContaining('3 sets × 12 reps •'), findsOneWidget);

        // Toggle Gentle (-25%) and verify volume immediately drops (2 sets × 9 reps)
        await tester.tap(find.text('Gentle (-25%)'));
        await tester.pumpAndSettle();

        expect(find.textContaining('3 sets × 12 reps •'), findsNothing);
        expect(find.textContaining('2 sets × 9 reps •'), findsOneWidget);
      },
    );

    testWidgets(
      'Bodyweight exercises inherit userProfile.weightKg instead of hardcoded 75.0 kg and calculate burn with extra weight',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 3600);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        const customProfileWeight = 63.5;
        final container = ProviderContainer(
          overrides: [
            userProfileProvider.overrideWith(
              () => _TestPhase6UserProfileNotifier(
                const UserProfile(
                  gender: Gender.female,
                  age: 25,
                  heightCm: 165.0,
                  weightKg: customProfileWeight,
                  goal: FitnessGoal.maintenance,
                ),
              ),
            ),
            dailyLogProvider.overrideWith(
              () => _TestPhase6DailyLogNotifier(
                const DailyLogState(logs: []),
              ),
            ),
            activityProvider.overrideWith(
              (ref) => Future.value(const [
                Activity(
                  id: 1,
                  name: 'Push-ups (Standard)',
                  category: 'Calisthenics',
                  metValue: 8.0,
                  defaultMode: 'strength',
                  isBodyweight: true,
                ),
              ]),
            ),
            activityCategoriesProvider.overrideWith(
              (ref) => Future.value(
                DatabaseHelper.builtInWorkoutCategories,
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
        await tester.pump(const Duration(milliseconds: 200));

        // Filter to Calisthenics via unified Filter sheet and tap Push-ups (Standard)
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Calisthenics'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();

        final pushupFinder = find.textContaining('Push-ups');
        expect(pushupFinder, findsAtLeastNWidgets(1));
        await tester.tap(pushupFinder.first);
        await tester.pumpAndSettle();

        // Verify inherited profile bodyweight status pill is displayed (not 75.0 kg) and "+ Add Extra Weight (kg)" is removed
        expect(
          find.text('Bodyweight • 63.5 kg (From Profile)'),
          findsOneWidget,
        );
        expect(find.text('+ Add Extra Weight (kg)'), findsNothing);

        // Verify calorie burn math uses (userProfile.weightKg + extraWeightKg)
        final burnBase = WorkoutCalculator.calculateStrengthCaloriesBurned(
          sets: 4,
          reps: 15,
          restSeconds: 60,
          weightKg: customProfileWeight,
          activeMet: 8.0,
        );
        final burnWeighted = WorkoutCalculator.calculateStrengthCaloriesBurned(
          sets: 4,
          reps: 15,
          restSeconds: 60,
          weightKg: customProfileWeight + 10.0,
          activeMet: 8.0,
        );
        expect(burnWeighted, greaterThan(burnBase));
      },
    );

    testWidgets(
      'WorkoutLogItem formats bodyweight cleanly, removes static trash button, supports swipe Undo, and ActivityTile title-cases Yoga & Mobility',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            dailyLogProvider.overrideWith(
              () => _TestPhase6DailyLogNotifier(
                const DailyLogState(
                  logs: [
                    DailyLog(
                      id: 42,
                      date: '2026-10-18',
                      type: 'activity',
                      name: 'Bodyweight Air Squats',
                      quantityOrDuration: 5.0,
                      calories: 32.0,
                      setsCount: 3,
                      repsCount: 10,
                      weightLiftedKg: 70.0,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) {
                    final logs = ref.watch(dailyLogProvider).logs;
                    return Column(
                      children: [
                        for (final log in logs)
                          WorkoutLogItem(log: log, isGrouped: true),
                        ActivityTile(
                          activity: const Activity(
                            id: 99,
                            name: 'Vinyasa Flow',
                            category: 'yoga & mobility',
                            metValue: 4.0,
                          ),
                          userWeightKg: 70.0,
                          isRecommended: false,
                          isGrouped: true,
                          onTap: () {},
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bodyweight Air Squats'), findsOneWidget);
        expect(find.text('3 sets × 10 reps • 70 kg • 5 mins'), findsOneWidget);
        expect(find.textContaining('@ 70'), findsNothing);
        expect(find.byIcon(Icons.delete_outline), findsNothing);
        expect(find.textContaining('Yoga & Mobility'), findsOneWidget);

        // Swipe right-to-left deletes and offers Undo
        await tester.drag(
          find.text('Bodyweight Air Squats'),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Removed "Bodyweight Air Squats"'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
      },
    );
  });

  group('Phase 6 - Custom Dietary Tags, Custom Workout Categories & Exercise Editing Persistence', () {
    test('Persists custom dietary tags, custom workout categories (including Yoga & Mobility), and full exercise edits in SQLite', () async {
      final db = await createTestDb();
      DatabaseHelper.instance.setDatabase(db);

      // 1. Verify built-in 'Yoga & Mobility' category is seeded with movements
      final categories =
          await DatabaseHelper.instance.getDistinctActivityCategories();
      expect(categories, contains('Yoga & Mobility'));

      final yogaActs = await DatabaseHelper.instance
          .getActivitiesByCategory('Yoga & Mobility');
      expect(yogaActs.length, greaterThanOrEqualTo(4));
      expect(
        yogaActs.any((a) => a.name.contains('Vinyasa Flow Yoga')),
        isTrue,
      );

      // 2. Persist a new custom workout category (e.g. 'Swimming') and verify it appears in distinct categories
      await DatabaseHelper.instance.insertCustomWorkoutCategory('Swimming');
      final updatedCategories =
          await DatabaseHelper.instance.getDistinctActivityCategories();
      expect(updatedCategories, contains('Swimming'));

      // 3. Edit an existing exercise via updateActivity and verify all fields persist
      final targetExercise = yogaActs.first;
      final editedExercise = targetExercise.copyWith(
        name: 'Power Vinyasa Flow',
        category: 'Pilates',
        defaultMode: 'rounds',
        isBodyweight: true,
        metValue: 4.8,
      );
      await DatabaseHelper.instance.updateActivity(editedExercise);

      final reloadedExercise =
          await DatabaseHelper.instance.getActivityById(targetExercise.id!);
      expect(reloadedExercise, isNotNull);
      expect(reloadedExercise!.name, equals('Power Vinyasa Flow'));
      expect(reloadedExercise.category, equals('Pilates'));
      expect(reloadedExercise.defaultMode, equals('rounds'));
      expect(reloadedExercise.isBodyweight, isTrue);
      expect(reloadedExercise.metValue, closeTo(4.8, 0.01));

      final categoriesAfterEdit =
          await DatabaseHelper.instance.getDistinctActivityCategories();
      expect(categoriesAfterEdit, contains('Pilates'));

      // 4. Persist custom dietary tags in SQLite and verify custom food with custom category & tags
      final ketoKey =
          await DatabaseHelper.instance.insertCustomDietaryTag('Keto');
      final glutenFreeKey =
          await DatabaseHelper.instance.insertCustomDietaryTag('Gluten-Free');
      expect(ketoKey, equals('keto'));
      expect(glutenFreeKey, equals('gluten-free'));

      final savedTags = await DatabaseHelper.instance.getCustomDietaryTags();
      expect(savedTags.containsKey('keto'), isTrue);
      expect(savedTags['keto'], equals('Keto'));
      expect(savedTags.containsKey('gluten-free'), isTrue);
      expect(savedTags['gluten-free'], equals('Gluten-Free'));

      const customFood = FoodItem(
        name: 'Avocado Egg Bowl',
        portionSize: '1 bowl (220g)',
        calories: 340.0,
        protein: 18.0,
        carbs: 6.0,
        fat: 26.0,
        isCustom: true,
        dietaryTags: ['halal', 'keto', 'gluten-free'],
        foodCategory: 'snacks_fruits',
      );
      final foodId = await DatabaseHelper.instance.insertFood(customFood);
      expect(foodId, greaterThan(0));

      final ketoFoods = await DatabaseHelper.instance.searchFoods(
        '',
        dietaryTags: ['keto'],
      );
      expect(ketoFoods.any((f) => f.name == 'Avocado Egg Bowl'), isTrue);
      expect(
        ketoFoods.firstWhere((f) => f.name == 'Avocado Egg Bowl').foodCategory,
        equals('snacks_fruits'),
      );

      await db.close();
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

  @override
  Future<void> deleteLog(int id) async {
    state = state.copyWith(
      logs: state.logs.where((l) => l.id != id).toList(growable: false),
    );
  }

  @override
  Future<void> restoreLog(DailyLog log) async {
    state = state.copyWith(logs: [...state.logs, log]);
  }
}
