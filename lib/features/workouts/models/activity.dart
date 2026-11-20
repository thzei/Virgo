/// Role in Architecture: Domain Model (Workouts Feature)
/// What it does: Defines the immutable Activity model stored in SQLite's `activities`
/// table, including MET value, tracking mode, category, and bodyweight inference.
library;

import 'package:flutter/foundation.dart';

/// Immutable workout movement definition from the SQLite Activity Library.
@immutable
class Activity {
  final int? id;
  final String name;
  final String category; // 'Gym', 'Calisthenics', 'Cardio', 'Sports', 'Yoga & Mobility', or custom
  final double metValue;
  final String? targetFocus; // 'muscle', 'stamina', 'balanced'
  final String? defaultMode; // 'strength', 'distance', 'rounds'
  final int _bodyweightFlag;

  const Activity({
    this.id,
    required this.name,
    required this.category,
    required this.metValue,
    this.targetFocus,
    this.defaultMode,
    bool? isBodyweight,
  }) : _bodyweightFlag =
            isBodyweight == null ? -1 : (isBodyweight ? 1 : 0);

  /// True if this exercise uses the user's bodyweight (either explicitly marked
  /// or inferred from Calisthenics / bodyweight movement names).
  bool get isBodyweight => _bodyweightFlag == -1
      ? inferIsBodyweight(name: name, category: category)
      : _bodyweightFlag == 1;

  static bool inferIsBodyweight({
    required String name,
    required String category,
  }) {
    final catLower = category.trim().toLowerCase();
    if (catLower == 'calisthenics') return true;

    final lower = name.trim().toLowerCase();
    if (lower.contains('barbell') || lower.contains('dumbbell')) {
      return false;
    }
    return lower.contains('bodyweight') ||
        lower.contains('push-up') ||
        lower.contains('pushup') ||
        lower.contains('pull-up') ||
        lower.contains('pullup') ||
        lower.contains('squats') ||
        lower.contains('air squat') ||
        lower.contains('lunge') ||
        lower.contains('plank') ||
        lower.contains('dips') ||
        lower == 'dip';
  }

  Activity copyWith({
    int? id,
    String? name,
    String? category,
    double? metValue,
    String? targetFocus,
    String? defaultMode,
    bool? isBodyweight,
  }) {
    return Activity(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      metValue: metValue ?? this.metValue,
      targetFocus: targetFocus ?? this.targetFocus,
      defaultMode: defaultMode ?? this.defaultMode,
      isBodyweight: isBodyweight ??
          (_bodyweightFlag == -1 ? null : _bodyweightFlag == 1),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'met_value': metValue,
      'target_focus': targetFocus,
      if (defaultMode != null) 'default_mode': defaultMode,
      'is_bodyweight': isBodyweight ? 1 : 0,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    final name = map['name'] as String? ?? '';
    final category = map['category'] as String? ?? '';
    final rawBw = map['is_bodyweight'];
    bool? explicitBw;
    if (rawBw is int) {
      explicitBw = rawBw == 1;
    } else if (rawBw is bool) {
      explicitBw = rawBw;
    }

    return Activity(
      id: map['id'] as int?,
      name: name,
      category: category,
      metValue: (map['met_value'] as num?)?.toDouble() ?? 0.0,
      targetFocus: map['target_focus'] as String?,
      defaultMode: map['default_mode'] as String?,
      isBodyweight: explicitBw,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Activity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          category == other.category &&
          metValue == other.metValue &&
          targetFocus == other.targetFocus &&
          defaultMode == other.defaultMode &&
          isBodyweight == other.isBodyweight;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      category.hashCode ^
      metValue.hashCode ^
      targetFocus.hashCode ^
      defaultMode.hashCode ^
      isBodyweight.hashCode;

  @override
  String toString() {
    return 'Activity(id: $id, name: $name, category: $category, metValue: $metValue, targetFocus: $targetFocus, defaultMode: $defaultMode, isBodyweight: $isBodyweight)';
  }
}
