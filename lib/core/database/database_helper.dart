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
  static const int _dbVersion = 1;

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
        final db = await openDatabase(path, version: _dbVersion);
        await _ensureTablesAndIndexes(db);
        return db;
      }
    }

    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    await _ensureTablesAndIndexes(db);
    return db;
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
        target_focus TEXT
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
        target_focus TEXT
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

    await _createIndexes(db);

    // If foods table is empty, seed defaults
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM foods'),
    );
    if (count == null || count == 0) {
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

  /// Seeds default Malaysian Food Composition Database (MyFCD) subset and common activities.
  Future<void> seedInitialData(Database db) async {
    final batch = db.batch();

    final defaultFoods = <Map<String, dynamic>>[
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
        'name': 'Chicken Rice',
        'portion_size': '1 plate (300g)',
        'calories': 600.0,
        'protein': 25.0,
        'carbs': 70.0,
        'fat': 22.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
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
      },
      {
        'name': 'Teh Tarik (1 cup)',
        'portion_size': '1 cup (200ml)',
        'calories': 140.0,
        'protein': 3.0,
        'carbs': 22.0,
        'fat': 4.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
      },
      {
        'name': 'Tofu Sambal',
        'portion_size': '1 serving (150g)',
        'calories': 180.0,
        'protein': 12.0,
        'carbs': 10.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Kopi O Kurang Manis',
        'portion_size': '1 cawan (200ml)',
        'calories': 45.0,
        'protein': 0.4,
        'carbs': 11.0,
        'fat': 0.1,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Char Kway Teow',
        'portion_size': '1 pinggan (250g)',
        'calories': 742.0,
        'protein': 22.8,
        'carbs': 76.5,
        'fat': 38.4,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Laksa Sarawak',
        'portion_size': '1 mangkuk (400g)',
        'calories': 589.0,
        'protein': 24.1,
        'carbs': 52.0,
        'fat': 32.5,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Satay Ayam with Kuah Kacang',
        'portion_size': '5 cucuk (150g)',
        'calories': 365.0,
        'protein': 22.0,
        'carbs': 18.0,
        'fat': 23.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Tosai / Thosai',
        'portion_size': '1 keping (100g)',
        'calories': 165.0,
        'protein': 4.0,
        'carbs': 29.0,
        'fat': 3.5,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Nasi Putih',
        'portion_size': '1 mangkuk (150g)',
        'calories': 195.0,
        'protein': 4.0,
        'carbs': 44.0,
        'fat': 0.4,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Ayam Masak Merah',
        'portion_size': '1 ketul (120g)',
        'calories': 210.0,
        'protein': 21.0,
        'carbs': 8.5,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal',
      },
      {
        'name': 'Ikan Kembung Goreng',
        'portion_size': '1 ekor (100g)',
        'calories': 180.0,
        'protein': 22.0,
        'carbs': 0.0,
        'fat': 10.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
      {
        'name': 'Sayur Kangkung Belacan',
        'portion_size': '1 hidangan (120g)',
        'calories': 95.0,
        'protein': 3.8,
        'carbs': 5.2,
        'fat': 6.8,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
      {
        'name': 'Tempeh Goreng',
        'portion_size': '3 keping (80g)',
        'calories': 160.0,
        'protein': 15.0,
        'carbs': 7.5,
        'fat': 8.8,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Pisang Goreng',
        'portion_size': '3 biji (100g)',
        'calories': 198.0,
        'protein': 1.8,
        'carbs': 34.0,
        'fat': 6.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian,lactose_free',
      },
      {
        'name': 'Kuih Seri Muka',
        'portion_size': '1 ketul (60g)',
        'calories': 145.0,
        'protein': 2.5,
        'carbs': 24.0,
        'fat': 4.2,
        'is_custom': 0,
        'dietary_tags': 'halal,vegetarian',
      },
      {
        'name': 'Sup Ayam',
        'portion_size': '1 mangkuk (250g)',
        'calories': 120.0,
        'protein': 15.0,
        'carbs': 4.0,
        'fat': 4.5,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
      {
        'name': 'Suku Suku Separuh Plate (Rice, Fish, Greens)',
        'portion_size': '1 pinggan (350g)',
        'calories': 450.0,
        'protein': 32.0,
        'carbs': 48.0,
        'fat': 14.0,
        'is_custom': 0,
        'dietary_tags': 'halal,lactose_free',
      },
    ];

    for (final food in defaultFoods) {
      batch.insert(
        'foods',
        food,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final defaultActivities = <Map<String, dynamic>>[
      {
        'name': 'Brisk Walking',
        'category': 'Walking',
        'met_value': 3.8,
        'target_focus': 'balanced',
      },
      {
        'name': 'Badminton Casual/Match',
        'category': 'Sports',
        'met_value': 5.5,
        'target_focus': 'stamina',
      },
      {
        'name': 'Bodyweight Circuit / Calisthenics',
        'category': 'Gym',
        'met_value': 6.0,
        'target_focus': 'muscle',
      },
      {
        'name': 'Jogging',
        'category': 'Running',
        'met_value': 7.0,
        'target_focus': 'stamina',
      },
      {
        'name': 'Weight Lifting / Resistance',
        'category': 'Gym',
        'met_value': 5.0,
        'target_focus': 'muscle',
      },
      {
        'name': 'Running (Fast 10.8 km/h)',
        'category': 'Running',
        'met_value': 10.5,
        'target_focus': 'stamina',
      },
      {
        'name': 'Cycling (Moderate 15-19 km/h)',
        'category': 'Cycling',
        'met_value': 6.8,
        'target_focus': 'stamina',
      },
      {
        'name': 'Swimming (Freestyle Moderate)',
        'category': 'Swimming',
        'met_value': 7.0,
        'target_focus': 'stamina',
      },
      {
        'name': 'Yoga & Stretching',
        'category': 'Flexibility',
        'met_value': 2.5,
        'target_focus': 'balanced',
      },
      {
        'name': 'Jump Rope',
        'category': 'Cardio',
        'met_value': 8.8,
        'target_focus': 'stamina',
      },
      {
        'name': 'Futsal / Football',
        'category': 'Sports',
        'met_value': 8.0,
        'target_focus': 'stamina',
      },
      {
        'name': 'Sepak Takraw',
        'category': 'Sports',
        'met_value': 6.0,
        'target_focus': 'balanced',
      },
    ];

    for (final act in defaultActivities) {
      batch.insert(
        'activities',
        act,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Public entry-point that seeds Malaysian Food Composition data
  /// only when the foods table is empty. Safe to call at any time.
  Future<void> seedDefaultMalaysianData() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM foods'),
    );
    if (count == null || count == 0) {
      await seedInitialData(db);
    }
  }

  // --- FOOD OPERATIONS ---

  /// Inserts a new custom or standard food item.
  Future<int> insertFood(FoodItem food) async {
    final db = await database;
    final map = food.toMap();
    return await db.insert('foods', map);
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
    return await db.insert('activities', activity.toMap());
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

  /// Searches activities by keyword with optional category or focus filter.
  Future<List<Activity>> searchActivities(
    String query, {
    String? category,
    String? targetFocus,
  }) async {
    final db = await database;
    final conditions = <String>['name LIKE ?'];
    final args = <dynamic>['%$query%'];

    if (category != null && category.isNotEmpty) {
      conditions.add('category = ?');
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
    return await db.insert('daily_logs', log.toMap());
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

  /// Batch insert daily logs with transaction safety.
  Future<void> insertDailyLogsBatch(List<DailyLog> logs) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final log in logs) {
        await txn.insert('daily_logs', log.toMap());
      }
    });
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

  /// Inserts a weight log entry.
  Future<int> insertWeightLog(WeightLog log) async {
    final db = await database;
    return await db.insert('weight_logs', log.toMap());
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
