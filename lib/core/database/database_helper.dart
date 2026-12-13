/// Role in Architecture: Data Layer / Offline SQLite Persistence
/// What it does: Manages Virgo's local SQLite database schema, upgrades,
/// deduplication, pre-seeded catalog hydration, and CRUD queries across all tables.
library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/meals/models/daily_log.dart';
import '../../features/meals/models/food_item.dart';
import '../../features/summary/models/weight_log.dart';
import '../../features/workouts/models/activity.dart';
import 'seed_activities.dart';
import 'seed_foods.dart';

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
    // 1. Foods table: pre-seeded Malaysian MyFCD + global items and custom foods.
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

    // 2. Activities table: exercise library with MET burn rates and tracking modes.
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

    // 3. Custom dietary tags created by the user (e.g., Keto, Gluten-Free).
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_dietary_tags (
        tag TEXT PRIMARY KEY,
        label TEXT NOT NULL
      )
    ''');

    // 4. Custom workout categories created by the user (e.g., Swimming, Pilates).
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_workout_categories (
        name TEXT PRIMARY KEY
      )
    ''');

    // 5. Daily logs table: every meal entry and workout session logged by date.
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

    // 6. Weight logs table: timestamped body weight check-ins for BMI/trend charts.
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
      UPDATE activities SET category = 'Yoga & Mobility' WHERE LOWER(category) = 'yoga & mobility';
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

    final existingFoods = await db.query(
      'foods',
      columns: ['name'],
      where: 'is_custom = 0',
    );
    final existingFoodNames =
        existingFoods.map((f) => f['name'] as String).toSet();

    for (final food in defaultSeedFoods) {
      if (!existingFoodNames.contains(food['name'])) {
        batch.insert('foods', food);
      }
    }

    final existingActs = await db.query(
      'activities',
      columns: ['name'],
    );
    final existingActNames = existingActs
        .map((a) => (a['name'] as String).toLowerCase())
        .toSet();

    for (final act in defaultSeedActivities) {
      if (!existingActNames.contains((act['name'] as String).toLowerCase())) {
        batch.insert(
          'activities',
          act,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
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

  /// Retrieves the distinct most recently logged activities up to [limit].
  Future<List<Activity>> getRecentActivities({int limit = 10}) async {
    final db = await database;
    final res = await db.rawQuery('''
      SELECT a.*, MAX(dl.id) as max_log_id
      FROM daily_logs dl
      JOIN activities a
        ON (dl.item_id = a.id OR LOWER(dl.name) = LOWER(a.name))
      WHERE dl.type = 'activity'
      GROUP BY a.id
      ORDER BY max_log_id DESC
      LIMIT ?
    ''', [limit]);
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
