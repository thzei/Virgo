import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/daily_log.dart';
import '../../models/food_item.dart';
import '../../models/user_profile.dart';
import '../../models/weight_log.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../database/database_helper.dart';

@immutable
class BackupData {
  final String exportedAt;
  final int version;
  final UserProfile? profile;
  final List<FoodItem> customFoods;
  final List<DailyLog> dailyLogs;
  final List<WeightLog> weightLogs;

  const BackupData({
    required this.exportedAt,
    this.version = 1,
    this.profile,
    this.customFoods = const [],
    this.dailyLogs = const [],
    this.weightLogs = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'exported_at': exportedAt,
      'version': version,
      'profile': profile?.toMap(),
      'custom_foods': customFoods.map((f) => f.toMap()).toList(),
      'daily_logs': dailyLogs.map((l) => l.toMap()).toList(),
      'weight_logs': weightLogs.map((w) => w.toMap()).toList(),
    };
  }

  factory BackupData.fromMap(Map<String, dynamic> map) {
    final profileMap = map['profile'] as Map<String, dynamic>?;
    final foodsList = (map['custom_foods'] as List<dynamic>?) ?? [];
    final logsList = (map['daily_logs'] as List<dynamic>?) ?? [];
    final weightList = (map['weight_logs'] as List<dynamic>?) ?? [];

    return BackupData(
      exportedAt: map['exported_at'] as String? ?? DateTime.now().toIso8601String(),
      version: (map['version'] as num?)?.toInt() ?? 1,
      profile: profileMap != null ? UserProfile.fromMap(profileMap) : null,
      customFoods: foodsList
          .map((item) => FoodItem.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false),
      dailyLogs: logsList
          .map((item) => DailyLog.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false),
      weightLogs: weightList
          .map((item) => WeightLog.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false),
    );
  }

  String toJson() => const JsonEncoder.withIndent('  ').convert(toMap());

  factory BackupData.fromJson(String jsonStr) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonStr);
    } catch (e) {
      throw FormatException('Invalid or corrupted JSON syntax: $e');
    }

    if (decoded is! Map) {
      throw const FormatException('Invalid backup payload: root object must be a JSON map.');
    }
    return BackupData.fromMap(Map<String, dynamic>.from(decoded));
  }
}

class BackupService {
  BackupService._();

  /// Generates a structured JSON string containing all local user data.
  static Future<String> generateBackupJson({
    required UserProfile? profile,
    required DatabaseHelper db,
  }) async {
    final customFoods = await db.getAllFoods(customOnly: true);
    // Fetch all daily logs across time
    final allLogs = await db.getDailyLogsBetweenDates('2000-01-01', '2100-12-31');
    final allWeights = await db.getWeightLogs(limit: 10000);

    final backup = BackupData(
      exportedAt: DateTime.now().toIso8601String(),
      version: 1,
      profile: profile,
      customFoods: customFoods,
      dailyLogs: allLogs,
      weightLogs: allWeights,
    );

    return backup.toJson();
  }

  /// Writes backup JSON to a local file in the application documents directory.
  static Future<File> exportToFile({
    required UserProfile? profile,
    required DatabaseHelper db,
  }) async {
    final jsonStr = await generateBackupJson(profile: profile, db: db);
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/virgo_backup_$timestamp.json');
    await file.writeAsString(jsonStr, flush: true);
    return file;
  }

  /// Shares backup file via system share dialog (WhatsApp, Drive, Email, etc.).
  static Future<void> shareBackup({
    required UserProfile? profile,
    required DatabaseHelper db,
  }) async {
    final file = await exportToFile(profile: profile, db: db);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject:
            'Virgo Fitness Backup (${DateFormat('yyyy-MM-dd').format(DateTime.now())})',
        text: 'Virgo Fitness and Diet Tracker offline local backup JSON.',
      ),
    );
  }

  /// Restores user profile, custom foods, daily logs, and weight logs from a JSON backup.
  static Future<BackupData> restoreFromJson({
    required String jsonStr,
    required DatabaseHelper db,
    UserProfileNotifier? profileNotifier,
    DailyLogNotifier? logNotifier,
  }) async {
    final BackupData backup;
    try {
      backup = BackupData.fromJson(jsonStr);
    } catch (e) {
      throw FormatException('Failed to restore backup: corrupted or invalid JSON format ($e)');
    }

    // 1. Re-hydrate Profile if present
    if (backup.profile != null && profileNotifier != null) {
      await profileNotifier.saveProfile(backup.profile!);
    }

    // 2. Re-hydrate Custom Foods
    final existingFoods = await db.getAllFoods();
    final existingNames = existingFoods.map((f) => f.name.toLowerCase()).toSet();

    for (final food in backup.customFoods) {
      if (!existingNames.contains(food.name.toLowerCase())) {
        await db.insertFood(food.copyWith(id: null, isCustom: true));
        existingNames.add(food.name.toLowerCase());
      }
    }

    // 3. Re-hydrate Daily Logs using transaction batching
    if (backup.dailyLogs.isNotEmpty) {
      await db.insertDailyLogsBatch(
        backup.dailyLogs.map((l) => l.copyWith(id: null)).toList(growable: false),
      );
    }

    // 4. Re-hydrate Weight Logs
    for (final weight in backup.weightLogs) {
      await db.insertWeightLog(weight.copyWith(id: null));
    }

    // 5. Refresh Daily Log provider
    if (logNotifier != null) {
      await logNotifier.loadTodayLogs();
    }

    return backup;
  }
}
