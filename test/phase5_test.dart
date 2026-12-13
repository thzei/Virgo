import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/features/dashboard/dashboard_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/meals_screen.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/meal_slot.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/providers/daily_log_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/providers/user_profile_provider.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/models/activity_item.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 5 - MealSlot Auto-Assignment & Boundaries', () {
    test('Resolves correct meal slot based on time of day', () {
      // 06:00 - 10:59 -> Breakfast
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 6, 0)),
        equals(MealSlot.breakfast),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 8, 30)),
        equals(MealSlot.breakfast),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 10, 59)),
        equals(MealSlot.breakfast),
      );

      // 11:00 - 14:44 -> Lunch
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 11, 0)),
        equals(MealSlot.lunch),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 13, 0)),
        equals(MealSlot.lunch),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 14, 44)),
        equals(MealSlot.lunch),
      );

      // 14:45 - 17:59 -> Afternoon Snack
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 14, 45)),
        equals(MealSlot.afternoonSnack),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 16, 30)),
        equals(MealSlot.afternoonSnack),
      );

      // 18:00 - 21:14 -> Dinner
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 18, 0)),
        equals(MealSlot.dinner),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 20, 0)),
        equals(MealSlot.dinner),
      );

      // 21:15 - 05:59 -> Late Snack
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 21, 15)),
        equals(MealSlot.lateSnack),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 23, 45)),
        equals(MealSlot.lateSnack),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 2, 30)),
        equals(MealSlot.lateSnack),
      );
      expect(
        MealSlot.fromTime(DateTime(2026, 10, 18, 5, 59)),
        equals(MealSlot.lateSnack),
      );
    });

    test('MealSlot fromKey deserialization', () {
      expect(MealSlot.fromKey('breakfast'), equals(MealSlot.breakfast));
      expect(MealSlot.fromKey('lunch'), equals(MealSlot.lunch));
      expect(
        MealSlot.fromKey('afternoonSnack'),
        equals(MealSlot.afternoonSnack),
      );
      expect(MealSlot.fromKey('dinner'), equals(MealSlot.dinner));
      expect(MealSlot.fromKey('lateSnack'), equals(MealSlot.lateSnack));
      expect(MealSlot.fromKey('unknown'), equals(MealSlot.breakfast));
    });
  });

  group('Phase 5 - Samsung Health / Mi Fitness Workout Calculations', () {
    test('Mode 1: Speed, Pace & Dynamic Distance MET Lookup', () {
      // 5 km in 30 minutes
      final speed = WorkoutCalculator.calculateSpeedKmh(
        distanceKm: 5.0,
        durationMinutes: 30.0,
      );
      final pace = WorkoutCalculator.calculatePaceMinPerKm(
        distanceKm: 5.0,
        durationMinutes: 30.0,
      );
      expect(speed, equals(10.0)); // 10 km/h
      expect(pace, equals(6.0)); // 6.0 min/km

      // Walking dynamic METs
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Brisk Walking',
          speedKmh: 3.5,
        ),
        equals(2.8),
      );
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Brisk Walking',
          speedKmh: 4.8,
        ),
        equals(3.8),
      );
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Brisk Walking',
          speedKmh: 6.0,
        ),
        equals(5.0),
      );

      // Running dynamic METs
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Jogging / Running',
          speedKmh: 7.0,
        ),
        equals(7.5),
      );
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Outdoor Run',
          speedKmh: 9.0,
        ),
        equals(9.8),
      );
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Running Fast',
          speedKmh: 11.2,
        ),
        equals(11.5),
      );
      expect(
        WorkoutCalculator.getDynamicDistanceMet(
          activityName: 'Sprint Running',
          speedKmh: 13.0,
        ),
        equals(13.5),
      );

      // Distance Calorie Burn formula: (MET * 3.5 * weightKg / 200) * durationMinutes
      final burn = WorkoutCalculator.calculateDistanceCaloriesBurned(
        met: 10.0,
        weightKg: 70.0,
        durationMinutes: 30.0,
      );
      // (10 * 3.5 * 70 / 200) * 30 = 12.25 * 30 = 367.5 kcal
      expect(burn, equals(367.5));
    });

    test('Mode 2: Strength Sets, Reps & Rest Intermittent Burn', () {
      // 4 sets, 10 reps, 60s rest
      final activeMins =
          WorkoutCalculator.calculateStrengthActiveTimeMinutes(
        sets: 4,
        reps: 10,
      );
      // (4 * 10 * 3.5) / 60 = 140 / 60 = 2.33 mins
      expect(activeMins, equals(2.33));

      final restMins =
          WorkoutCalculator.calculateStrengthRestTimeMinutes(
        sets: 4,
        restSeconds: 60,
      );
      // ((4 - 1) * 60) / 60 = 3.0 mins
      expect(restMins, equals(3.0));

      final burn = WorkoutCalculator.calculateStrengthCaloriesBurned(
        sets: 4,
        reps: 10,
        restSeconds: 60,
        weightKg: 70.0,
      );
      // Active burn: (6.0 * 3.5 * 70 / 200) * 2.33 = 7.35 * 2.33 = 17.1255
      // Rest burn:   (1.5 * 3.5 * 70 / 200) * 3.0  = 1.8375 * 3.0 = 5.5125
      // Total ≈ 22.6 kcal
      expect(burn, closeTo(22.6, 0.2));
    });

    test('Mode 3: Rounds (Jump Rope & Sport Matches)', () {
      // Jump Rope: 550 skips -> 5.0 mins, MET 11.8
      final jumpDuration =
          WorkoutCalculator.calculateJumpRopeDurationMinutes(550);
      expect(jumpDuration, equals(5.0));

      final jumpBurn = WorkoutCalculator.calculateJumpRopeCaloriesBurned(
        skips: 550,
        weightKg: 70.0,
      );
      // (11.8 * 3.5 * 70 / 200) * 5.0 = 14.455 * 5.0 = 72.3 kcal
      expect(jumpBurn, equals(72.3));

      // Badminton Match: 3 rounds x 15 mins = 45 mins
      // Casual (MET 4.5)
      final casualBurn = WorkoutCalculator.calculateRoundsCaloriesBurned(
        rounds: 3,
        roundDurationMinutes: 15.0,
        intensity: 'casual',
        weightKg: 70.0,
      );
      // (4.5 * 3.5 * 70 / 200) * 45 = 5.5125 * 45 = 248.1 kcal
      expect(casualBurn, equals(248.1));

      // Competitive (MET 7.0)
      final matchBurn = WorkoutCalculator.calculateRoundsCaloriesBurned(
        rounds: 3,
        roundDurationMinutes: 15.0,
        intensity: 'competitive',
        weightKg: 70.0,
      );
      // (7.0 * 3.5 * 70 / 200) * 45 = 8.575 * 45 = 385.9 kcal
      expect(matchBurn, equals(385.9));
    });

    test('Automatic ExerciseMode Detection', () {
      expect(
        WorkoutCalculator.detectMode(name: 'Outdoor Running', category: 'Running'),
        equals(ExerciseMode.distance),
      );
      expect(
        WorkoutCalculator.detectMode(name: 'Weight Lifting', category: 'Gym'),
        equals(ExerciseMode.strength),
      );
      expect(
        WorkoutCalculator.detectMode(name: 'Jump Rope', category: 'Cardio'),
        equals(ExerciseMode.rounds),
      );
      expect(
        WorkoutCalculator.detectMode(name: 'Badminton Match', category: 'Sports'),
        equals(ExerciseMode.rounds),
      );
    });
  });

  group('Phase 5 - DailyLogState Grouping by 5 Slots', () {
    test('groups logs by meal slot and computes slot subtotals accurately', () {
      final logs = [
        const DailyLog(
          id: 1,
          date: '2026-10-18',
          type: 'food',
          name: 'Nasi Lemak',
          quantityOrDuration: 1.0,
          calories: 400.0,
          mealSlot: 'breakfast',
        ),
        const DailyLog(
          id: 2,
          date: '2026-10-18',
          type: 'food',
          name: 'Teh Tarik',
          quantityOrDuration: 1.0,
          calories: 140.0,
          mealSlot: 'breakfast',
        ),
        const DailyLog(
          id: 3,
          date: '2026-10-18',
          type: 'food',
          name: 'Chicken Rice',
          quantityOrDuration: 1.0,
          calories: 600.0,
          mealSlot: 'lunch',
        ),
        const DailyLog(
          id: 4,
          date: '2026-10-18',
          type: 'activity',
          name: 'Jogging',
          quantityOrDuration: 30.0,
          calories: 250.0,
        ),
      ];

      final state = DailyLogState(logs: logs);

      expect(state.logsForSlot(MealSlot.breakfast).length, equals(2));
      expect(state.caloriesForSlot(MealSlot.breakfast), equals(540.0));

      expect(state.logsForSlot(MealSlot.lunch).length, equals(1));
      expect(state.caloriesForSlot(MealSlot.lunch), equals(600.0));

      expect(state.logsForSlot(MealSlot.dinner).length, equals(0));
      expect(state.caloriesForSlot(MealSlot.dinner), equals(0.0));

      expect(state.totalCaloriesConsumed, equals(1140.0));
      expect(state.totalCaloriesBurned, equals(250.0));
    });
  });

  group('Phase 5 - UI Component Rendering Tests', () {
    testWidgets('DashboardScreen renders unified horizontal Energy & Nutrition card without duplicate meal slots', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 3600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _MockUserProfileNotifier(
              const UserProfile(
                gender: Gender.male,
                age: 26,
                heightCm: 172.0,
                weightKg: 68.0,
                activityLevel: ActivityLevel.moderatelyActive,
                goal: FitnessGoal.maintenance,
              ),
            ),
          ),
          dailyLogProvider.overrideWith(
            () => _MockDailyLogNotifier(
              const DailyLogState(
                logs: [
                  DailyLog(
                    id: 1,
                    date: '2026-10-18',
                    type: 'food',
                    name: 'Roti Canai',
                    quantityOrDuration: 1.0,
                    calories: 300.0,
                    mealSlot: 'breakfast',
                  ),
                ],
              ),
            ),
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

      // Duplicate 5 meal slots belong on Meals tab, NOT Dashboard
      expect(find.text('Breakfast'), findsNothing);
      expect(find.text('Afternoon Snack'), findsNothing);
      expect(find.text('Late Snack'), findsNothing);

      // Verify unified Energy & Nutrition readout and compact Biometrics strip
      expect(find.text('Daily Calorie Summary'), findsOneWidget);
      expect(find.text('300 kcal'), findsOneWidget);
      expect(find.text('Macro Breakdown'), findsOneWidget);
      expect(find.textContaining('BMI'), findsAtLeastNWidgets(1));
    });

    testWidgets('LogMealScreen renders 5 meal slot cards and Recent category in FoodSearchScreen', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          userProfileProvider.overrideWith(
            () => _MockUserProfileNotifier(
              const UserProfile(
                gender: Gender.female,
                age: 24,
                heightCm: 160.0,
                weightKg: 52.0,
              ),
            ),
          ),
          dailyLogProvider.overrideWith(
            () => _MockDailyLogNotifier(const DailyLogState(logs: [])),
          ),
          recentFoodsProvider.overrideWith(
            (ref) => Future.value([
              const FoodItem(
                id: 1,
                name: 'Nasi Lemak',
                portionSize: '1 plate',
                calories: 400.0,
                protein: 10.0,
                carbs: 55.0,
                fat: 16.0,
              ),
            ]),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LogMealScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify all 5 slots are rendered
      expect(find.text('Breakfast'), findsAtLeastNWidgets(1));
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Afternoon Snack'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Late Snack'), findsOneWidget);

      // Verify compact subtitle format without Rec: and short search hint
      expect(find.textContaining('06:00–10:30 • '), findsOneWidget);
      expect(find.textContaining('Rec:'), findsNothing);
      expect(find.text('Search foods...'), findsOneWidget);

      // Tapping Add opens FoodSearchScreen with Recommended | Recent | All toggle
      await tester.tap(find.text('Add').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Recent'), findsOneWidget);
      await tester.tap(find.text('Recent'));
      await tester.pumpAndSettle();

      expect(find.text('Nasi Lemak'), findsOneWidget);

      // 1-tap '+' quick log directly logs 1.0x and shows Undo toast
      await tester.tap(find.byIcon(Icons.add_circle).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(dailyLogProvider).foodCount, equals(1));
      expect(find.text('Logged Nasi Lemak'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
    });
  });
}

class _MockUserProfileNotifier extends UserProfileNotifier {
  final UserProfile? initial;
  _MockUserProfileNotifier(this.initial);

  @override
  Future<UserProfile?> build() async => initial;
}

class _MockDailyLogNotifier extends DailyLogNotifier {
  final DailyLogState initial;
  _MockDailyLogNotifier(this.initial);

  @override
  DailyLogState build() => initial;

  @override
  Future<int> addFoodLog({
    required int? itemId,
    required String name,
    required double quantity,
    required double calories,
    MealSlot? mealSlot,
  }) async {
    final slot = mealSlot ?? MealSlot.breakfast;
    final nextId = state.logs.length + 100;
    state = state.copyWith(
      logs: [
        ...state.logs,
        DailyLog(
          id: nextId,
          date: '2026-10-18',
          type: 'food',
          itemId: itemId,
          name: name,
          quantityOrDuration: quantity,
          calories: calories,
          mealSlot: slot.name,
        ),
      ],
    );
    return nextId;
  }

  @override
  Future<void> deleteLog(int id) async {
    state = state.copyWith(
      logs: state.logs.where((l) => l.id != id).toList(growable: false),
    );
  }
}
