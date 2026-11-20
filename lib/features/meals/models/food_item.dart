/// Role in Architecture: Domain Model (Meals Feature)
/// What it does: Defines the immutable FoodItem model with macronutrients,
/// dietary tags, explicit food_category, meal_slots, and health_tier.
library;

import 'package:flutter/foundation.dart';

/// Immutable food record stored in SQLite's `foods` table.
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
  final String foodCategory;
  final String mealSlots;
  final int healthTier;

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
    this.foodCategory = 'protein_mains',
    this.mealSlots = 'lunch,dinner',
    this.healthTier = 1,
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
    String? foodCategory,
    String? mealSlots,
    int? healthTier,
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
      foodCategory: foodCategory ?? this.foodCategory,
      mealSlots: mealSlots ?? this.mealSlots,
      healthTier: healthTier ?? this.healthTier,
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
      'food_category': foodCategory,
      'meal_slots': mealSlots,
      'health_tier': healthTier,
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
      foodCategory: map['food_category'] as String? ?? 'protein_mains',
      mealSlots: map['meal_slots'] as String? ?? 'lunch,dinner',
      healthTier: (map['health_tier'] as int?) ?? 1,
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
          foodCategory == other.foodCategory &&
          mealSlots == other.mealSlots &&
          healthTier == other.healthTier &&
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
      foodCategory.hashCode ^
      mealSlots.hashCode ^
      healthTier.hashCode ^
      Object.hashAll(dietaryTags);

  @override
  String toString() {
    return 'FoodItem(id: $id, name: $name, portionSize: $portionSize, calories: $calories, protein: $protein, carbs: $carbs, fat: $fat, isCustom: $isCustom, dietaryTags: $dietaryTags, category: $foodCategory, mealSlots: $mealSlots, tier: $healthTier)';
  }
}
