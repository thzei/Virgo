/// Role in Architecture: Presentation UI — Food Search & Meal Picker Screen
///
/// What it does: Displays the searchable food catalog locked to a [MealSlot],
/// with goal-aware "Recommended" picks, category chips, dietary tags, and quick add.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/recommendation_engine.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import 'models/food_item.dart';
import 'models/meal_slot.dart';
import 'providers/daily_log_provider.dart';
import 'widgets/custom_food_sheet.dart';
import 'widgets/food_list_tile.dart';
import 'widgets/serving_picker_sheet.dart';

export 'widgets/serving_picker_sheet.dart'
    show PortionMultiplierDialog, ServingPickerSheet;

/// Idiomatic alias for [FoodSearchScreen].
typedef MealPickerScreen = FoodSearchScreen;

/// Food Search & Selection Screen pre-locked to a specific [MealSlot].
///
/// Uses `RecommendationEngine.recommendFoodsForSlot` when the `Recommended`
/// chip is active, and filters explicitly by `FoodItem.foodCategory` otherwise.
class FoodSearchScreen extends ConsumerStatefulWidget {
  final MealSlot mealSlot;

  const FoodSearchScreen({
    super.key,
    required this.mealSlot,
  });

  @override
  ConsumerState<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends ConsumerState<FoodSearchScreen> {
  static const List<String> _kCategories = [
    'Recommended',
    'All Foods',
    'Rice & Noodles',
    'Protein & Mains',
    'Snacks & Fruits',
    'Drinks',
  ];

  static const Set<String> _kBuiltInDietaryTags = {
    'halal',
    'vegetarian',
    'lactose_free',
  };

  final _searchController = TextEditingController();
  final Set<String> _selectedDietaryFilters = {};
  Map<String, String> _customDietaryTags = {};
  String _selectedCategory = 'Recommended';
  List<FoodItem> _foods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = ref.read(userProfileProvider).value;
      if (profile != null && profile.dietaryPreferences.isNotEmpty) {
        setState(() {
          _selectedDietaryFilters.addAll(profile.dietaryPreferences);
        });
      }
      _loadCustomDietaryTags();
      _fetchFoods();
    });
  }

  Future<void> _loadCustomDietaryTags() async {
    final customTags = await DatabaseHelper.instance.getCustomDietaryTags();
    if (mounted) {
      setState(() {
        _customDietaryTags = Map<String, String>.fromEntries(
          customTags.entries
              .where((e) => !_kBuiltInDietaryTags.contains(e.key)),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchFoods() async {
    setState(() => _isLoading = true);
    final query = _searchController.text.trim();
    final filters = _selectedDietaryFilters.toList(growable: false);

    final results = await DatabaseHelper.instance.searchFoods(
      query,
      dietaryTags: filters.isEmpty ? null : filters,
    );

    if (mounted) {
      setState(() {
        _foods = results;
        _isLoading = false;
      });
    }
  }

  List<FoodItem> _computeDisplayedFoods(UserProfile? profile) {
    if (_selectedCategory == 'Recommended') {
      final effectiveProfile = (profile ??
              const UserProfile(
                gender: Gender.male,
                age: 28,
                heightCm: 170.0,
                weightKg: 70.0,
              ))
          .copyWith(
        dietaryPreferences: _selectedDietaryFilters.toList(growable: false),
      );
      return RecommendationEngine.recommendFoodsForSlot(
        profile: effectiveProfile,
        slot: widget.mealSlot,
        allFoods: _foods,
        limit: 8,
      );
    }

    return _foods.where((food) {
      switch (_selectedCategory) {
        case 'All Foods':
          return true;
        case 'Rice & Noodles':
          return food.foodCategory == 'rice_noodles';
        case 'Protein & Mains':
          return food.foodCategory == 'protein_mains';
        case 'Snacks & Fruits':
          return food.foodCategory == 'snacks_fruits';
        case 'Drinks':
          return food.foodCategory == 'drinks';
        default:
          return true;
      }
    }).toList();
  }

  IconData _iconForFoodCategory(String category) {
    switch (category) {
      case 'Recommended':
        return Icons.auto_awesome_rounded;
      case 'All Foods':
        return Icons.grid_view_rounded;
      case 'Rice & Noodles':
        return Icons.ramen_dining_rounded;
      case 'Protein & Mains':
        return Icons.egg_alt_rounded;
      case 'Snacks & Fruits':
        return Icons.apple_rounded;
      case 'Drinks':
        return Icons.local_cafe_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  void _onFoodTapped(FoodItem food) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PortionMultiplierDialog(
        food: food,
        mealSlot: widget.mealSlot,
      ),
    );
  }

  Future<void> _openAddCustomFood() async {
    final newFood = await showModalBottomSheet<FoodItem?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddCustomFoodDialog(),
    );

    if (!mounted) return;
    await _loadCustomDietaryTags();
    ref.invalidate(customDietaryTagsProvider);

    if (newFood != null && mounted) {
      ref.invalidate(allFoodsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added "${newFood.name}" to custom foods')),
      );
      _fetchFoods();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final recentFoodsAsync = ref.watch(recentFoodsProvider);
    final profile = ref.watch(userProfileProvider).value;
    final displayedFoods = _computeDisplayedFoods(profile);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mealSlot == MealSlot.lateSnack
              ? 'Log Late Snack'
              : 'Add to ${widget.mealSlot.label}',
          style: const TextStyle(fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: FilledButton.tonalIcon(
              onPressed: _openAddCustomFood,
              icon: const Icon(Icons.add, size: 16),
              label: const Text(
                'Custom',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── SEARCH INPUT ───
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              autofocus: false,
              decoration: InputDecoration(
                hintText: 'Search Verified Food Library...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _fetchFoods();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) {
                // Auto-switch from Recommended to All Foods when user searches by name.
                if (value.trim().isNotEmpty &&
                    _selectedCategory == 'Recommended') {
                  setState(() => _selectedCategory = 'All Foods');
                }
                _fetchFoods();
              },
            ),
          ),

          // ─── CATEGORY FILTER CHIPS ───
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                for (final cat in _kCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: FilterChip(
                      showCheckmark: false,
                      avatar: Icon(_iconForFoodCategory(cat), size: 16),
                      label: Text(cat),
                      selected: _selectedCategory == cat,
                      onSelected: (bool selected) {
                        if (selected) {
                          setState(() => _selectedCategory = cat);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),

          // ─── DIETARY FILTER CHIPS ───
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                DietaryFilterChip(
                  label: 'Halal',
                  tag: 'halal',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                const SizedBox(width: 8),
                DietaryFilterChip(
                  label: 'Vegetarian',
                  tag: 'vegetarian',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                const SizedBox(width: 8),
                DietaryFilterChip(
                  label: 'Lactose Free',
                  tag: 'lactose_free',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                for (final customEntry in _customDietaryTags.entries) ...[
                  const SizedBox(width: 8),
                  DietaryFilterChip(
                    label: customEntry.value,
                    tag: customEntry.key,
                    selected: _selectedDietaryFilters,
                    onToggled: _fetchFoods,
                  ),
                ],
              ],
            ),
          ),

          // ─── RECENT FOODS CHIPS ───
          recentFoodsAsync.when(
            data: (recentFoods) {
              if (recentFoods.isEmpty) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.history,
                          size: 15,
                          color: colorScheme.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Recent Foods',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: recentFoods.map((rf) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ActionChip(
                              avatar: const Icon(Icons.add, size: 14),
                              label: Text(
                                '${rf.name} (${rf.calories.toStringAsFixed(0)} kcal)',
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () => _onFoodTapped(rf),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const Divider(height: 12),

          // ─── FILTERED VERIFIED FOOD LIBRARY LIST ───
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayedFoods.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 48,
                              color: colorScheme.outline,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No foods found',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Try adjusting your search or category filter.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _openAddCustomFood,
                              icon: const Icon(Icons.add),
                              label: const Text('Add Custom Food'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: displayedFoods.length,
                        itemBuilder: (context, index) {
                          final food = displayedFoods[index];
                          return FoodListTile(
                            food: food,
                            onTap: () => _onFoodTapped(food),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
