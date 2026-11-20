/// Role in Architecture: Domain Model (Meals & Workouts Shared Ledger)
/// What it does: Represents a single logged food or workout entry for a given date
/// in SQLite's `daily_logs` table, including meal slots and exercise metrics.
library;

import 'package:flutter/foundation.dart';
import 'meal_slot.dart';

/// Immutable record of either a food meal log or an exercise session log.
@immutable
class DailyLog {
  final int? id;
  final String date; // ISO-8601 YYYY-MM-DD
  final String type; // 'food' or 'activity'
  final int? itemId;
  final String name;
  final double quantityOrDuration; // servings or duration in minutes
  final double calories;

  final String? mealSlot; // 'breakfast', 'lunch', 'afternoonSnack', 'dinner', 'lateSnack', or 'Day X Routine'
  final String? exerciseMode; // 'distance', 'strength', 'rounds'
  final double? distanceKm;
  final int? setsCount;
  final int? repsCount;
  final double? weightLiftedKg;
  final int? roundsCount;
  final int? skipsCount;
  final String? loggedAt; // ISO-8601 timestamp

  const DailyLog({
    this.id,
    required this.date,
    required this.type,
    this.itemId,
    required this.name,
    required this.quantityOrDuration,
    required this.calories,
    this.mealSlot,
    this.exerciseMode,
    this.distanceKm,
    this.setsCount,
    this.repsCount,
    this.weightLiftedKg,
    this.roundsCount,
    this.skipsCount,
    this.loggedAt,
  });

  bool get isFood => type == 'food';
  bool get isActivity => type == 'activity';

  /// Resolves the typed [MealSlot] enum or returns null if unset.
  MealSlot? get slot => mealSlot != null && mealSlot!.isNotEmpty
      ? MealSlot.fromKey(mealSlot)
      : null;

  DailyLog copyWith({
    int? id,
    String? date,
    String? type,
    int? itemId,
    String? name,
    double? quantityOrDuration,
    double? calories,
    String? mealSlot,
    String? exerciseMode,
    double? distanceKm,
    int? setsCount,
    int? repsCount,
    double? weightLiftedKg,
    int? roundsCount,
    int? skipsCount,
    String? loggedAt,
  }) {
    return DailyLog(
      id: id ?? this.id,
      date: date ?? this.date,
      type: type ?? this.type,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      quantityOrDuration: quantityOrDuration ?? this.quantityOrDuration,
      calories: calories ?? this.calories,
      mealSlot: mealSlot ?? this.mealSlot,
      exerciseMode: exerciseMode ?? this.exerciseMode,
      distanceKm: distanceKm ?? this.distanceKm,
      setsCount: setsCount ?? this.setsCount,
      repsCount: repsCount ?? this.repsCount,
      weightLiftedKg: weightLiftedKg ?? this.weightLiftedKg,
      roundsCount: roundsCount ?? this.roundsCount,
      skipsCount: skipsCount ?? this.skipsCount,
      loggedAt: loggedAt ?? this.loggedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'type': type,
      'item_id': itemId,
      'name': name,
      'quantity_or_duration': quantityOrDuration,
      'calories': calories,
      if (mealSlot != null) 'meal_slot': mealSlot,
      if (exerciseMode != null) 'exercise_mode': exerciseMode,
      if (distanceKm != null) 'distance_km': distanceKm,
      if (setsCount != null) 'sets_count': setsCount,
      if (repsCount != null) 'reps_count': repsCount,
      if (weightLiftedKg != null) 'weight_lifted_kg': weightLiftedKg,
      if (roundsCount != null) 'rounds_count': roundsCount,
      if (skipsCount != null) 'skips_count': skipsCount,
      if (loggedAt != null) 'logged_at': loggedAt,
    };
  }

  factory DailyLog.fromMap(Map<String, dynamic> map) {
    return DailyLog(
      id: map['id'] as int?,
      date: map['date'] as String? ?? '',
      type: map['type'] as String? ?? '',
      itemId: map['item_id'] as int?,
      name: map['name'] as String? ?? '',
      quantityOrDuration:
          (map['quantity_or_duration'] as num?)?.toDouble() ?? 0.0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
      mealSlot: map['meal_slot'] as String?,
      exerciseMode: map['exercise_mode'] as String?,
      distanceKm: (map['distance_km'] as num?)?.toDouble(),
      setsCount: (map['sets_count'] as num?)?.toInt(),
      repsCount: (map['reps_count'] as num?)?.toInt(),
      weightLiftedKg: (map['weight_lifted_kg'] as num?)?.toDouble(),
      roundsCount: (map['rounds_count'] as num?)?.toInt(),
      skipsCount: (map['skips_count'] as num?)?.toInt(),
      loggedAt: map['logged_at'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyLog &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date &&
          type == other.type &&
          itemId == other.itemId &&
          name == other.name &&
          quantityOrDuration == other.quantityOrDuration &&
          calories == other.calories &&
          mealSlot == other.mealSlot &&
          exerciseMode == other.exerciseMode &&
          distanceKm == other.distanceKm &&
          setsCount == other.setsCount &&
          repsCount == other.repsCount &&
          weightLiftedKg == other.weightLiftedKg &&
          roundsCount == other.roundsCount &&
          skipsCount == other.skipsCount &&
          loggedAt == other.loggedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      date.hashCode ^
      type.hashCode ^
      itemId.hashCode ^
      name.hashCode ^
      quantityOrDuration.hashCode ^
      calories.hashCode ^
      mealSlot.hashCode ^
      exerciseMode.hashCode ^
      distanceKm.hashCode ^
      setsCount.hashCode ^
      repsCount.hashCode ^
      weightLiftedKg.hashCode ^
      roundsCount.hashCode ^
      skipsCount.hashCode ^
      loggedAt.hashCode;

  @override
  String toString() {
    return 'DailyLog(id: $id, date: $date, type: $type, itemId: $itemId, name: $name, quantityOrDuration: $quantityOrDuration, calories: $calories, mealSlot: $mealSlot, exerciseMode: $exerciseMode)';
  }
}
