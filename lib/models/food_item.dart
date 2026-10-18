import 'package:flutter/foundation.dart';

@immutable
class FoodItem {
  final int? id;
  final String name;
  final String portionSize;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final bool isCustom;
  final List<String> dietaryTags;

  const FoodItem({
    this.id,
    required this.name,
    required this.portionSize,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.isCustom = false,
    this.dietaryTags = const <String>[],
  });

  FoodItem copyWith({
    int? id,
    String? name,
    String? portionSize,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    bool? isCustom,
    List<String>? dietaryTags,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      portionSize: portionSize ?? this.portionSize,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      isCustom: isCustom ?? this.isCustom,
      dietaryTags: dietaryTags ?? List<String>.unmodifiable(this.dietaryTags),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'portion_size': portionSize,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'is_custom': isCustom ? 1 : 0,
      'dietary_tags': dietaryTags.isEmpty ? null : dietaryTags.join(','),
    };
  }

  factory FoodItem.fromMap(Map<String, dynamic> map) {
    final tagsRaw = map['dietary_tags'] as String?;
    final tags = tagsRaw != null && tagsRaw.trim().isNotEmpty
        ? tagsRaw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return FoodItem(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      portionSize: map['portion_size'] as String? ?? '',
      calories: (map['calories'] as num?)?.toDouble() ?? 0.0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (map['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0.0,
      isCustom: (map['is_custom'] as int? ?? 0) == 1,
      dietaryTags: tags,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoodItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          portionSize == other.portionSize &&
          calories == other.calories &&
          protein == other.protein &&
          carbs == other.carbs &&
          fat == other.fat &&
          isCustom == other.isCustom &&
          listEquals(dietaryTags, other.dietaryTags);

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      portionSize.hashCode ^
      calories.hashCode ^
      protein.hashCode ^
      carbs.hashCode ^
      fat.hashCode ^
      isCustom.hashCode ^
      Object.hashAll(dietaryTags);

  @override
  String toString() {
    return 'FoodItem(id: $id, name: $name, portionSize: $portionSize, calories: $calories, protein: $protein, carbs: $carbs, fat: $fat, isCustom: $isCustom, dietaryTags: $dietaryTags)';
  }
}
