/// Role in Architecture: State Management (Riverpod — Meals & Daily Energy Loop)
/// What it does: Manages today's logged food and activity entries from SQLite,
/// and exposes reactive providers for remaining calories, macro summaries, and food catalogs.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../../workouts/providers/activity_provider.dart';
import '../models/daily_log.dart';
import '../models/food_item.dart';
import '../models/meal_slot.dart';

/// Helper to get today's ISO-8601 date string (`YYYY-MM-DD`).
String _todayDate() => DateFormat('yyyy-MM-dd').format(DateTime.now());

/// Immutable state container for today's logged meals and workouts.
@immutable
class DailyLogState {
  final List<DailyLog> logs;
  final bool isLoading;
  final String? error;

  const DailyLogState({
    this.logs = const [],
    this.isLoading = false,
    this.error,
  });

  /// Returns a modified copy so Riverpod state stays immutable.
  DailyLogState copyWith({
    List<DailyLog>? logs,
    bool? isLoading,
    String? error,
  }) {
    return DailyLogState(
      logs: logs ?? this.logs,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  double get totalCaloriesConsumed {
    double total = 0.0;
    for (final log in logs) {
      if (log.isFood) total += log.calories;
    }
    return double.parse(total.toStringAsFixed(1));
  }

  double get totalCaloriesBurned {
    double total = 0.0;
    for (final log in logs) {
      if (log.isActivity) total += log.calories;
    }
    return double.parse(total.toStringAsFixed(1));
  }

  int get foodCount => logs.where((l) => l.isFood).length;
  int get activityCount => logs.where((l) => l.isActivity).length;

  /// Returns all food logs assigned to a specific [MealSlot].
  /// If a food log's slot is null, it falls back to [MealSlot.breakfast] for backwards compatibility.
  List<DailyLog> logsForSlot(MealSlot slot) {
    return logs.where((l) {
      if (!l.isFood) return false;
      final itemSlot = l.slot ?? MealSlot.breakfast;
      return itemSlot == slot;
    }).toList(growable: false);
  }

  /// Calculates calorie subtotal for a specific [MealSlot].
  double caloriesForSlot(MealSlot slot) {
    double total = 0.0;
    for (final l in logs) {
      if (!l.isFood) continue;
      final itemSlot = l.slot ?? MealSlot.breakfast;
      if (itemSlot == slot) {
        total += l.calories;
      }
    }
    return double.parse(total.toStringAsFixed(1));
  }
}

/// Notifier managing today's logged meals and activities from SQLite.
///
/// Presentation widgets trigger actions using `ref.read(dailyLogProvider.notifier).addFoodLog(...)`
/// and listen for updated state with `ref.watch(dailyLogProvider)`.
class DailyLogNotifier extends Notifier<DailyLogState> {
  DatabaseHelper get _db => DatabaseHelper.instance;

  @override
  DailyLogState build() {
    // Eagerly load today's logs via microtask so build() returns an initialized state immediately.
    Future.microtask(() => _loadTodayLogs());
    return const DailyLogState(isLoading: true);
  }

  Future<void> _loadTodayLogs() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final logs = await _db.getDailyLogsByDate(_todayDate());
      state = DailyLogState(logs: logs);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadTodayLogs() => _loadTodayLogs();

  Future<int> addFoodLog({
    required int? itemId,
    required String name,
    required double quantity,
    required double calories,
    MealSlot? mealSlot,
  }) async {
    final slot = mealSlot ?? MealSlot.fromTime(DateTime.now());
    final log = DailyLog(
      date: _todayDate(),
      type: 'food',
      itemId: itemId,
      name: name,
      quantityOrDuration: quantity,
      calories: calories,
      mealSlot: slot.name,
      loggedAt: DateTime.now().toIso8601String(),
    );
    final insertedId = await _db.insertDailyLog(log);
    ref.invalidate(recentFoodsProvider);
    await _loadTodayLogs();
    return insertedId;
  }

  Future<void> addActivityLog({
    required int? itemId,
    required String name,
    required double durationMinutes,
    required double caloriesBurned,
    String? exerciseMode,
    double? distanceKm,
    int? setsCount,
    int? repsCount,
    double? weightLiftedKg,
    int? roundsCount,
    int? skipsCount,
    String? programRoutineLabel,
  }) async {
    final log = DailyLog(
      date: _todayDate(),
      type: 'activity',
      itemId: itemId,
      name: name,
      quantityOrDuration: durationMinutes,
      calories: caloriesBurned,
      mealSlot: programRoutineLabel,
      exerciseMode: exerciseMode,
      distanceKm: distanceKm,
      setsCount: setsCount,
      repsCount: repsCount,
      weightLiftedKg: weightLiftedKg,
      roundsCount: roundsCount,
      skipsCount: skipsCount,
      loggedAt: DateTime.now().toIso8601String(),
    );
    await _db.insertDailyLog(log);
    ref.invalidate(recentActivitiesProvider);
    await _loadTodayLogs();
  }

  Future<void> deleteLog(int id) async {
    await _db.deleteDailyLog(id);
    ref.invalidate(recentFoodsProvider);
    ref.invalidate(recentActivitiesProvider);
    await _loadTodayLogs();
  }

  /// Restores a previously deleted [DailyLog] entry (preserving its original ID/date/fields).
  Future<void> restoreLog(DailyLog log) async {
    await _db.insertDailyLog(log);
    ref.invalidate(recentFoodsProvider);
    ref.invalidate(recentActivitiesProvider);
    await _loadTodayLogs();
  }
}

final dailyLogProvider =
    NotifierProvider<DailyLogNotifier, DailyLogState>(DailyLogNotifier.new);

/// Provider exposing the 10 most recently logged foods from SQLite.
final recentFoodsProvider = FutureProvider<List<FoodItem>>((ref) async {
  return await DatabaseHelper.instance.getRecentFoods(limit: 10);
});

/// Provider exposing all foods from SQLite (seeded + custom).
final allFoodsProvider = FutureProvider<List<FoodItem>>((ref) async {
  return await DatabaseHelper.instance.getAllFoods();
});

/// Provider exposing all custom dietary tags from SQLite and SharedPreferences.
final customDietaryTagsProvider =
    FutureProvider<Map<String, String>>((ref) async {
  ref.watch(allFoodsProvider);
  return await DatabaseHelper.instance.getCustomDietaryTags();
});

/// Remaining Calories = Target - Consumed + Burned.
final remainingCaloriesProvider = Provider<double>((ref) {
  final target = ref.watch(targetCaloriesProvider);
  final logState = ref.watch(dailyLogProvider);
  final remaining =
      target - logState.totalCaloriesConsumed + logState.totalCaloriesBurned;
  if (remaining.isNaN || remaining.isInfinite) return 0.0;
  return double.parse(remaining.toStringAsFixed(1));
});

/// Reactive Macro summary for today's consumed foods.
final todayMacroSummaryProvider = FutureProvider<MacroSummary>((ref) async {
  ref.watch(dailyLogProvider);
  final today = _todayDate();
  return await DatabaseHelper.instance.getMacroSummaryBetweenDates(today, today);
});
