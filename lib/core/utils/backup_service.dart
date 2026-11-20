/// Role in Architecture: Data & Domain Utility / Offline Backup & Restore
/// What it does: Serializes and restores user profile, custom foods, daily logs,
/// and weight logs as portable JSON files using SAF folder picking and SQLite transactions.
library;

import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/meals/models/daily_log.dart';
import '../../features/meals/models/food_item.dart';
import '../../features/meals/providers/daily_log_provider.dart';
import '../../features/settings/models/user_profile.dart';
import '../../features/settings/providers/user_profile_provider.dart';
import '../../features/summary/models/weight_log.dart';
import '../database/database_helper.dart';

/// Immutable snapshot of all offline user data for JSON export and restore.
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
      exportedAt:
          map['exported_at'] as String? ?? DateTime.now().toIso8601String(),
      version: (map['version'] as num?)?.toInt() ?? 1,
      profile: profileMap != null ? UserProfile.fromMap(profileMap) : null,
      customFoods: foodsList
          .map(
            (item) => FoodItem.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      dailyLogs: logsList
          .map(
            (item) => DailyLog.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      weightLogs: weightList
          .map(
            (item) => WeightLog.fromMap(Map<String, dynamic>.from(item as Map)),
          )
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
      throw const FormatException(
        'Invalid backup payload: root object must be a JSON map.',
      );
    }
    return BackupData.fromMap(Map<String, dynamic>.from(decoded));
  }
}

/// Handles exporting backups to device storage/SAF and transactionally restoring them.
class BackupService {
  BackupService._();

  /// Generates a structured JSON string containing all local user data.
  static Future<String> generateBackupJson({
    required UserProfile? profile,
    required DatabaseHelper db,
  }) async {
    final customFoods = await db.getAllFoods(customOnly: true);
    // Fetch all daily logs across time
    final allLogs =
        await db.getDailyLogsBetweenDates('2000-01-01', '2100-12-31');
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

  /// Writes backup JSON to a local file in the application documents directory
  /// (and attempts to mirror to Android Downloads when accessible).
  /// Formatted timestamp: virgo_backup_YYYY-MM-DD_HHmm.json
  static Future<File> exportToFile({
    required UserProfile? profile,
    required DatabaseHelper db,
  }) async {
    final jsonStr = await generateBackupJson(profile: profile, db: db);
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final fileName = 'virgo_backup_$timestamp.json';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(jsonStr, flush: true);

    try {
      final downloadDir = Directory('/storage/emulated/0/Download');
      if (downloadDir.existsSync()) {
        final dlFile = File('${downloadDir.path}/$fileName');
        await dlFile.writeAsString(jsonStr, flush: true);
      }
    } catch (_) {}

    return file;
  }

  /// Formats a raw file path into a clean user-facing display path (never exposing `/data/user/0/.../app_flutter/`).
  static String formatDisplayPath(String rawPath, String fileName) {
    final normalized = rawPath.replaceAll('\\', '/');
    if (normalized.contains('/app_flutter/') ||
        normalized.startsWith('/data/user/') ||
        normalized.startsWith('/data/data/')) {
      return 'Downloads/$fileName';
    }
    if (normalized.contains('/storage/emulated/0/Download/')) {
      return normalized.replaceFirst(
        '/storage/emulated/0/Download/',
        'Downloads/',
      );
    }
    if (normalized.contains('/Download/')) {
      final idx = normalized.indexOf('/Download/');
      return 'Downloads/${normalized.substring(idx + '/Download/'.length)}';
    }
    if (normalized.contains('/Downloads/')) {
      final idx = normalized.indexOf('/Downloads/');
      return 'Downloads/${normalized.substring(idx + '/Downloads/'.length)}';
    }
    if (normalized.startsWith('content://')) {
      return 'Downloads/$fileName';
    }
    return rawPath;
  }

  /// Prompts the user to select a folder/location to save the backup JSON file.
  /// Uses `FilePicker.saveFile` with fallback to `FilePicker.getDirectoryPath` or `/storage/emulated/0/Download/$fileName`.
  static Future<String> saveToUserChosenFolder({
    required String fileName,
    required String jsonString,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonString));
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Select Folder to Save Backup',
        fileName: fileName,
        mimeType: 'application/json',
        bytes: bytes,
      );
      if (savedUri != null) {
        final savedPath = savedUri.scheme == 'file'
            ? savedUri.toFilePath()
            : savedUri.toString();
        if (savedPath.trim().isNotEmpty) {
          try {
            if (!savedPath.startsWith('content://')) {
              final outFile = File(savedPath);
              if (!outFile.existsSync() || outFile.lengthSync() == 0) {
                await outFile.writeAsBytes(bytes, flush: true);
              }
            }
          } catch (_) {}
          return formatDisplayPath(savedPath, fileName);
        }
      }
    } catch (_) {}

    try {
      final dirPath = await FilePicker.getDirectoryPath(
        dialogTitle: 'Select Folder to Save Backup',
      );
      if (dirPath != null && dirPath.trim().isNotEmpty) {
        final fullPath = '$dirPath${Platform.pathSeparator}$fileName';
        final outFile = File(fullPath);
        await outFile.writeAsString(jsonString, flush: true);
        return formatDisplayPath(fullPath, fileName);
      }
    } catch (_) {}

    try {
      final fallbackFile = File('/storage/emulated/0/Download/$fileName');
      await fallbackFile.writeAsString(jsonString, flush: true);
      return 'Downloads/$fileName';
    } catch (_) {
      return 'Downloads/$fileName';
    }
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
  /// All inserts are wrapped in an atomic SQLite transaction using ConflictAlgorithm.replace
  /// to eliminate primary-key collision errors on re-import.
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
      throw FormatException(
        'Failed to restore backup: corrupted or invalid JSON format ($e)',
      );
    }

    final database = await db.database;
    await database.transaction((txn) async {
      // 1. Restore Custom Foods
      for (final food in backup.customFoods) {
        await txn.insert(
          'foods',
          food.copyWith(isCustom: true).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // 2. Restore Daily Logs
      for (final log in backup.dailyLogs) {
        await txn.insert(
          'daily_logs',
          log.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // 3. Restore Weight Logs
      for (final weight in backup.weightLogs) {
        await txn.insert(
          'weight_logs',
          weight.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });

    // 4. Re-hydrate Profile if present
    if (backup.profile != null && profileNotifier != null) {
      await profileNotifier.saveProfile(backup.profile!);
    }

    // 5. Refresh Daily Log provider
    if (logNotifier != null) {
      await logNotifier.loadTodayLogs();
    }

    return backup;
  }

  /// Alias for [restoreFromJson] kept for compatibility.
  static Future<BackupData> restoreBackup({
    required String jsonStr,
    required DatabaseHelper db,
    UserProfileNotifier? profileNotifier,
    DailyLogNotifier? logNotifier,
  }) =>
      restoreFromJson(
        jsonStr: jsonStr,
        db: db,
        profileNotifier: profileNotifier,
        logNotifier: logNotifier,
      );
}
