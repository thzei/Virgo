import 'package:flutter_test/flutter_test.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/daily_log.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';
import 'package:virgo_fitness_and_diet_tracker/features/settings/models/user_profile.dart';
import 'package:virgo_fitness_and_diet_tracker/features/workouts/models/activity.dart';

void main() {
  group('FoodItem Model', () {
    test('Instantiation, serialization toMap and deserialization fromMap', () {
      const food = FoodItem(
        id: 1,
        name: 'Nasi Lemak',
        portionSize: '1 pinggan (230g)',
        calories: 389.0,
        protein: 10.2,
        carbs: 53.6,
        fat: 15.0,
        isCustom: false,
        dietaryTags: ['halal'],
      );

      final map = food.toMap();
      expect(map['id'], equals(1));
      expect(map['name'], equals('Nasi Lemak'));
      expect(map['is_custom'], equals(0));
      expect(map['dietary_tags'], equals('halal'));

      final restored = FoodItem.fromMap(map);
      expect(restored, equals(food));
      expect(restored.hashCode, equals(food.hashCode));
    });

    test('copyWith works immutably', () {
      const original = FoodItem(
        name: 'Roti Canai',
        portionSize: '1 keping',
        calories: 301.0,
        protein: 6.9,
        carbs: 46.2,
        fat: 10.0,
      );

      final modified = original.copyWith(calories: 350.0, isCustom: true);
      expect(original.calories, equals(301.0));
      expect(original.isCustom, isFalse);
      expect(modified.calories, equals(350.0));
      expect(modified.isCustom, isTrue);
      expect(modified.name, equals('Roti Canai'));
    });
  });

  group('Activity Model', () {
    test('Instantiation, serialization and deserialization', () {
      const activity = Activity(
        id: 1,
        name: 'Badminton',
        category: 'Sports',
        metValue: 7.0,
        targetFocus: 'stamina',
      );

      final map = activity.toMap();
      expect(map['id'], equals(1));
      expect(map['name'], equals('Badminton'));
      expect(map['met_value'], equals(7.0));

      final restored = Activity.fromMap(map);
      expect(restored, equals(activity));
      expect(restored.hashCode, equals(activity.hashCode));
    });

    test('copyWith works immutably', () {
      const activity = Activity(
        name: 'Walking',
        category: 'Walking',
        metValue: 3.5,
      );
      final updated = activity.copyWith(metValue: 4.0);
      expect(activity.metValue, equals(3.5));
      expect(updated.metValue, equals(4.0));
    });
  });

  group('DailyLog Model', () {
    test('DailyLog food and activity type checks and serialization', () {
      const foodLog = DailyLog(
        id: 1,
        date: '2026-10-18',
        type: 'food',
        itemId: 10,
        name: 'Teh Tarik',
        quantityOrDuration: 1.0,
        calories: 140.0,
      );

      expect(foodLog.isFood, isTrue);
      expect(foodLog.isActivity, isFalse);

      final map = foodLog.toMap();
      final restored = DailyLog.fromMap(map);
      expect(restored, equals(foodLog));
      expect(restored.hashCode, equals(foodLog.hashCode));

      const actLog = DailyLog(
        id: 2,
        date: '2026-10-18',
        type: 'activity',
        itemId: 3,
        name: 'Jogging',
        quantityOrDuration: 30.0,
        calories: 250.0,
      );
      expect(actLog.isFood, isFalse);
      expect(actLog.isActivity, isTrue);
    });
  });

  group('UserProfile Model', () {
    test('UserProfile serialization, deserialization and copyWith', () {
      const profile = UserProfile(
        gender: Gender.male,
        age: 28,
        heightCm: 175.0,
        weightKg: 72.0,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: FitnessGoal.weightLoss,
        dietaryPreferences: ['halal', 'vegetarian'],
        isAthlete: false,
      );

      final map = profile.toMap();
      expect(map['dietary_preferences'], equals('halal,vegetarian'));
      expect(map['is_athlete'], equals(0));

      final restored = UserProfile.fromMap(map);
      expect(restored, equals(profile));
      expect(restored.hashCode, equals(profile.hashCode));

      final updated = profile.copyWith(weightKg: 70.0, isAthlete: true);
      expect(profile.weightKg, equals(72.0));
      expect(profile.isAthlete, isFalse);
      expect(updated.weightKg, equals(70.0));
      expect(updated.isAthlete, isTrue);
    });
  });
}
