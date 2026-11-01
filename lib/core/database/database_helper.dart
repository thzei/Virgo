import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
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
  static const int _dbVersion = 2;

  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  Database? _database;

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

    // Dynamic column migration for activities to support Phase 6
    final actColumnsResult = await db.rawQuery('PRAGMA table_info(activities)');
    final existingActColumns =
        actColumnsResult.map((r) => r['name'] as String).toSet();
    if (!existingActColumns.contains('default_mode')) {
      await db.execute(
        'ALTER TABLE activities ADD COLUMN default_mode TEXT',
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
      DELETE FROM foods WHERE id NOT IN (
        SELECT MIN(id) FROM foods GROUP BY name, is_custom
      )
    ''');
    await db.execute('''
      DELETE FROM activities WHERE id NOT IN (
        SELECT MIN(id) FROM activities GROUP BY name
      )
    ''');

    // If foods table has less than 40 items or activities has less than 27 items, re-seed defaults
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM foods WHERE is_custom = 0'),
    );
    final actCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM activities'),
    );
    if (count == null || count < 40 || actCount == null || actCount < 27) {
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
    final batch = db.batch();

    final defaultFoods = <Map<String, dynamic>>[
      // --- BREAKFAST SLOTS ---
      {
        'name': 'Nasi Lemak with Sambal & Egg',
        'portion_size': '1 plate (230g)',
        'calories': 400.0,
        'protein': 10.0,
        'carbs': 55.0,
        'fat': 16.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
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
      },
      {
        'name': 'Tosai / Thosai with Coconut Chutney',
        'portion_size': '1 piece (100g)',
        'calories': 165.0,
        'protein': 4.0,
        'carbs': 29.0,
        'fat': 3.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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
      },
      {
        'name': 'Chee Cheong Fun (Sweet Sauce & Sesame)',
        'portion_size': '1 plate (180g)',
        'calories': 235.0,
        'protein': 3.5,
        'carbs': 48.0,
        'fat': 3.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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
      },

      // --- LUNCH SLOTS ---
      {
        'name': 'Chicken Rice',
        'portion_size': '1 plate (300g)',
        'calories': 580.0,
        'protein': 28.0,
        'carbs': 68.0,
        'fat': 22.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Nasi Kandar (Rice, Chicken & Mixed Curry)',
        'portion_size': '1 plate (400g)',
        'calories': 680.0,
        'protein': 34.0,
        'carbs': 75.0,
        'fat': 28.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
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
      },
      {
        'name': 'Yong Tau Foo Soup (Clear Broth, 6 pcs)',
        'portion_size': '1 bowl (300g)',
        'calories': 250.0,
        'protein': 22.0,
        'carbs': 18.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
      {
        'name': 'Soto Ayam with Begedil & Sambal Kicap',
        'portion_size': '1 bowl (320g)',
        'calories': 360.0,
        'protein': 24.0,
        'carbs': 42.0,
        'fat': 11.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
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
      },

      // --- AFTERNOON SNACK SLOTS ---
      {
        'name': 'Pisang Goreng',
        'portion_size': '3 pieces (100g)',
        'calories': 198.0,
        'protein': 1.8,
        'carbs': 34.0,
        'fat': 6.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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
      },

      // --- DINNER SLOTS ---
      {
        'name': 'Mee Goreng Mamak',
        'portion_size': '1 plate (230g)',
        'calories': 500.0,
        'protein': 15.0,
        'carbs': 65.0,
        'fat': 20.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Char Kway Teow with Cockles & Prawns',
        'portion_size': '1 plate (250g)',
        'calories': 742.0,
        'protein': 22.8,
        'carbs': 76.5,
        'fat': 38.4,
        'is_custom': 0,
        'dietary_tags': 'halal',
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
      },
      {
        'name': 'Ayam Percik Kelantan',
        'portion_size': '1 piece (150g)',
        'calories': 280.0,
        'protein': 26.0,
        'carbs': 9.0,
        'fat': 15.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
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
      },

      // --- LATE SNACK SLOTS ---
      {
        'name': 'Roti Telur',
        'portion_size': '1 piece (120g)',
        'calories': 350.0,
        'protein': 11.5,
        'carbs': 46.0,
        'fat': 13.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
      },
      {
        'name': 'Sup Ayam Campur with Herbs',
        'portion_size': '1 bowl (250g)',
        'calories': 120.0,
        'protein': 15.0,
        'carbs': 4.0,
        'fat': 4.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
      {
        'name': 'Bubur Cha Cha',
        'portion_size': '1 small bowl (150g)',
        'calories': 185.0,
        'protein': 2.0,
        'carbs': 32.0,
        'fat': 5.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Tau Foo Fah (Soybean Pudding)',
        'portion_size': '1 bowl (180g)',
        'calories': 125.0,
        'protein': 6.5,
        'carbs': 22.0,
        'fat': 1.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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
      },
      {
        'name': 'Air Soya Kurang Manis',
        'portion_size': '1 glass (250ml)',
        'calories': 95.0,
        'protein': 7.0,
        'carbs': 11.0,
        'fat': 2.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Guava & Papaya Fruit Slices with Asam Boi',
        'portion_size': '1 cup (150g)',
        'calories': 65.0,
        'protein': 1.2,
        'carbs': 15.0,
        'fat': 0.4,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Cham O Ais (Coffee & Tea Kosong)',
        'portion_size': '1 glass (250ml)',
        'calories': 30.0,
        'protein': 0.4,
        'carbs': 7.0,
        'fat': 0.1,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Warm Soy Milk',
        'portion_size': '1 mug (250ml)',
        'calories': 95.0,
        'protein': 7.0,
        'carbs': 11.0,
        'fat': 2.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Greek Yogurt',
        'portion_size': '1 cup (150g)',
        'calories': 130.0,
        'protein': 15.0,
        'carbs': 6.0,
        'fat': 4.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
      },
      {
        'name': 'Hard Boiled Egg',
        'portion_size': '1 large egg (50g)',
        'calories': 78.0,
        'protein': 6.5,
        'carbs': 0.6,
        'fat': 5.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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
      },
      {
        'name': 'Almonds',
        'portion_size': '1 handful (28g / 23 nuts)',
        'calories': 164.0,
        'protein': 6.0,
        'carbs': 6.0,
        'fat': 14.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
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

      // ─── 2. CALISTHENICS (Strength Mode) ───
      {
        'name': 'Standard Push-ups',
        'category': 'Calisthenics',
        'met_value': 5.0,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Diamond Push-ups',
        'category': 'Calisthenics',
        'met_value': 5.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Bodyweight Air Squats',
        'category': 'Calisthenics',
        'met_value': 5.0,
        'target_focus': 'balanced',
        'default_mode': 'strength',
      },
      {
        'name': 'Walking Lunges',
        'category': 'Calisthenics',
        'met_value': 5.2,
        'target_focus': 'balanced',
        'default_mode': 'strength',
      },
      {
        'name': 'Pull-ups',
        'category': 'Calisthenics',
        'met_value': 6.5,
        'target_focus': 'muscle',
        'default_mode': 'strength',
      },
      {
        'name': 'Core Plank',
        'category': 'Calisthenics',
        'met_value': 3.8,
        'target_focus': 'balanced',
        'default_mode': 'strength',
      },
      {
        'name': 'Dips',
        'category': 'Calisthenics',
        'met_value': 5.8,
        'target_focus': 'muscle',
        'default_mode': 'strength',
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
    if ((foodCount == null || foodCount < 40) ||
        (actCount == null || actCount < 27)) {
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

  /// Inserts a new activity.
  Future<int> insertActivity(Activity activity) async {
    final db = await database;
    return await db.insert(
      'activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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

  /// Deletes 30-Day program workout logs (marked with [Day ...]) for a given date.
  Future<int> deleteProgramLogsForDate(String date) async {
    final db = await database;
    return await db.delete(
      'daily_logs',
      where: 'date = ? AND name LIKE ?',
      whereArgs: [date, '[Day %]%'],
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
