import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/recommendation_engine.dart';
import '../../models/food_item.dart';
import '../../models/meal_slot.dart';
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

  final _searchController = TextEditingController();
  final Set<String> _selectedDietaryFilters = {};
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
      _fetchFoods();
    });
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

  bool _isDrink(FoodItem food) {
    final nameLower = food.name.toLowerCase();
    final portion = food.portionSize.toLowerCase();
    return nameLower.contains('tea') ||
        nameLower.contains('teh') ||
        nameLower.contains('kopi') ||
        nameLower.contains('coffee') ||
        nameLower.contains('soya') ||
        nameLower.contains('soy milk') ||
        nameLower.contains('barley') ||
        nameLower.contains('juice') ||
        nameLower.contains('jus') ||
        nameLower.contains('water') ||
        nameLower.contains('ais') ||
        nameLower.contains('cham') ||
        nameLower.contains('drink') ||
        portion.contains('ml') ||
        portion.contains('cup') ||
        portion.contains('glass') ||
        portion.contains('mug');
  }

  bool _isRiceOrNoodles(FoodItem food) {
    if (_isDrink(food)) return false;
    final nameLower = food.name.toLowerCase();
    return nameLower.contains('rice') ||
        nameLower.contains('nasi') ||
        nameLower.contains('mee') ||
        nameLower.contains('kuey teow') ||
        nameLower.contains('kway teow') ||
        nameLower.contains('bihun') ||
        nameLower.contains('bee hoon') ||
        nameLower.contains('vermicelli') ||
        nameLower.contains('noodles') ||
        nameLower.contains('laksa') ||
        nameLower.contains('porridge') ||
        nameLower.contains('bubur') ||
        nameLower.contains('pasta') ||
        nameLower.contains('spaghetti');
  }

  bool _isProteinOrMains(FoodItem food) {
    if (_isDrink(food) || _isRiceOrNoodles(food)) return false;
    final nameLower = food.name.toLowerCase();
    return food.protein >= 8.0 ||
        nameLower.contains('chicken') ||
        nameLower.contains('ayam') ||
        nameLower.contains('fish') ||
        nameLower.contains('ikan') ||
        nameLower.contains('beef') ||
        nameLower.contains('daging') ||
        nameLower.contains('mutton') ||
        nameLower.contains('kambing') ||
        nameLower.contains('egg') ||
        nameLower.contains('telur') ||
        nameLower.contains('tofu') ||
        nameLower.contains('tauhu') ||
        nameLower.contains('tempeh') ||
        nameLower.contains('dhal') ||
        nameLower.contains('curry') ||
        nameLower.contains('soup') ||
        nameLower.contains('soto') ||
        nameLower.contains('yong tau foo') ||
        nameLower.contains('thali') ||
        nameLower.contains('bak kut teh');
  }

  bool _isSnackOrFruit(FoodItem food) {
    if (_isDrink(food) || _isRiceOrNoodles(food)) return false;
    final nameLower = food.name.toLowerCase();
    return nameLower.contains('banana') ||
        nameLower.contains('pisang') ||
        nameLower.contains('apple') ||
        nameLower.contains('epal') ||
        nameLower.contains('papaya') ||
        nameLower.contains('betik') ||
        nameLower.contains('guava') ||
        nameLower.contains('jambu') ||
        nameLower.contains('fruit') ||
        nameLower.contains('buah') ||
        nameLower.contains('toast') ||
        nameLower.contains('roti') ||
        nameLower.contains('thosai') ||
        nameLower.contains('tosai') ||
        nameLower.contains('idli') ||
        nameLower.contains('pau') ||
        nameLower.contains('karipap') ||
        nameLower.contains('puff') ||
        nameLower.contains('kuih') ||
        nameLower.contains('popiah') ||
        nameLower.contains('keropok') ||
        nameLower.contains('tau foo fah') ||
        nameLower.contains('almond') ||
        nameLower.contains('nut') ||
        nameLower.contains('peanut') ||
        nameLower.contains('yogurt') ||
        nameLower.contains('snack') ||
        food.calories < 250.0;
  }

  bool _matchesCategory(FoodItem food) {
    final profile = ref.watch(userProfileProvider).value;
    switch (_selectedCategory) {
      case 'All Foods':
        return true;
      case 'Drinks':
        return _isDrink(food);
      case 'Rice & Noodles':
        return _isRiceOrNoodles(food);
      case 'Protein & Mains':
        return _isProteinOrMains(food);
      case 'Snacks & Fruits':
        return _isSnackOrFruit(food);
      case 'Recommended':
      default:
        if (profile != null) {
          final recs = RecommendationEngine.recommendFoodsForSlot(
            profile: profile,
            slot: widget.mealSlot,
            allFoods: _foods,
            limit: 50,
          );
          if (recs.isNotEmpty) {
            return recs.any((r) => r.id == food.id || r.name == food.name);
          }
        }
        return true;
    }
  }

  void _onFoodTapped(FoodItem food) {
    showDialog<void>(
      context: context,
      builder: (_) => PortionMultiplierDialog(
        food: food,
        mealSlot: widget.mealSlot,
      ),
    );
  }

  Future<void> _openAddCustomFood() async {
    final newFood = await showDialog<FoodItem?>(
      context: context,
      builder: (_) => const AddCustomFoodDialog(),
    );

    if (newFood != null && mounted) {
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
    final allFoodsAsync = ref.watch(allFoodsProvider);
    final profile = ref.watch(userProfileProvider).value;
    final displayedFoods = _foods.where(_matchesCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Add to ${widget.mealSlot.label}'),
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
              onChanged: (_) => _fetchFoods(),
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
              ],
            ),
          ),

          // ─── RECOMMENDED FOR YOUR GOAL CHIPS ───
          allFoodsAsync.when(
            data: (allFoods) {
              if (profile == null) return const SizedBox.shrink();
              final recs = RecommendationEngine.recommendFoodsForSlot(
                profile: profile,
                slot: widget.mealSlot,
                allFoods: allFoods,
                limit: 5,
              );
              if (recs.isEmpty) return const SizedBox.shrink();

              return Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 15, color: colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          'Recommended for Your Goal',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: recs.map((rec) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ActionChip(
                              avatar: const Icon(Icons.add, size: 14),
                              label: Text(
                                '${rec.name} (${rec.calories.toStringAsFixed(0)} kcal)',
                                style: const TextStyle(fontSize: 12),
                                maxLines: 1,
                                softWrap: false,
                              ),
                              onPressed: () => _onFoodTapped(rec),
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

    return AlertDialog(
      title: Text(food.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Base Portion: ${food.portionSize}',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),

            // Meal Slot Dropdown / Selector
            Row(
              children: [
                const Text(
                  'Meal Slot:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 12),
                DropdownButton<MealSlot>(
                  value: _slot,
                  isDense: true,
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
              ],
            ),
            const SizedBox(height: 16),

            // Servings Quick Selection Chips
            const Text(
              'Select Servings:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [0.5, 1.0, 1.5, 2.0].map((s) {
                final isSelected = (_servings - s).abs() < 0.05;
                return ChoiceChip(
                  showCheckmark: false,
                  label: Text('${s}x'),
                  selected: isSelected,
                  onSelected: (bool sel) {
                    if (sel) setState(() => _servings = s);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Stepper
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  icon: const Icon(Icons.remove),
                  onPressed: _servings > 0.25
                      ? () => setState(() => _servings =
                          double.parse((_servings - 0.25).toStringAsFixed(2)))
                      : null,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                      ? () => setState(() => _servings =
                          double.parse((_servings + 0.25).toStringAsFixed(2)))
                      : null,
                ),
              ],
            ),
            const Divider(height: 24),

            // Macro summary for selected portion
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Calories:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${totalCalories.toStringAsFixed(0)} kcal',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Text('P: ${totalProtein.toStringAsFixed(1)}g'),
                      Text('C: ${totalCarbs.toStringAsFixed(1)}g'),
                      Text('F: ${totalFat.toStringAsFixed(1)}g'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.check),
          label: const Text('Log Meal'),
          onPressed: () async {
            await ref.read(dailyLogProvider.notifier).addFoodLog(
                  itemId: food.id,
                  name: food.name,
                  quantity: _servings,
                  calories: double.parse(totalCalories.toStringAsFixed(1)),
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
      ],
    );
  }
}
