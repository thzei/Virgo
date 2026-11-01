import 'package:flutter/foundation.dart';

@immutable
class Activity {
  final int? id;
  final String name;
  final String category; // 'gym', 'calisthenics', 'cardio', 'sports'
  final double metValue;
  final String? targetFocus; // 'muscle', 'stamina', 'balanced'
  final String? defaultMode; // 'strength', 'distance', 'rounds'

  const Activity({
    this.id,
    required this.name,
    required this.category,
    required this.metValue,
    this.targetFocus,
    this.defaultMode,
  });

  Activity copyWith({
    int? id,
    String? name,
    String? category,
    double? metValue,
    String? targetFocus,
    String? defaultMode,
  }) {
    return Activity(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      metValue: metValue ?? this.metValue,
      targetFocus: targetFocus ?? this.targetFocus,
      defaultMode: defaultMode ?? this.defaultMode,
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
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? '',
      metValue: (map['met_value'] as num?)?.toDouble() ?? 0.0,
      targetFocus: map['target_focus'] as String?,
      defaultMode: map['default_mode'] as String?,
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
          defaultMode == other.defaultMode;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      category.hashCode ^
      metValue.hashCode ^
      targetFocus.hashCode ^
      defaultMode.hashCode;

  @override
  String toString() {
    return 'Activity(id: $id, name: $name, category: $category, metValue: $metValue, targetFocus: $targetFocus, defaultMode: $defaultMode)';
  }
}
