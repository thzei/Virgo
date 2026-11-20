/// Role in Architecture: Domain Model (Summary Feature)
/// What it does: Defines the immutable WeightLog model stored in SQLite's `weight_logs`
/// table for tracking body-weight history and BMI trends.
library;

import 'package:flutter/foundation.dart';

/// Immutable body-weight check-in record for a specific calendar date.
@immutable
class WeightLog {
  final int? id;
  final String date; // ISO-8601 YYYY-MM-DD
  final double weightKg;

  const WeightLog({
    this.id,
    required this.date,
    required this.weightKg,
  });

  WeightLog copyWith({
    int? id,
    String? date,
    double? weightKg,
  }) {
    return WeightLog(
      id: id ?? this.id,
      date: date ?? this.date,
      weightKg: weightKg ?? this.weightKg,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'weight': weightKg,
    };
  }

  factory WeightLog.fromMap(Map<String, dynamic> map) {
    return WeightLog(
      id: map['id'] as int?,
      date: map['date'] as String? ?? '',
      weightKg: (map['weight'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeightLog &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date &&
          weightKg == other.weightKg;

  @override
  int get hashCode => id.hashCode ^ date.hashCode ^ weightKg.hashCode;

  @override
  String toString() => 'WeightLog(id: $id, date: $date, weightKg: $weightKg)';
}
