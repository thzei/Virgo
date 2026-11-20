import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:virgo_fitness_and_diet_tracker/core/database/database_helper.dart';
import 'package:virgo_fitness_and_diet_tracker/features/meals/models/food_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Food Category Invariants & Verification Tests', () {
    late Database db;

    setUp(() async {
      db = await openDatabase(
        inMemoryDatabasePath,
        version: 3,
        onCreate: (db, version) async {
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
        },
      );
      await DatabaseHelper.instance.seedInitialData(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
        'Greek Yogurt and Guava & Papaya Slices have foodCategory == snacks_fruits',
        () async {
      final greekYogurt = await db.query(
        'foods',
        where: 'name LIKE ?',
        whereArgs: ['%Greek Yogurt%'],
      );
      expect(greekYogurt.isNotEmpty, isTrue);
      expect(greekYogurt.first['food_category'], equals('snacks_fruits'));

      final guava = await db.query(
        'foods',
        where: 'name LIKE ?',
        whereArgs: ['%Guava%'],
      );
      expect(guava.isNotEmpty, isTrue);
      expect(guava.first['food_category'], equals('snacks_fruits'));
    });

    test(
        'Greek Yogurt and Guava & Papaya Slices NEVER appear under drinks category',
        () async {
      final drinks = await db.query(
        'foods',
        where: "food_category = 'drinks'",
      );
      expect(drinks.isNotEmpty, isTrue);

      final drinkNames = drinks.map((f) => f['name'] as String).toList();
      for (final name in drinkNames) {
        expect(name.contains('Greek Yogurt'), isFalse);
        expect(name.contains('Guava'), isFalse);
        expect(name.contains('Papaya'), isFalse);
      }

      // Check drinks contain true beverages
      expect(
        drinkNames.any((n) => n.contains('Kopi') || n.contains('Soy Milk') || n.contains('Teh')),
        isTrue,
      );
    });

    test(
        'FoodItem model properly serializes and deserializes explicit foodCategory and mealSlots',
        () {
      const food = FoodItem(
        name: 'Greek Yogurt',
        portionSize: '1 cup (150g)',
        calories: 130.0,
        protein: 15.0,
        carbs: 6.0,
        fat: 4.0,
        foodCategory: 'snacks_fruits',
        mealSlots: 'breakfast,afternoon_snack,late_snack',
        healthTier: 1,
      );

      final map = food.toMap();
      expect(map['food_category'], equals('snacks_fruits'));
      expect(map['meal_slots'], equals('breakfast,afternoon_snack,late_snack'));
      expect(map['health_tier'], equals(1));

      final fromMap = FoodItem.fromMap(map);
      expect(fromMap.foodCategory, equals('snacks_fruits'));
      expect(fromMap.mealSlots, equals('breakfast,afternoon_snack,late_snack'));
      expect(fromMap.healthTier, equals(1));
    });
  });
}
