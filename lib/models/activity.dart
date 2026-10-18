import 'package:flutter/foundation.dart';

@immutable
class Activity {
  final int? id;
  final String name;
  final String category;
  final double metValue;
  final String? targetFocus; // 'muscle', 'stamina', 'balanced'

  const Activity({
    this.id,
    required this.name,
    required this.category,
    required this.metValue,
    this.targetFocus,
  });

  Activity copyWith({
    int? id,
    String? name,
    String? category,
    double? metValue,
    String? targetFocus,
  }) {
    return Activity(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      metValue: metValue ?? this.metValue,
      targetFocus: targetFocus ?? this.targetFocus,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'met_value': metValue,
      'target_focus': targetFocus,
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? '',
      metValue: (map['met_value'] as num?)?.toDouble() ?? 0.0,
      targetFocus: map['target_focus'] as String?,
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
          targetFocus == other.targetFocus;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      category.hashCode ^
      metValue.hashCode ^
      targetFocus.hashCode;

  @override
  String toString() {
    return 'Activity(id: $id, name: $name, category: $category, metValue: $metValue, targetFocus: $targetFocus)';
  }
}
