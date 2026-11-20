/// Role in Architecture: Domain Logic / Recommendation Engine
/// What it does: Filters and scores foods per meal slot (respecting dietary tags
/// and excluding Tier-3 indulgent treats) and suggests goal-aligned workout targets.
library;

import 'package:flutter/foundation.dart';
import '../../features/meals/models/food_item.dart';
import '../../features/meals/models/meal_slot.dart';
import '../../features/settings/models/user_profile.dart';

/// Container for structured daily activity recommendations.
@immutable
class ActivityRecommendation {
  final double targetBurnCalories;
  final String focusArea;
  final String description;
  final List<String> recommendedCategories;
  final List<String> suggestedWorkouts;

  const ActivityRecommendation({
    required this.targetBurnCalories,
    required this.focusArea,
    required this.description,
    required this.recommendedCategories,
    required this.suggestedWorkouts,
  });
}

/// Offline Local Expert Recommendation Engine for Nutrition and Training.
class RecommendationEngine {
  RecommendationEngine._();

  /// Slot keywords to match authentic MyFCD and common items to their natural meal timing.
  static const Map<MealSlot, List<String>> _slotKeywords = {
    MealSlot.breakfast: [
      'oats',
      'oatmeal',
      'egg',
      'eggs',
      'yogurt',
      'congee',
      'chapati',
      'mihun',
      'mee hoon',
      'idli',
      'toast',
      'thosai',
      'tosai',
      'chee cheong fun',
      'dim sum',
      'protein shake',
      'kopi',
    ],
    MealSlot.lunch: [
      'chicken rice',
      'steamed fish with rice & ulam',
      'nasi campur',
      'laksa',
      'nasi kandar',
      'assam pedas',
      'nasi kerabu',
      'thali',
      'yong tau foo',
      'soto ayam',
      'soup',
    ],
    MealSlot.afternoonSnack: [
      'tau foo fah',
      'apam balik',
      'popiah',
      'keropok lekor',
      'yogurt',
      'fruit',
      'guava',
      'papaya',
      'banana',
      'almonds',
    ],
    MealSlot.dinner: [
      'bak kut teh',
      'ikan bakar',
      'ayam percik',
      'tom yum',
      'kangkung',
      'tofu sambal',
      'claypot',
      'steamed fish',
    ],
    MealSlot.lateSnack: [
      'warm soy milk',
      'air soya',
      'greek yogurt',
      'hard boiled egg',
      'half-boiled eggs',
      'banana',
      'almonds',
      'green tea',
      'kopi o kosong',
      'cham o ais',
      'barley',
      'rolled oats',
    ],
  };

  /// Indulgent / Tier-3 treats that should never be recommended as goal recommendations.
  static const Set<String> _indulgentTreats = {
    'roti telur',
    'teh tarik',
    'pisang goreng',
    'curry puff',
    'karipap',
    'cucur',
    'cendol',
    'kuih seri muka',
    'kuih lapis',
    'vadai',
    'bubur cha cha',
  };

  /// Permitted recovery item keywords for late snack (< 200 kcal).
  static const List<String> _lateSnackRecoveryKeywords = [
    'warm soy milk',
    'air soya',
    'greek yogurt',
    'hard boiled egg',
    'half-boiled eggs',
    'banana',
    'almonds',
    'soy milk',
    'green tea',
    'kopi o kosong',
    'cham o ais',
    'barley',
    'rolled oats',
    'chamomile',
    'low-fat milk',
    'protein shake',
    'tau foo fah',
    'guava',
    'papaya',
  ];

  /// Heavy lunch/dinner dishes that must never appear in Breakfast recommendations.
  static const List<String> _breakfastExcludedHeavyDishes = [
    'laksa',
    'bak kut teh',
    'chicken rice',
    'nasi kandar',
    'nasi kerabu',
    'ayam percik',
    'ikan bakar',
    'ikan kembung',
    'beef ginger',
    'salmon',
    'tom yum',
    'kangkung',
    'soto ayam',
    'mee rebus',
    'satay',
  ];

  static String _slotToken(MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return 'breakfast';
      case MealSlot.lunch:
        return 'lunch';
      case MealSlot.afternoonSnack:
        return 'afternoon_snack';
      case MealSlot.dinner:
        return 'dinner';
      case MealSlot.lateSnack:
        return 'late_snack';
    }
  }

  static bool _isHeavyBreakfastExclusion(String nameLower) {
    return _breakfastExcludedHeavyDishes.any((kw) => nameLower.contains(kw));
  }

  static bool _isAppropriateForSlot(FoodItem food, MealSlot slot) {
    final nameLower = food.name.toLowerCase();
    if (slot == MealSlot.breakfast && _isHeavyBreakfastExclusion(nameLower)) {
      return false;
    }

    final token = _slotToken(slot);
    final slotTokens = food.mealSlots
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final keywords = _slotKeywords[slot] ?? const [];

    return slotTokens.contains(token) ||
        keywords.any((kw) => nameLower.contains(kw));
  }

  /// Verifies that [food] satisfies all active user dietary preferences.
  /// If user requires 'halal', 'vegetarian', or 'lactose_free', the food MUST possess those tags.
  static bool matchesDietaryPreferences(
    FoodItem food,
    List<String> userPreferences,
  ) {
    if (userPreferences.isEmpty) return true;

    final foodTags = food.dietaryTags.map((t) => t.trim().toLowerCase()).toSet();

    for (final pref in userPreferences) {
      final cleanPref = pref.trim().toLowerCase();
      if (cleanPref.isEmpty) continue;
      if (!foodTags.contains(cleanPref)) {
        return false;
      }
    }
    return true;
  }

  /// Recommends food items for a specific meal slot, strictly respecting dietary preferences
  /// and scoring items by user fitness goal.
  static List<FoodItem> recommendFoodsForSlot({
    required UserProfile profile,
    required MealSlot slot,
    required List<FoodItem> allFoods,
    int limit = 8,
  }) {
    // 1. Strictly filter out incompatible dietary items and indulgent/tier-3 treats
    final eligibleFoods = allFoods.where((food) {
      if (!matchesDietaryPreferences(food, profile.dietaryPreferences)) {
        return false;
      }
      if (food.healthTier >= 3) {
        return false;
      }
      final nameLower = food.name.toLowerCase();

      // Never recommend indulgent treats as goal recommendations
      for (final treat in _indulgentTreats) {
        if (nameLower.contains(treat)) {
          return false;
        }
      }

      // For Breakfast: never allow heavy lunch/dinner dishes
      if (slot == MealSlot.breakfast && _isHeavyBreakfastExclusion(nameLower)) {
        return false;
      }

      // For Late Snack: strictly only recommend light recovery items < 200 kcal
      if (slot == MealSlot.lateSnack) {
        if (food.calories >= 200.0) return false;
        final isRecoveryItem =
            _lateSnackRecoveryKeywords.any((kw) => nameLower.contains(kw));
        if (!isRecoveryItem) return false;
      }

      return true;
    }).toList();

    if (eligibleFoods.isEmpty) return const [];

    final slotMatched = eligibleFoods
        .where((food) => _isAppropriateForSlot(food, slot))
        .toList();

    // Fall back to eligibleFoods (already filtered for breakfast exclusions)
    // only if 0 slot-tagged items exist (e.g., tiny mock unit test lists).
    final candidates = slotMatched.isNotEmpty ? slotMatched : eligibleFoods;

    final keywords = _slotKeywords[slot] ?? const [];

    // 2. Score candidate foods
    final scoredFoods = candidates.map((food) {
      double score = 0.0;
      final foodNameLower = food.name.toLowerCase();

      // Health tier preference: Tier 1 gets bonus over Tier 2
      if (food.healthTier == 1) {
        score += 20.0;
      }

      // Meal slot affinity bonus
      final hasSlotAffinity = keywords.any((kw) => foodNameLower.contains(kw));
      if (hasSlotAffinity) {
        score += 100.0;
      }

      // Goal-based scoring
      switch (profile.goal) {
        case FitnessGoal.weightGain:
          // Muscle Hypertrophy: Reward high protein density and adequate calories
          final proteinRatio = food.calories > 0
              ? (food.protein * 4.0) / food.calories
              : 0.0;
          score += (proteinRatio * 50.0) + (food.protein * 2.0);
          break;

        case FitnessGoal.weightLoss:
          // Calorie Deficit & Satiety: Reward high protein, penalize excessive fat & excessive calories
          score += (food.protein * 3.0) - (food.fat * 1.5);
          if (food.calories > 450.0) {
            score -= 30.0;
          }
          break;

        case FitnessGoal.maintenance:
          // Balanced split: moderate calories (~300-450 kcal), solid protein
          final calorieDiff = (food.calories - 350.0).abs();
          score += 50.0 - (calorieDiff * 0.05) + (food.protein * 1.5);
          break;
      }

      return _ScoredFood(food: food, score: score);
    }).toList();

    // 3. Sort descending by score
    scoredFoods.sort((a, b) => b.score.compareTo(a.score));

    return scoredFoods.take(limit).map((s) => s.food).toList();
  }

  /// Formulates personalized daily exercise targets based on biometric profile and fitness goal.
  static ActivityRecommendation recommendDailyActivity({
    required UserProfile profile,
  }) {
    switch (profile.goal) {
      case FitnessGoal.weightGain:
        return const ActivityRecommendation(
          targetBurnCalories: 300.0,
          focusArea: 'Hypertrophy & Progressive Strength',
          description:
              'Focus on compound resistance exercises with adequate rest intervals. Avoid excessive cardio to protect muscle protein synthesis.',
          recommendedCategories: ['gym', 'calisthenics'],
          suggestedWorkouts: [
            'Barbell Squat',
            'Flat Bench Press',
            'Barbell Deadlift',
            'Overhead Press',
            'Pull-ups',
          ],
        );

      case FitnessGoal.weightLoss:
        return const ActivityRecommendation(
          targetBurnCalories: 500.0,
          focusArea: 'VO2 Max & Aerobic Endurance',
          description:
              'Engage in sustained aerobic distance and interval training to accelerate fat oxidation while preserving lean mass.',
          recommendedCategories: ['cardio', 'sports'],
          suggestedWorkouts: [
            'Outdoor Running',
            'Stationary Bike',
            'Jump Rope',
            'HIIT Circuit',
            'Brisk Walking',
          ],
        );

      case FitnessGoal.maintenance:
        return const ActivityRecommendation(
          targetBurnCalories: 380.0,
          focusArea: 'Functional Conditioning & Mobility',
          description:
              'Harmonize bodyweight calisthenics with recreational sports for lifelong cardiovascular vigor and functional mobility.',
          recommendedCategories: ['calisthenics', 'sports', 'cardio'],
          suggestedWorkouts: [
            'Standard Push-ups',
            'Bodyweight Air Squats',
            'Badminton (Match/Casual)',
            'Brisk Walking',
            'Core Plank',
          ],
        );
    }
  }
}

class _ScoredFood {
  final FoodItem food;
  final double score;

  const _ScoredFood({required this.food, required this.score});
}
