import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/recommendation_engine.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/food_item.dart';
import '../../models/meal_slot.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import 'add_custom_food_dialog.dart';

/// Clean Food Search & Selection Screen/Sheet pre-locked to a specific MealSlot.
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
              label: const Text('Custom', style: TextStyle(fontWeight: FontWeight.bold)),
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
                _FilterChipWidget(
                  label: 'Halal',
                  tag: 'halal',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                const SizedBox(width: 8),
                _FilterChipWidget(
                  label: 'Vegetarian',
                  tag: 'vegetarian',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                const SizedBox(width: 8),
                _FilterChipWidget(
                  label: 'Lactose Free',
                  tag: 'lactose_free',
                  selected: _selectedDietaryFilters,
                  onToggled: _fetchFoods,
                ),
                for (final customEntry in _customDietaryTags.entries) ...[
                  const SizedBox(width: 8),
                  _FilterChipWidget(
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
                        Icon(Icons.history, size: 15, color: colorScheme.secondary),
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
                          return _FoodTile(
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

class _FilterChipWidget extends StatelessWidget {
  final String label;
  final String tag;
  final Set<String> selected;
  final VoidCallback onToggled;

  const _FilterChipWidget({
    required this.label,
    required this.tag,
    required this.selected,
    required this.onToggled,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected.contains(tag);
    return FilterChip(
      showCheckmark: false,
      label: Text(label),
      selected: isSelected,
      onSelected: (bool sel) {
        if (sel) {
          selected.add(tag);
        } else {
          selected.remove(tag);
        }
        onToggled();
      },
    );
  }
}

class _FoodTile extends StatelessWidget {
  final FoodItem food;
  final VoidCallback onTap;

  const _FoodTile({
    required this.food,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withAlpha(80),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (food.isCustom) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Custom',
                              style: TextStyle(
                                fontSize: 10,
                                color: colorScheme.onSecondaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      food.portionSize,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(30),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${food.calories.toStringAsFixed(0)} kcal',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFB923C),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'P: ${food.protein}g • C: ${food.carbs}g • F: ${food.fat}g',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.outline,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: IconButton(
                    iconSize: 28,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      Icons.add_circle,
                      color: colorScheme.primary,
                    ),
                    tooltip: 'Add ${food.name}',
                    onPressed: onTap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PortionMultiplierDialog extends ConsumerStatefulWidget {
  final FoodItem food;
  final MealSlot mealSlot;

  const PortionMultiplierDialog({
    super.key,
    required this.food,
    required this.mealSlot,
  });

  @override
  ConsumerState<PortionMultiplierDialog> createState() =>
      _PortionMultiplierDialogState();
}

class _PortionMultiplierDialogState
    extends ConsumerState<PortionMultiplierDialog> {
  double _servings = 1.0;
  late MealSlot _slot;

  @override
  void initState() {
    super.initState();
    _slot = widget.mealSlot;
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final totalCalories = food.calories * _servings;
    final totalProtein = food.protein * _servings;
    final totalCarbs = food.carbs * _servings;
    final totalFat = food.fat * _servings;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    final calColor =
        isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
    final proteinColor =
        isDark ? const Color(0xFFFF7E33) : const Color(0xFFEA580C);
    final carbsColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final fatColor =
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);

    const servingPresets = [0.5, 1.0, 1.5, 2.0];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
          child: CustomPaint(
            foregroundPainter: SpecularRimPainter(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              isDark: isDark,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E2230).withValues(alpha: 0.94)
                    : const Color(0xFFFAF8F5).withValues(alpha: 0.96),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Top Header: Food Name, Base Portion subtitle, and top-right meal slot pill
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food.name,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Base Portion: ${food.portionSize}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CustomPaint(
                            foregroundPainter: SpecularRimPainter(
                              borderRadius: BorderRadius.circular(14),
                              isDark: isDark,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<MealSlot>(
                                  value: _slot,
                                  isDense: true,
                                  icon: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                  items: MealSlot.values.map((s) {
                                    return DropdownMenuItem(
                                      value: s,
                                      child: Text(s.label),
                                    );
                                  }).toList(),
                                  onChanged: (newSlot) {
                                    if (newSlot != null) {
                                      setState(() => _slot = newSlot);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Live 4-Column Macro Summary Card
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Row(
                          children: [
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Calories',
                                value: '${totalCalories.toStringAsFixed(0)} kcal',
                                color: calColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Protein',
                                value: '${totalProtein.toStringAsFixed(1)} g',
                                color: proteinColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Carbs',
                                value: '${totalCarbs.toStringAsFixed(1)} g',
                                color: carbsColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Fat',
                                value: '${totalFat.toStringAsFixed(1)} g',
                                color: fatColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Servings Quick Selection Chips (4-column Row, Expanded children)
                      const Text(
                        'Select Servings:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (int i = 0; i < servingPresets.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final s = servingPresets[i];
                                  final isSelected =
                                      (_servings - s).abs() < 0.05;
                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () =>
                                          setState(() => _servings = s),
                                      child: CustomPaint(
                                        foregroundPainter: SpecularRimPainter(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          isDark: isDark,
                                          strokeWidth: isSelected ? 1.2 : 0.9,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? colorScheme.primary
                                                    .withValues(alpha: 0.18)
                                                : colorScheme
                                                    .surfaceContainerHighest
                                                    .withValues(alpha: 0.50),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${s}x',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? colorScheme.primary
                                                  : colorScheme
                                                      .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Stepper: [-] 1.0x [+]
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            icon: const Icon(Icons.remove),
                            onPressed: _servings > 0.25
                                ? () => setState(() => _servings = double.parse(
                                    (_servings - 0.25).toStringAsFixed(2)))
                                : null,
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20.0),
                            child: Text(
                              '${_servings}x',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            icon: const Icon(Icons.add),
                            onPressed: _servings < 10.0
                                ? () => setState(() => _servings = double.parse(
                                    (_servings + 0.25).toStringAsFixed(2)))
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Equal-width Cancel | Log Meal buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('Log Meal'),
                              onPressed: () async {
                                await ref
                                    .read(dailyLogProvider.notifier)
                                    .addFoodLog(
                                      itemId: food.id,
                                      name: food.name,
                                      quantity: _servings,
                                      calories: double.parse(
                                        totalCalories.toStringAsFixed(1),
                                      ),
                                      mealSlot: _slot,
                                    );
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Logged ${_servings}x ${food.name} for ${_slot.label} (${totalCalories.toStringAsFixed(0)} kcal)',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveMacroColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _LiveMacroColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
