import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/activity.dart';
import '../../models/daily_log.dart';
import '../../models/food_item.dart';
import '../../models/weight_log.dart';

@immutable
class MacroSummary {
  final double totalCarbsGrams;
  final double totalProteinGrams;
  final double totalFatGrams;
  final double carbsPercent;
  final double proteinPercent;
  final double fatPercent;

  const MacroSummary({
    required this.totalCarbsGrams,
    required this.totalProteinGrams,
    required this.totalFatGrams,
    required this.carbsPercent,
    required this.proteinPercent,
    required this.fatPercent,
  });

  const MacroSummary.zero()
      : totalCarbsGrams = 0.0,
        totalProteinGrams = 0.0,
        totalFatGrams = 0.0,
        carbsPercent = 0.0,
        proteinPercent = 0.0,
        fatPercent = 0.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MacroSummary &&
          runtimeType == other.runtimeType &&
          totalCarbsGrams == other.totalCarbsGrams &&
          totalProteinGrams == other.totalProteinGrams &&
          totalFatGrams == other.totalFatGrams &&
          carbsPercent == other.carbsPercent &&
          proteinPercent == other.proteinPercent &&
          fatPercent == other.fatPercent;

  @override
  int get hashCode =>
      totalCarbsGrams.hashCode ^
      totalProteinGrams.hashCode ^
      totalFatGrams.hashCode ^
      carbsPercent.hashCode ^
      proteinPercent.hashCode ^
      fatPercent.hashCode;

  @override
  String toString() =>
      'MacroSummary(C: ${totalCarbsGrams}g ($carbsPercent%), P: ${totalProteinGrams}g ($proteinPercent%), F: ${totalFatGrams}g ($fatPercent%))';
}

@immutable
class DailySummary {
  final String date;
  final double caloriesEaten;
  final double caloriesBurned;
  final double netCalories;
  final int foodCount;
  final int activityCount;

  const DailySummary({
    required this.date,
    required this.caloriesEaten,
    required this.caloriesBurned,
    required this.netCalories,
    required this.foodCount,
    required this.activityCount,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailySummary &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          caloriesEaten == other.caloriesEaten &&
          caloriesBurned == other.caloriesBurned &&
          netCalories == other.netCalories &&
          foodCount == other.foodCount &&
          activityCount == other.activityCount;

  @override
  int get hashCode =>
      date.hashCode ^
      caloriesEaten.hashCode ^
      caloriesBurned.hashCode ^
      netCalories.hashCode ^
      foodCount.hashCode ^
      activityCount.hashCode;

  @override
  String toString() {
    return 'DailySummary(date: $date, eaten: $caloriesEaten, burned: $caloriesBurned, net: $netCalories, foods: $foodCount, activities: $activityCount)';
  }
}

class DatabaseHelper {
  static const String _dbName = 'virgo_tracker.db';
  static const int _dbVersion = 3;

  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  Database? _database;

  void setDatabase(Database? db) {
    _database = db;
  }

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    final exists = await databaseExists(path);

    if (!exists) {
      // Ensure directory exists
      try {
        await Directory(dirname(path)).create(recursive: true);
      } catch (_) {}

      // Hydrate from bundled Malaysian Food Composition Database (MyFCD) asset
      bool copied = false;
      try {
        final ByteData data =
            await rootBundle.load('assets/db/preloaded_myfcd.db');
        final List<int> bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        if (bytes.isNotEmpty) {
          await File(path).writeAsBytes(bytes, flush: true);
          copied = true;
        }
      } catch (_) {
        copied = false;
      }

      if (copied) {
        final db = await openDatabase(
          path,
          version: _dbVersion,
          onUpgrade: _onUpgrade,
        );
        await _ensureTablesAndIndexes(db);
        return db;
      }
    }

    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    await _ensureTablesAndIndexes(db);
    return db;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await _ensureTablesAndIndexes(db);
  }

  Future<void> _onCreate(Database db, int version) async {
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
        default_mode TEXT,
        is_bodyweight INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_dietary_tags (
        tag TEXT PRIMARY KEY,
        label TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_workout_categories (
        name TEXT PRIMARY KEY
      )
    ''');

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
        logged_at TEXT,
        FOREIGN KEY(item_id) REFERENCES foods(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        weight REAL NOT NULL
      )
    ''');

    await _createIndexes(db);
    await seedInitialData(db);
  }

  Future<void> _ensureTablesAndIndexes(Database db) async {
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
        default_mode TEXT,
        is_bodyweight INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_dietary_tags (
        tag TEXT PRIMARY KEY,
        label TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_workout_categories (
        name TEXT PRIMARY KEY
      )
    ''');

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
        logged_at TEXT,
        FOREIGN KEY(item_id) REFERENCES foods(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        weight REAL NOT NULL
      )
    ''');

    // Dynamic column migration for foods
    final foodColumnsResult = await db.rawQuery('PRAGMA table_info(foods)');
    final existingFoodColumns =
        foodColumnsResult.map((r) => r['name'] as String).toSet();
    if (!existingFoodColumns.contains('food_category')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN food_category TEXT NOT NULL DEFAULT 'protein_mains'",
      );
    }
    if (!existingFoodColumns.contains('meal_slots')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN meal_slots TEXT NOT NULL DEFAULT 'lunch,dinner'",
      );
    }
    if (!existingFoodColumns.contains('health_tier')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN health_tier INTEGER NOT NULL DEFAULT 1",
      );
    }

    // Dynamic column migration for daily_logs to support Phase 5
    final columnsResult = await db.rawQuery('PRAGMA table_info(daily_logs)');
    final existingColumns =
        columnsResult.map((r) => r['name'] as String).toSet();
    final requiredColumns = <String, String>{
      'meal_slot': 'TEXT',
      'exercise_mode': 'TEXT',
      'distance_km': 'REAL',
      'sets_count': 'INTEGER',
      'reps_count': 'INTEGER',
      'weight_lifted_kg': 'REAL',
      'rounds_count': 'INTEGER',
      'skips_count': 'INTEGER',
      'logged_at': 'TEXT',
    };
    for (final entry in requiredColumns.entries) {
      if (!existingColumns.contains(entry.key)) {
        await db.execute(
          'ALTER TABLE daily_logs ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }

    // Dynamic column migration for activities to support Phase 6 & Bodyweight inheritance
    final actColumnsResult = await db.rawQuery('PRAGMA table_info(activities)');
    final existingActColumns =
        actColumnsResult.map((r) => r['name'] as String).toSet();
    if (!existingActColumns.contains('default_mode')) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN default_mode TEXT',
      );
    }
    if (!existingActColumns.contains('is_bodyweight')) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN is_bodyweight INTEGER DEFAULT 0',
      );
    }

    await _createIndexes(db);

    // Deduplicate and normalize pre-existing foods and activities
    await db.execute('''
      UPDATE foods SET name = 'Steamed Fish with Rice & Ulam' WHERE name LIKE '%Balanced Plate Split%';
    ''');
    await db.execute('''
      UPDATE activities SET category = 'Gym' WHERE LOWER(category) = 'gym';
    ''');
    await db.execute('''
      UPDATE activities SET category = 'Calisthenics' WHERE LOWER(category) = 'calisthenics';
    ''');
    await db.execute('''
      UPDATE activities SET category = 'Cardio' WHERE LOWER(category) IN ('cardio', 'walking');
    ''');
    await db.execute('''
      UPDATE activities SET category = 'Sports' WHERE LOWER(category) IN ('sports', 'hiit');
    ''');
    await db.execute('''
      UPDATE activities SET is_bodyweight = 1
      WHERE LOWER(category) IN ('calisthenics', 'yoga & mobility')
         OR LOWER(name) LIKE '%bodyweight%'
         OR LOWER(name) LIKE '%push-up%'
         OR LOWER(name) LIKE '%pull-up%'
         OR LOWER(name) LIKE '%air squat%'
         OR LOWER(name) LIKE '%lunge%'
         OR LOWER(name) LIKE '%plank%'
         OR LOWER(name) LIKE '%dip%';
    ''');
    await db.execute('''
      DELETE FROM foods WHERE id NOT IN (
        SELECT MIN(id) FROM foods GROUP BY name, is_custom
      )
    ''');
    await db.execute('''
      DELETE FROM activities WHERE id NOT IN (
        SELECT MIN(id) FROM activities GROUP BY name
      )
    ''');

    // Clean re-seed if explicit food categories are missing or less than 40 foods
    final greekYogurtCheck = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM foods WHERE name = 'Greek Yogurt' AND food_category = 'snacks_fruits'",
      ),
    );
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM foods WHERE is_custom = 0'),
    );
    final actCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM activities'),
    );
    final yogaCheck = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM activities WHERE category = 'Yoga & Mobility'",
      ),
    );

    if (greekYogurtCheck == null ||
        greekYogurtCheck == 0 ||
        count == null ||
        count < 40 ||
        actCount == null ||
        actCount < 27) {
      await db.execute('DELETE FROM foods WHERE is_custom = 0');
      await db.execute('DELETE FROM activities');
      await seedInitialData(db);
    } else if (yogaCheck == null || yogaCheck == 0) {
      await seedInitialData(db);
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_foods_name ON foods(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_daily_logs_date ON daily_logs(date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_activities_name ON activities(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_weight_logs_date ON weight_logs(date)',
    );
  }

  /// Seeds authentic Malaysian Food Composition Database (MyFCD) dataset (40 items across 5 meal slots)
  /// and specific exercise movements across Gym, Calisthenics, Cardio, and Sports.
  Future<void> seedInitialData(Database db) async {
    // Defensive check: ensure version 3+ columns and custom tables exist before batch insert
    final foodCols = await db.rawQuery('PRAGMA table_info(foods)');
    final existingCols = foodCols.map((r) => r['name'] as String).toSet();
    if (!existingCols.contains('food_category')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN food_category TEXT NOT NULL DEFAULT 'protein_mains'",
      );
    }
    if (!existingCols.contains('meal_slots')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN meal_slots TEXT NOT NULL DEFAULT 'lunch,dinner'",
      );
    }
    if (!existingCols.contains('health_tier')) {
      await db.execute(
        "ALTER TABLE foods ADD COLUMN health_tier INTEGER NOT NULL DEFAULT 1",
      );
    }

    final actCols = await db.rawQuery('PRAGMA table_info(activities)');
    final existingActCols = actCols.map((r) => r['name'] as String).toSet();
    if (!existingActCols.contains('default_mode')) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN default_mode TEXT',
      );
    }
    if (!existingActCols.contains('is_bodyweight')) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN is_bodyweight INTEGER DEFAULT 0',
      );
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_dietary_tags (
        tag TEXT PRIMARY KEY,
        label TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_workout_categories (
        name TEXT PRIMARY KEY
      )
    ''');

    final batch = db.batch();

    final defaultFoods = <Map<String, dynamic>>[
      // ─── RICE & NOODLES (food_category: 'rice_noodles') ───
      {
        'name': 'Nasi Lemak with Sambal & Egg',
        'portion_size': '1 plate (230g)',
        'calories': 400.0,
        'protein': 10.0,
        'carbs': 55.0,
        'fat': 16.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'breakfast,lunch',
        'health_tier': 2,
      },
      {
        'name': 'Hainanese Chicken Rice',
        'portion_size': '1 plate (300g)',
        'calories': 580.0,
        'protein': 28.0,
        'carbs': 68.0,
        'fat': 22.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 2,
      },
      {
        'name': 'Brown Rice with Grilled Chicken',
        'portion_size': '1 plate (320g)',
        'calories': 450.0,
        'protein': 38.0,
        'carbs': 52.0,
        'fat': 9.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Asam Laksa Penang',
        'portion_size': '1 bowl (380g)',
        'calories': 420.0,
        'protein': 19.5,
        'carbs': 64.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Chicken Congee',
        'portion_size': '1 bowl (300g)',
        'calories': 210.0,
        'protein': 16.0,
        'carbs': 32.0,
        'fat': 2.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'breakfast,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Chapati with Dhal',
        'portion_size': '2 pieces (120g)',
        'calories': 260.0,
        'protein': 9.5,
        'carbs': 46.0,
        'fat': 4.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'breakfast,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Mihun Sup (Chicken Vermicelli)',
        'portion_size': '1 bowl (350g)',
        'calories': 320.0,
        'protein': 20.0,
        'carbs': 48.0,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'breakfast,lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Lentil Dhal with Jeera Rice',
        'portion_size': '1 plate (320g)',
        'calories': 380.0,
        'protein': 14.0,
        'carbs': 68.0,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Mee Rebus Johor',
        'portion_size': '1 bowl (350g)',
        'calories': 460.0,
        'protein': 18.0,
        'carbs': 65.0,
        'fat': 14.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 2,
      },
      {
        'name': 'Mee Goreng Mamak',
        'portion_size': '1 plate (230g)',
        'calories': 500.0,
        'protein': 15.0,
        'carbs': 65.0,
        'fat': 20.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'dinner',
        'health_tier': 3,
      },
      {
        'name': 'Char Kway Teow',
        'portion_size': '1 plate (250g)',
        'calories': 742.0,
        'protein': 22.8,
        'carbs': 76.5,
        'fat': 38.4,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'dinner',
        'health_tier': 3,
      },
      {
        'name': 'Chee Cheong Fun',
        'portion_size': '1 plate (180g)',
        'calories': 235.0,
        'protein': 3.5,
        'carbs': 48.0,
        'fat': 3.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'breakfast',
        'health_tier': 2,
      },
      {
        'name': 'Nasi Kandar (Chicken & Curry)',
        'portion_size': '1 plate (400g)',
        'calories': 680.0,
        'protein': 34.0,
        'carbs': 75.0,
        'fat': 28.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 2,
      },
      {
        'name': 'Nasi Kerabu with Ayam Percik',
        'portion_size': '1 plate (350g)',
        'calories': 520.0,
        'protein': 31.0,
        'carbs': 62.0,
        'fat': 16.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'rice_noodles',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },

      // ─── PROTEIN & MAINS (food_category: 'protein_mains') ───
      {
        'name': 'Grilled Salmon & Broccoli',
        'portion_size': '1 fillet (200g)',
        'calories': 340.0,
        'protein': 34.0,
        'carbs': 6.0,
        'fat': 20.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Ayam Percik',
        'portion_size': '1 piece (150g)',
        'calories': 280.0,
        'protein': 26.0,
        'carbs': 9.0,
        'fat': 15.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Ikan Kembung Bakar',
        'portion_size': '1 piece (160g)',
        'calories': 210.0,
        'protein': 28.0,
        'carbs': 3.0,
        'fat': 9.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Half-Boiled Eggs (2 eggs)',
        'portion_size': '2 eggs (100g)',
        'calories': 143.0,
        'protein': 12.6,
        'carbs': 0.8,
        'fat': 9.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'breakfast,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Hard Boiled Egg',
        'portion_size': '1 piece (50g)',
        'calories': 78.0,
        'protein': 6.5,
        'carbs': 0.6,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Scrambled Eggs & Spinach',
        'portion_size': '2 eggs (140g)',
        'calories': 175.0,
        'protein': 13.5,
        'carbs': 2.5,
        'fat': 12.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'breakfast',
        'health_tier': 1,
      },
      {
        'name': 'Tofu & Tempe Stir-Fry',
        'portion_size': '1 plate (160g)',
        'calories': 210.0,
        'protein': 16.0,
        'carbs': 11.0,
        'fat': 12.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Sup Ayam',
        'portion_size': '1 bowl (280g)',
        'calories': 150.0,
        'protein': 22.0,
        'carbs': 4.5,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Beef Ginger Stir-Fry',
        'portion_size': '1 plate (180g)',
        'calories': 260.0,
        'protein': 28.0,
        'carbs': 7.0,
        'fat': 13.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Steamed Fish with Rice & Ulam',
        'portion_size': '1 plate (350g)',
        'calories': 430.0,
        'protein': 35.0,
        'carbs': 46.0,
        'fat': 11.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Yong Tau Foo Soup (Clear Broth)',
        'portion_size': '1 bowl (300g)',
        'calories': 250.0,
        'protein': 22.0,
        'carbs': 18.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Soto Ayam with Begedil',
        'portion_size': '1 bowl (320g)',
        'calories': 360.0,
        'protein': 24.0,
        'carbs': 42.0,
        'fat': 11.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 2,
      },
      {
        'name': 'Satay Ayam with Cucumber (3 sticks)',
        'portion_size': '3 sticks (90g)',
        'calories': 195.0,
        'protein': 14.0,
        'carbs': 9.0,
        'fat': 11.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'dinner,late_snack',
        'health_tier': 2,
      },
      {
        'name': 'Tofu Sambal Petai',
        'portion_size': '1 plate (150g)',
        'calories': 180.0,
        'protein': 12.0,
        'carbs': 10.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Ikan Bakar Pari with Air Asam',
        'portion_size': '1 serving (180g)',
        'calories': 210.0,
        'protein': 29.0,
        'carbs': 4.0,
        'fat': 8.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Bak Kut Teh (Herbal Chicken Claypot)',
        'portion_size': '1 bowl (350g)',
        'calories': 390.0,
        'protein': 32.0,
        'carbs': 12.0,
        'fat': 24.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'dinner',
        'health_tier': 2,
      },
      {
        'name': 'Tom Yum Seafood Soup',
        'portion_size': '1 bowl (300g)',
        'calories': 220.0,
        'protein': 21.0,
        'carbs': 14.0,
        'fat': 8.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },
      {
        'name': 'Sayur Kangkung Belacan',
        'portion_size': '1 serving (120g)',
        'calories': 95.0,
        'protein': 3.8,
        'carbs': 5.2,
        'fat': 6.8,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'protein_mains',
        'meal_slots': 'lunch,dinner',
        'health_tier': 1,
      },

      // ─── SNACKS & FRUITS (food_category: 'snacks_fruits') ───
      {
        'name': 'Greek Yogurt',
        'portion_size': '1 cup (150g)',
        'calories': 130.0,
        'protein': 15.0,
        'carbs': 6.0,
        'fat': 4.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Guava & Papaya Slices',
        'portion_size': '1 cup (150g)',
        'calories': 65.0,
        'protein': 1.2,
        'carbs': 15.0,
        'fat': 0.4,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Banana',
        'portion_size': '1 medium (118g)',
        'calories': 105.0,
        'protein': 1.3,
        'carbs': 27.0,
        'fat': 0.3,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Raw Almonds',
        'portion_size': '1 handful (28g)',
        'calories': 164.0,
        'protein': 6.0,
        'carbs': 6.0,
        'fat': 14.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Boiled Edamame',
        'portion_size': '1 bowl (100g)',
        'calories': 122.0,
        'protein': 11.0,
        'carbs': 9.0,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 1,
      },
      {
        'name': 'Steamed Sweet Potato',
        'portion_size': '1 piece (130g)',
        'calories': 112.0,
        'protein': 2.0,
        'carbs': 26.0,
        'fat': 0.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 1,
      },
      {
        'name': 'Rolled Oats with Berries',
        'portion_size': '1 bowl (180g)',
        'calories': 160.0,
        'protein': 5.0,
        'carbs': 29.0,
        'fat': 2.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Tau Foo Fah',
        'portion_size': '1 bowl (180g)',
        'calories': 125.0,
        'protein': 6.5,
        'carbs': 22.0,
        'fat': 1.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Roasted Chickpeas',
        'portion_size': '1 cup (50g)',
        'calories': 180.0,
        'protein': 9.0,
        'carbs': 27.0,
        'fat': 3.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 1,
      },
      {
        'name': 'Pisang Goreng',
        'portion_size': '3 pieces (100g)',
        'calories': 198.0,
        'protein': 1.8,
        'carbs': 34.0,
        'fat': 6.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Roti Canai with Dhal',
        'portion_size': '1 piece (95g)',
        'calories': 300.0,
        'protein': 7.0,
        'carbs': 45.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast',
        'health_tier': 2,
      },
      {
        'name': 'Roti Telur',
        'portion_size': '1 piece (120g)',
        'calories': 350.0,
        'protein': 11.5,
        'carbs': 46.0,
        'fat': 13.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast,late_snack',
        'health_tier': 3,
      },
      {
        'name': 'Tosai / Thosai with Chutney',
        'portion_size': '1 piece (100g)',
        'calories': 165.0,
        'protein': 4.0,
        'carbs': 29.0,
        'fat': 3.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast',
        'health_tier': 1,
      },
      {
        'name': 'Idli with Sambar (2 pieces)',
        'portion_size': '2 pieces (120g)',
        'calories': 130.0,
        'protein': 5.0,
        'carbs': 26.0,
        'fat': 0.8,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast',
        'health_tier': 1,
      },
      {
        'name': 'Karipap Kentang (Curry Puff)',
        'portion_size': '1 piece (60g)',
        'calories': 190.0,
        'protein': 3.0,
        'carbs': 22.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Cucur Badak',
        'portion_size': '2 pieces (80g)',
        'calories': 170.0,
        'protein': 2.5,
        'carbs': 26.0,
        'fat': 6.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Kuih Seri Muka',
        'portion_size': '1 piece (60g)',
        'calories': 145.0,
        'protein': 2.5,
        'carbs': 24.0,
        'fat': 4.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Kuih Lapis',
        'portion_size': '1 piece (60g)',
        'calories': 130.0,
        'protein': 1.5,
        'carbs': 28.0,
        'fat': 1.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Popiah Basah (Fresh Spring Roll)',
        'portion_size': '1 roll (100g)',
        'calories': 140.0,
        'protein': 4.2,
        'carbs': 21.0,
        'fat': 4.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 1,
      },
      {
        'name': 'Vadai (Masala / Ulundu)',
        'portion_size': '1 piece (50g)',
        'calories': 150.0,
        'protein': 4.5,
        'carbs': 16.0,
        'fat': 7.8,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Hainan Kaya Butter Toast',
        'portion_size': '2 slices (80g)',
        'calories': 240.0,
        'protein': 4.2,
        'carbs': 32.0,
        'fat': 10.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'snacks_fruits',
        'meal_slots': 'breakfast',
        'health_tier': 2,
      },
      {
        'name': 'Bubur Cha Cha',
        'portion_size': '1 bowl (150g)',
        'calories': 185.0,
        'protein': 2.0,
        'carbs': 32.0,
        'fat': 5.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'snacks_fruits',
        'meal_slots': 'afternoon_snack',
        'health_tier': 3,
      },

      // ─── DRINKS (food_category: 'drinks') ───
      {
        'name': 'Soy Milk (Low Sugar / Warm)',
        'portion_size': '1 cup (250ml)',
        'calories': 95.0,
        'protein': 7.0,
        'carbs': 11.0,
        'fat': 2.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Cham O Ais (Unsweetened)',
        'portion_size': '1 glass (250ml)',
        'calories': 30.0,
        'protein': 0.4,
        'carbs': 7.0,
        'fat': 0.1,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Kopi O Kosong',
        'portion_size': '1 cup (200ml)',
        'calories': 5.0,
        'protein': 0.3,
        'carbs': 0.8,
        'fat': 0.1,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Kopi O Kurang Manis',
        'portion_size': '1 cup (200ml)',
        'calories': 60.0,
        'protein': 0.5,
        'carbs': 14.0,
        'fat': 0.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack',
        'health_tier': 2,
      },
      {
        'name': 'Teh Tarik Kurang Manis',
        'portion_size': '1 cup (200ml)',
        'calories': 110.0,
        'protein': 2.8,
        'carbs': 17.0,
        'fat': 3.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack',
        'health_tier': 3,
      },
      {
        'name': 'Whey / Soy Protein Shake',
        'portion_size': '1 shaker (300ml)',
        'calories': 140.0,
        'protein': 26.0,
        'carbs': 3.0,
        'fat': 2.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Chamomile Herbal Tea',
        'portion_size': '1 cup (200ml)',
        'calories': 2.0,
        'protein': 0.1,
        'carbs': 0.4,
        'fat': 0.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
        'food_category': 'drinks',
        'meal_slots': 'afternoon_snack,late_snack',
        'health_tier': 1,
      },
      {
        'name': 'Low-Fat Milk',
        'portion_size': '1 glass (250ml)',
        'calories': 120.0,
        'protein': 8.5,
        'carbs': 12.0,
        'fat': 3.8,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
        'food_category': 'drinks',
        'meal_slots': 'breakfast,late_snack',
        'health_tier': 1,
      },
    ];

    final existingFoods = await db.query(
      'foods',
      columns: ['name'],
      where: 'is_custom = 0',
    );
    final existingFoodNames =
        existingFoods.map((f) => f['name'] as String).toSet();

    for (final food in defaultFoods) {
      if (!existingFoodNames.contains(food['name'])) {
        batch.insert('foods', food);
      }
    }

    final defaultActivities = <Map<String, dynamic>>[
      // ─── 1. GYM & RESISTANCE (Strength Mode) ───
      {
        'name': 'Barbell Squat',
        'category': 'Gym',
        'met_value': 6.0,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Flat Bench Press',
        'category': 'Gym',
        'met_value': 5.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Barbell Deadlift',
        'category': 'Gym',
        'met_value': 6.0,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Overhead Press',
        'category': 'Gym',
        'met_value': 5.0,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Lat Pulldown',
        'category': 'Gym',
        'met_value': 4.8,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Dumbbell Bicep Curls',
        'category': 'Gym',
        'met_value': 4.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Tricep Pushdown',
        'category': 'Gym',
        'met_value': 4.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Leg Press',
        'category': 'Gym',
        'met_value': 5.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },

      // ─── 2. CALISTHENICS (Strength Mode / Bodyweight) ───
      {
        'name': 'Standard Push-ups',
        'category': 'Calisthenics',
        'met_value': 5.0,
        'target_focus': 'muscle',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Diamond Push-ups',
        'category': 'Calisthenics',
        'met_value': 5.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Bodyweight Air Squats',
        'category': 'Calisthenics',
        'met_value': 5.0,
        'target_focus': 'balanced',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Walking Lunges',
        'category': 'Calisthenics',
        'met_value': 5.2,
        'target_focus': 'balanced',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Pull-ups',
        'category': 'Calisthenics',
        'met_value': 6.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Core Plank',
        'category': 'Calisthenics',
        'met_value': 3.8,
        'target_focus': 'balanced',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Dips',
        'category': 'Calisthenics',
        'met_value': 5.8,
        'target_focus': 'muscle',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },

      // ─── 3. CARDIO (Distance Mode) ───
      {
        'name': 'Outdoor Running',
        'category': 'Cardio',
        'met_value': 8.5,
        'target_focus': 'stamina',
        'default_mode': 'distance',
      },
      {
        'name': 'Treadmill Run',
        'category': 'Cardio',
        'met_value': 8.0,
        'target_focus': 'stamina',
        'default_mode': 'distance',
      },
      {
        'name': 'Outdoor Road Cycling',
        'category': 'Cardio',
        'met_value': 7.5,
        'target_focus': 'stamina',
        'default_mode': 'distance',
      },
      {
        'name': 'Stationary Bike',
        'category': 'Cardio',
        'met_value': 6.8,
        'target_focus': 'stamina',
        'default_mode': 'distance',
      },
      {
        'name': 'Brisk Walking',
        'category': 'Cardio',
        'met_value': 3.8,
        'target_focus': 'balanced',
        'default_mode': 'distance',
      },
      {
        'name': 'Rowing Machine',
        'category': 'Cardio',
        'met_value': 7.0,
        'target_focus': 'stamina',
        'default_mode': 'distance',
      },

      // ─── 4. SPORTS & HIIT (Rounds Mode) ───
      {
        'name': 'Badminton (Match/Casual)',
        'category': 'Sports',
        'met_value': 5.5,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },
      {
        'name': 'Jump Rope',
        'category': 'Sports',
        'met_value': 11.8,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },
      {
        'name': 'Futsal / Football',
        'category': 'Sports',
        'met_value': 8.0,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },
      {
        'name': 'Basketball',
        'category': 'Sports',
        'met_value': 7.5,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },
      {
        'name': 'Boxing',
        'category': 'Sports',
        'met_value': 7.8,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },
      {
        'name': 'HIIT Circuit',
        'category': 'Sports',
        'met_value': 8.0,
        'target_focus': 'stamina',
        'default_mode': 'rounds',
      },

      // ─── 5. YOGA & MOBILITY ───
      {
        'name': 'Vinyasa Flow Yoga',
        'category': 'Yoga & Mobility',
        'met_value': 4.0,
        'target_focus': 'balanced',
        'default_mode': 'rounds',
        'is_bodyweight': 1,
      },
      {
        'name': 'Hatha Yoga & Stretching',
        'category': 'Yoga & Mobility',
        'met_value': 2.5,
        'target_focus': 'balanced',
        'default_mode': 'rounds',
        'is_bodyweight': 1,
      },
      {
        'name': 'Core Pilates',
        'category': 'Yoga & Mobility',
        'met_value': 3.8,
        'target_focus': 'balanced',
        'default_mode': 'strength',
        'is_bodyweight': 1,
      },
      {
        'name': 'Full-Body Mobility',
        'category': 'Yoga & Mobility',
        'met_value': 3.0,
        'target_focus': 'balanced',
        'default_mode': 'rounds',
        'is_bodyweight': 1,
      },
    ];

    final existingActs = await db.query(
      'activities',
      columns: ['name'],
    );
    final existingActNames = existingActs
        .map((a) => (a['name'] as String).toLowerCase())
        .toSet();

    for (final act in defaultActivities) {
      if (!existingActNames.contains((act['name'] as String).toLowerCase())) {
        batch.insert('activities', act, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    await batch.commit(noResult: true);
  }

  /// Public entry-point that seeds authentic MyFCD data and categorized activities.
  /// Safe to call at any time without duplicating existing records.
  Future<void> seedDefaultData() async {
    final db = await database;
    final foodCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM foods WHERE is_custom = 0'),
    );
    final actCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM activities'),
    );
    final yogaCount = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM activities WHERE category = 'Yoga & Mobility'",
      ),
    );
    if ((foodCount == null || foodCount < 40) ||
        (actCount == null || actCount < 27) ||
        (yogaCount == null || yogaCount == 0)) {
      await seedInitialData(db);
    }
  }

  /// Alias for backward compatibility.
  Future<void> seedDefaultMalaysianData() => seedDefaultData();

  // --- FOOD OPERATIONS ---

  /// Inserts a new custom or standard food item.
  Future<int> insertFood(FoodItem food) async {
    final db = await database;
    final map = food.toMap();
    return await db.insert(
      'foods',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieves a food item by its ID.
  Future<FoodItem?> getFoodById(int id) async {
    final db = await database;
    final res = await db.query(
      'foods',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isNotEmpty) {
      return FoodItem.fromMap(res.first);
    }
    return null;
  }

  /// Searches foods by keyword with optional dietary tag filtering (e.g. 'halal', 'vegetarian').
  Future<List<FoodItem>> searchFoods(
    String query, {
    List<String>? dietaryTags,
  }) async {
    final db = await database;
    String whereClause = 'name LIKE ?';
    List<dynamic> whereArgs = ['%$query%'];

    if (dietaryTags != null && dietaryTags.isNotEmpty) {
      for (final tag in dietaryTags) {
        whereClause += ' AND dietary_tags LIKE ?';
        whereArgs.add('%$tag%');
      }
    }

    final res = await db.query(
      'foods',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'name ASC',
    );
    return res.map(FoodItem.fromMap).toList(growable: false);
  }

  /// Returns all foods with optional filter for custom foods only.
  Future<List<FoodItem>> getAllFoods({bool customOnly = false}) async {
    final db = await database;
    final res = await db.query(
      'foods',
      where: customOnly ? 'is_custom = 1' : null,
      orderBy: 'name ASC',
    );
    return res.map(FoodItem.fromMap).toList(growable: false);
  }

  /// Updates an existing food item.
  Future<int> updateFood(FoodItem food) async {
    if (food.id == null) return 0;
    final db = await database;
    return await db.update(
      'foods',
      food.toMap(),
      where: 'id = ?',
      whereArgs: [food.id],
    );
  }

  /// Deletes a food item by ID.
  Future<int> deleteFood(int id) async {
    final db = await database;
    return await db.delete('foods', where: 'id = ?', whereArgs: [id]);
  }

  /// Retrieves the distinct most recently logged foods up to [limit].
  Future<List<FoodItem>> getRecentFoods({int limit = 10}) async {
    final db = await database;
    final res = await db.rawQuery('''
      SELECT f.*, MAX(dl.id) as max_log_id
      FROM daily_logs dl
      JOIN foods f ON dl.item_id = f.id
      WHERE dl.type = 'food' AND dl.item_id IS NOT NULL
      GROUP BY f.id
      ORDER BY max_log_id DESC
      LIMIT ?
    ''', [limit]);
    return res.map(FoodItem.fromMap).toList(growable: false);
  }

  // --- ACTIVITY OPERATIONS ---

  /// Built-in default workout categories.
  static const List<String> builtInWorkoutCategories = [
    'Gym',
    'Calisthenics',
    'Cardio',
    'Sports',
    'Yoga & Mobility',
  ];

  /// Built-in default dietary tags (tagKey -> displayLabel).
  static const Map<String, String> builtInDietaryTags = {
    'halal': 'Halal',
    'vegetarian': 'Vegetarian',
    'lactose_free': 'Lactose Free',
  };

  /// Inserts a new activity.
  Future<int> insertActivity(Activity activity) async {
    final db = await database;
    final cat = activity.category.trim();
    if (cat.isNotEmpty) {
      await insertCustomWorkoutCategory(cat);
    }
    return await db.insert(
      'activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates an existing activity row in SQLite (or inserts if id is null and name not found).
  Future<int> updateActivity(Activity activity) async {
    final db = await database;
    final cat = activity.category.trim();
    if (cat.isNotEmpty) {
      await insertCustomWorkoutCategory(cat);
    }
    final map = activity.toMap();
    if (activity.id != null) {
      return await db.update(
        'activities',
        map,
        where: 'id = ?',
        whereArgs: [activity.id],
      );
    }
    map.remove('id');
    final count = await db.update(
      'activities',
      map,
      where: 'LOWER(name) = LOWER(?)',
      whereArgs: [activity.name],
    );
    if (count > 0) return count;
    return await db.insert(
      'activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Persists a custom workout category in SQLite so it appears in filter chips and selectors.
  Future<void> insertCustomWorkoutCategory(String category) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) return;
    final isBuiltIn = builtInWorkoutCategories.any(
      (b) => b.toLowerCase() == trimmed.toLowerCase(),
    );
    if (isBuiltIn) return;
    final db = await database;
    await db.insert(
      'custom_workout_categories',
      {'name': trimmed},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Returns all distinct activity categories in order: built-in categories first,
  /// followed by any custom categories present in `activities` or `custom_workout_categories`.
  Future<List<String>> getDistinctActivityCategories() async {
    final db = await database;
    final result = <String>[...builtInWorkoutCategories];
    final seenLower = result.map((c) => c.toLowerCase()).toSet();

    final actRows = await db.rawQuery(
      "SELECT DISTINCT category FROM activities WHERE TRIM(category) != '' ORDER BY category ASC",
    );
    for (final row in actRows) {
      final cat = (row['category'] as String?)?.trim() ?? '';
      if (cat.isNotEmpty && !seenLower.contains(cat.toLowerCase())) {
        seenLower.add(cat.toLowerCase());
        result.add(cat);
      }
    }

    try {
      final customRows = await db.query(
        'custom_workout_categories',
        orderBy: 'name ASC',
      );
      for (final row in customRows) {
        final cat = (row['name'] as String?)?.trim() ?? '';
        if (cat.isNotEmpty && !seenLower.contains(cat.toLowerCase())) {
          seenLower.add(cat.toLowerCase());
          result.add(cat);
        }
      }
    } catch (_) {}

    return result;
  }

  /// Normalizes a dietary tag label into a storage key (e.g. 'Gluten-Free' -> 'gluten-free', 'Low Carb' -> 'low_carb').
  static String normalizeDietaryTagKey(String rawLabel) {
    return rawLabel.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
  }

  /// Formats a dietary tag key into a readable display label (e.g. 'low_carb' -> 'Low Carb').
  static String formatDietaryTagLabel(String tagKey) {
    if (builtInDietaryTags.containsKey(tagKey)) {
      return builtInDietaryTags[tagKey]!;
    }
    final words = tagKey.split('_').where((w) => w.isNotEmpty).map((w) {
      if (w.contains('-')) {
        return w
            .split('-')
            .map((part) => part.isEmpty
                ? ''
                : '${part[0].toUpperCase()}${part.substring(1)}')
            .join('-');
      }
      return '${w[0].toUpperCase()}${w.substring(1)}';
    });
    return words.join(' ');
  }

  /// Persists a user-created custom dietary tag in both SQLite and SharedPreferences.
  Future<String> insertCustomDietaryTag(String rawLabel) async {
    final label = rawLabel.trim();
    if (label.isEmpty) return '';
    final tagKey = normalizeDietaryTagKey(label);
    if (tagKey.isEmpty) return '';

    final db = await database;
    await db.insert(
      'custom_dietary_tags',
      {'tag': tagKey, 'label': label},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getStringList('custom_dietary_tags') ?? <String>[];
      final updated = <String>[
        ...existing.where((e) => !e.startsWith('$tagKey:')),
        '$tagKey:$label',
      ];
      await prefs.setStringList('custom_dietary_tags', updated);
    } catch (_) {}

    return tagKey;
  }

  /// Retrieves all user-created custom dietary tags (excluding built-in Halal, Vegetarian, Lactose Free)
  /// from SQLite `custom_dietary_tags`, `SharedPreferences`, and `foods.dietary_tags`.
  Future<Map<String, String>> getCustomDietaryTags() async {
    final db = await database;
    final tags = <String, String>{};

    try {
      final rows = await db.query('custom_dietary_tags', orderBy: 'label ASC');
      for (final r in rows) {
        final k = (r['tag'] as String?)?.trim().toLowerCase() ?? '';
        final v = (r['label'] as String?)?.trim() ?? '';
        if (k.isNotEmpty && !builtInDietaryTags.containsKey(k)) {
          tags[k] = v.isNotEmpty ? v : formatDietaryTagLabel(k);
        }
      }
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('custom_dietary_tags') ?? const <String>[];
      for (final entry in list) {
        final idx = entry.indexOf(':');
        if (idx > 0) {
          final k = entry.substring(0, idx).trim().toLowerCase();
          final v = entry.substring(idx + 1).trim();
          if (k.isNotEmpty && !builtInDietaryTags.containsKey(k)) {
            tags.putIfAbsent(k, () => v.isNotEmpty ? v : formatDietaryTagLabel(k));
          }
        } else {
          final k = normalizeDietaryTagKey(entry);
          if (k.isNotEmpty && !builtInDietaryTags.containsKey(k)) {
            tags.putIfAbsent(k, () => entry.trim());
          }
        }
      }
    } catch (_) {}

    try {
      final foodTagRows = await db.rawQuery(
        "SELECT DISTINCT dietary_tags FROM foods WHERE dietary_tags IS NOT NULL AND TRIM(dietary_tags) != ''",
      );
      for (final r in foodTagRows) {
        final raw = (r['dietary_tags'] as String?) ?? '';
        for (final part in raw.split(',')) {
          final k = part.trim().toLowerCase();
          if (k.isNotEmpty && !builtInDietaryTags.containsKey(k)) {
            tags.putIfAbsent(k, () => formatDietaryTagLabel(k));
          }
        }
      }
    } catch (_) {}

    return tags;
  }

  /// Retrieves an activity by ID.
  Future<Activity?> getActivityById(int id) async {
    final db = await database;
    final res = await db.query(
      'activities',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isNotEmpty) {
      return Activity.fromMap(res.first);
    }
    return null;
  }

  /// Returns all activities.
  Future<List<Activity>> getAllActivities() async {
    final db = await database;
    final res = await db.query('activities', orderBy: 'name ASC');
    return res.map(Activity.fromMap).toList(growable: false);
  }

  /// Returns all activities in a specific category ('Gym', 'Calisthenics', 'Cardio', 'Sports').
  Future<List<Activity>> getActivitiesByCategory(String category) async {
    final db = await database;
    final res = await db.query(
      'activities',
      where: 'category = ? COLLATE NOCASE',
      whereArgs: [category],
      orderBy: 'name ASC',
    );
    return res.map(Activity.fromMap).toList(growable: false);
  }

  /// Searches activities by keyword with optional category or focus filter.
  Future<List<Activity>> searchActivities(
    String query, {
    String? category,
    String? targetFocus,
  }) async {
    final db = await database;
    final conditions = <String>['name LIKE ?'];
    final args = <dynamic>['%$query%'];

    if (category != null && category.isNotEmpty && category.toLowerCase() != 'all') {
      conditions.add('category = ? COLLATE NOCASE');
      args.add(category);
    }
    if (targetFocus != null && targetFocus.isNotEmpty) {
      conditions.add('target_focus = ?');
      args.add(targetFocus);
    }

    final res = await db.query(
      'activities',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'name ASC',
    );
    return res.map(Activity.fromMap).toList(growable: false);
  }

  // --- DAILY LOG OPERATIONS ---

  /// Inserts a food or exercise daily log entry.
  Future<int> insertDailyLog(DailyLog log) async {
    final db = await database;
    return await db.insert(
      'daily_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieves all logs for a specific ISO-8601 date (YYYY-MM-DD).
  Future<List<DailyLog>> getDailyLogsByDate(String date) async {
    final db = await database;
    final res = await db.query(
      'daily_logs',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id ASC',
    );
    return res.map(DailyLog.fromMap).toList(growable: false);
  }

  /// Retrieves logs within an ISO-8601 date range (inclusive).
  Future<List<DailyLog>> getDailyLogsBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    final res = await db.query(
      'daily_logs',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, id ASC',
    );
    return res.map(DailyLog.fromMap).toList(growable: false);
  }

  /// Deletes a daily log entry by ID.
  Future<int> deleteDailyLog(int id) async {
    final db = await database;
    return await db.delete('daily_logs', where: 'id = ?', whereArgs: [id]);
  }

  /// Computes the total calories consumed and burned for a specific date.
  Future<DailySummary> getDailySummary(String date) async {
    final logs = await getDailyLogsByDate(date);
    double eaten = 0.0;
    double burned = 0.0;
    int foods = 0;
    int acts = 0;

    for (final log in logs) {
      if (log.isFood) {
        eaten += log.calories;
        foods++;
      } else if (log.isActivity) {
        burned += log.calories;
        acts++;
      }
    }

    final net = eaten - burned;
    return DailySummary(
      date: date,
      caloriesEaten: double.parse(eaten.toStringAsFixed(1)),
      caloriesBurned: double.parse(burned.toStringAsFixed(1)),
      netCalories: double.parse(net.toStringAsFixed(1)),
      foodCount: foods,
      activityCount: acts,
    );
  }

  /// Batch insert daily logs with transaction safety and ConflictAlgorithm.replace.
  Future<void> insertDailyLogsBatch(List<DailyLog> logs) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final log in logs) {
        await txn.insert(
          'daily_logs',
          log.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Deletes 30-Day program workout logs (marked with [Day ...] or Day X Routine) for a given date.
  Future<int> deleteProgramLogsForDate(String date) async {
    final db = await database;
    return await db.delete(
      'daily_logs',
      where: 'date = ? AND (name LIKE ? OR meal_slot LIKE ?)',
      whereArgs: [date, '[Day %]%', 'Day % Routine'],
    );
  }

  /// Batch delete daily logs with transaction safety.
  Future<void> deleteDailyLogsBatch(List<int> ids) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete('daily_logs', where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  /// Retrieves daily summaries for the last [days] leading up to [referenceDate] (inclusive).
  /// Fills any missing dates with zero-value DailySummary.
  Future<List<DailySummary>> getSummariesForLastDays(
    int days, [
    DateTime? referenceDate,
  ]) async {
    final refDate = referenceDate ?? DateTime.now();
    final dates = <String>[];
    for (int i = days - 1; i >= 0; i--) {
      final d = refDate.subtract(Duration(days: i));
      dates.add(
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
    }

    final startDate = dates.first;
    final endDate = dates.last;

    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        date,
        SUM(CASE WHEN type = 'food' THEN calories ELSE 0 END) as eaten,
        SUM(CASE WHEN type = 'activity' THEN calories ELSE 0 END) as burned,
        COUNT(CASE WHEN type = 'food' THEN 1 END) as food_count,
        COUNT(CASE WHEN type = 'activity' THEN 1 END) as act_count
      FROM daily_logs
      WHERE date >= ? AND date <= ?
      GROUP BY date
      ORDER BY date ASC
    ''', [startDate, endDate]);

    final summaryMap = <String, DailySummary>{};
    for (final row in rows) {
      final dateStr = row['date'] as String;
      final eaten = (row['eaten'] as num?)?.toDouble() ?? 0.0;
      final burned = (row['burned'] as num?)?.toDouble() ?? 0.0;
      final foodCount = (row['food_count'] as num?)?.toInt() ?? 0;
      final actCount = (row['act_count'] as num?)?.toInt() ?? 0;
      final net = eaten - burned;

      summaryMap[dateStr] = DailySummary(
        date: dateStr,
        caloriesEaten: double.parse(eaten.toStringAsFixed(1)),
        caloriesBurned: double.parse(burned.toStringAsFixed(1)),
        netCalories: double.parse(net.toStringAsFixed(1)),
        foodCount: foodCount,
        activityCount: actCount,
      );
    }

    return dates.map((d) {
      return summaryMap[d] ??
          DailySummary(
            date: d,
            caloriesEaten: 0.0,
            caloriesBurned: 0.0,
            netCalories: 0.0,
            foodCount: 0,
            activityCount: 0,
          );
    }).toList(growable: false);
  }

  /// Returns a list of [DailySummary] for each date between [startDate] and [endDate] (inclusive).
  Future<List<DailySummary>> getSummariesBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    final dates = <String>[];
    for (DateTime d = start;
        !d.isAfter(end);
        d = d.add(const Duration(days: 1))) {
      dates.add(
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      );
    }

    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        date,
        SUM(CASE WHEN type = 'food' THEN calories ELSE 0 END) as eaten,
        SUM(CASE WHEN type = 'activity' THEN calories ELSE 0 END) as burned,
        COUNT(CASE WHEN type = 'food' THEN 1 END) as food_count,
        COUNT(CASE WHEN type = 'activity' THEN 1 END) as act_count
      FROM daily_logs
      WHERE date >= ? AND date <= ?
      GROUP BY date
      ORDER BY date ASC
    ''', [startDate, endDate]);

    final summaryMap = <String, DailySummary>{};
    for (final row in rows) {
      final dateStr = row['date'] as String;
      final eaten = (row['eaten'] as num?)?.toDouble() ?? 0.0;
      final burned = (row['burned'] as num?)?.toDouble() ?? 0.0;
      final foodCount = (row['food_count'] as num?)?.toInt() ?? 0;
      final actCount = (row['act_count'] as num?)?.toInt() ?? 0;
      final net = eaten - burned;

      summaryMap[dateStr] = DailySummary(
        date: dateStr,
        caloriesEaten: double.parse(eaten.toStringAsFixed(1)),
        caloriesBurned: double.parse(burned.toStringAsFixed(1)),
        netCalories: double.parse(net.toStringAsFixed(1)),
        foodCount: foodCount,
        activityCount: actCount,
      );
    }

    return dates.map((d) {
      return summaryMap[d] ??
          DailySummary(
            date: d,
            caloriesEaten: 0.0,
            caloriesBurned: 0.0,
            netCalories: 0.0,
            foodCount: 0,
            activityCount: 0,
          );
    }).toList(growable: false);
  }

  /// Computes macro breakdown (carbs, protein, fat) for logged foods between dates.
  /// Uses zero-division guards to prevent errors when consumed calories or macros are 0.
  Future<MacroSummary> getMacroSummaryBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        SUM(COALESCE(f.carbs * dl.quantity_or_duration, 0)) as total_carbs,
        SUM(COALESCE(f.protein * dl.quantity_or_duration, 0)) as total_protein,
        SUM(COALESCE(f.fat * dl.quantity_or_duration, 0)) as total_fat
      FROM daily_logs dl
      LEFT JOIN foods f ON dl.item_id = f.id
      WHERE dl.type = 'food' AND dl.date >= ? AND dl.date <= ?
    ''', [startDate, endDate]);

    if (rows.isEmpty) {
      return const MacroSummary.zero();
    }

    final row = rows.first;
    final carbs = (row['total_carbs'] as num?)?.toDouble() ?? 0.0;
    final protein = (row['total_protein'] as num?)?.toDouble() ?? 0.0;
    final fat = (row['total_fat'] as num?)?.toDouble() ?? 0.0;

    final carbsCal = carbs * 4.0;
    final proteinCal = protein * 4.0;
    final fatCal = fat * 9.0;
    final totalCal = carbsCal + proteinCal + fatCal;

    if (totalCal <= 0.0) {
      return MacroSummary(
        totalCarbsGrams: double.parse(carbs.toStringAsFixed(1)),
        totalProteinGrams: double.parse(protein.toStringAsFixed(1)),
        totalFatGrams: double.parse(fat.toStringAsFixed(1)),
        carbsPercent: 0.0,
        proteinPercent: 0.0,
        fatPercent: 0.0,
      );
    }

    final carbsPct = (carbsCal / totalCal) * 100.0;
    final proteinPct = (proteinCal / totalCal) * 100.0;
    final fatPct = (fatCal / totalCal) * 100.0;

    return MacroSummary(
      totalCarbsGrams: double.parse(carbs.toStringAsFixed(1)),
      totalProteinGrams: double.parse(protein.toStringAsFixed(1)),
      totalFatGrams: double.parse(fat.toStringAsFixed(1)),
      carbsPercent: double.parse(carbsPct.toStringAsFixed(1)),
      proteinPercent: double.parse(proteinPct.toStringAsFixed(1)),
      fatPercent: double.parse(fatPct.toStringAsFixed(1)),
    );
  }

  // --- WEIGHT LOG OPERATIONS ---

  /// Inserts a weight log entry with ConflictAlgorithm.replace.
  Future<int> insertWeightLog(WeightLog log) async {
    final db = await database;
    return await db.insert(
      'weight_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieves weight logs ordered from most recent to oldest.
  Future<List<WeightLog>> getWeightLogs({int limit = 30}) async {
    final db = await database;
    final res = await db.query(
      'weight_logs',
      orderBy: 'date DESC, id DESC',
      limit: limit,
    );
    return res.map(WeightLog.fromMap).toList(growable: false);
  }

  /// Retrieves weight logs within an ISO-8601 date range (inclusive).
  Future<List<WeightLog>> getWeightLogsBetweenDates(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    final res = await db.query(
      'weight_logs',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, id ASC',
    );
    return res.map(WeightLog.fromMap).toList(growable: false);
  }

  /// Retrieves the most recent weight log.
  Future<WeightLog?> getLatestWeightLog() async {
    final db = await database;
    final res = await db.query(
      'weight_logs',
      orderBy: 'date DESC, id DESC',
      limit: 1,
    );
    if (res.isEmpty) return null;
    return WeightLog.fromMap(res.first);
  }

  /// Deletes a weight log entry by ID.
  Future<int> deleteWeightLog(int id) async {
    final db = await database;
    return await db.delete('weight_logs', where: 'id = ?', whereArgs: [id]);
  }

  /// Clears all weight logs (useful for resets or testing).
  Future<void> clearAllWeightLogs() async {
    final db = await database;
    await db.delete('weight_logs');
  }

  /// Clears all daily logs (useful for resets or testing).
  Future<void> clearAllLogs() async {
    final db = await database;
    await db.delete('daily_logs');
  }

  /// Closes database connection.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
