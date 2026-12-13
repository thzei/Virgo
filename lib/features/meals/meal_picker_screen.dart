/// Role in Architecture: Presentation UI — Food Search & Meal Picker Screen
///
/// What it does: Displays the searchable food catalog locked to a [MealSlot],
/// with non-scrolling Recommended / Recent / All toggle, unified Category +
/// Dietary bottom sheet filter, and 1-tap "+" quick-logging with Undo.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/recommendation_engine.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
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

enum _MealQuickTab { recommended, recent, all }

/// Food Search & Selection Screen pre-locked to a specific [MealSlot].
///
/// Uses a unified Filter bottom sheet for Food Categories & Dietary Preferences,
/// a non-scrolling `Recommended | Recent | All` segmented toggle, and 1-tap `+`
/// logging alongside full row serving-picker inspection.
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
  static const List<String> _kFoodCategories = [
    'All Categories',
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
  _MealQuickTab _quickTab = _MealQuickTab.recommended;
  String _selectedFoodCategory = 'All Categories';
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
    try {
      final customTags = await DatabaseHelper.instance.getCustomDietaryTags();
      if (mounted) {
        setState(() {
          _customDietaryTags = Map<String, String>.fromEntries(
            customTags.entries
                .where((e) => !_kBuiltInDietaryTags.contains(e.key)),
          );
        });
      }
    } catch (_) {
      // Offline widget tests without initialized sqflite fall back gracefully.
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

    try {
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
    } catch (_) {
      if (mounted) {
        setState(() {
          _foods = const [];
          _isLoading = false;
        });
      }
    }
  }

  bool _matchesFoodCategory(FoodItem food) {
    switch (_selectedFoodCategory) {
      case 'Rice & Noodles':
        return food.foodCategory == 'rice_noodles';
      case 'Protein & Mains':
        return food.foodCategory == 'protein_mains';
      case 'Snacks & Fruits':
        return food.foodCategory == 'snacks_fruits';
      case 'Drinks':
        return food.foodCategory == 'drinks';
      case 'All Categories':
      default:
        return true;
    }
  }

  List<FoodItem> _computeDisplayedFoods(
    UserProfile? profile,
    List<FoodItem> recentFoods,
  ) {
    if (_quickTab == _MealQuickTab.recent) {
      final query = _searchController.text.trim().toLowerCase();
      return recentFoods.where((food) {
        final matchesQuery =
            query.isEmpty || food.name.toLowerCase().contains(query);
        final matchesTags = _selectedDietaryFilters.isEmpty ||
            _selectedDietaryFilters.every(
              (tag) => food.dietaryTags.contains(tag),
            );
        return matchesQuery && matchesTags && _matchesFoodCategory(food);
      }).toList();
    }

    final categoryFiltered =
        _foods.where(_matchesFoodCategory).toList(growable: false);

    if (_quickTab == _MealQuickTab.recommended) {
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
        allFoods: categoryFiltered,
        limit: 8,
      );
    }

    return categoryFiltered;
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

  Future<void> _quickLogFood(FoodItem food) async {
    HapticFeedback.lightImpact();
    final notifier = ref.read(dailyLogProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final logId = await notifier.addFoodLog(
      itemId: food.id,
      name: food.name,
      quantity: 1.0,
      calories: food.calories,
      mealSlot: widget.mealSlot,
    );
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Logged ${food.name}'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => notifier.deleteLog(logId),
          ),
        ),
      );
  }

  void _openUnifiedFilterSheet() {
    var draftCategory = _selectedFoodCategory;
    final draftDietary = Set<String>.from(_selectedDietaryFilters);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final isDark = theme.brightness == Brightness.dark;
            final primary = AppColors.primary(isDark);

            return MatteFrostedSheet(
              maxHeightFraction: 0.78,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Filter Foods',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Food Category Section
                    Text(
                      'Food Category',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cat in _kFoodCategories)
                          _SheetFilterPill(
                            label: cat,
                            isSelected: draftCategory == cat,
                            isDark: isDark,
                            primary: primary,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setSheetState(() => draftCategory = cat);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const HairlineDivider(),
                    const SizedBox(height: 16),

                    // 2. Dietary Preferences Section
                    Text(
                      'Dietary Preferences',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        DietaryFilterChip(
                          label: 'Halal',
                          tag: 'halal',
                          selected: draftDietary,
                          onToggled: () => setSheetState(() {}),
                        ),
                        DietaryFilterChip(
                          label: 'Vegetarian',
                          tag: 'vegetarian',
                          selected: draftDietary,
                          onToggled: () => setSheetState(() {}),
                        ),
                        DietaryFilterChip(
                          label: 'Lactose Free',
                          tag: 'lactose_free',
                          selected: draftDietary,
                          onToggled: () => setSheetState(() {}),
                        ),
                        for (final customEntry in _customDietaryTags.entries)
                          DietaryFilterChip(
                            label: customEntry.value,
                            tag: customEntry.key,
                            selected: draftDietary,
                            onToggled: () => setSheetState(() {}),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // 3. Clear Filters & Apply Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedFoodCategory = 'All Categories';
                                _selectedDietaryFilters.clear();
                              });
                              _fetchFoods();
                              Navigator.of(sheetCtx).pop();
                            },
                            child: const Text('Clear Filters'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedFoodCategory = draftCategory;
                                _selectedDietaryFilters
                                  ..clear()
                                  ..addAll(draftDietary);
                                if (draftCategory != 'All Categories' &&
                                    _quickTab == _MealQuickTab.recommended) {
                                  _quickTab = _MealQuickTab.all;
                                }
                              });
                              _fetchFoods();
                              Navigator.of(sheetCtx).pop();
                            },
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
    final recentFoods =
        ref.watch(recentFoodsProvider).value ?? const <FoodItem>[];
    final profile = ref.watch(userProfileProvider).value;
    final displayedFoods = _computeDisplayedFoods(profile, recentFoods);

    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final activeFilterCount =
        (_selectedFoodCategory != 'All Categories' ? 1 : 0) +
            _selectedDietaryFilters.length;

    return MatteScrollHost(
      builder: (context, isScrolled) => Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: MatteFrostedAppBar(
          isScrolled: isScrolled,
          title: Text(
            widget.mealSlot.label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: MattePressScale(
                child: FilledButton.tonalIcon(
                  onPressed: _openAddCustomFood,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    'Custom',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: primary.withValues(alpha: 0.14),
                    foregroundColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: AmbientGlassBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ─── SEARCH INPUT + UNIFIED FILTER BUTTON ───
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: false,
                          decoration: InputDecoration(
                            hintText: 'Search foods...',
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
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (value) {
                            if (value.trim().isNotEmpty &&
                                _quickTab == _MealQuickTab.recommended) {
                              setState(() => _quickTab = _MealQuickTab.all);
                            }
                            _fetchFoods();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      MattePressScale(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Material(
                                color: activeFilterCount > 0
                                    ? primary.withValues(alpha: 0.14)
                                    : AppColors.well(isDark),
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _openUnifiedFilterSheet,
                                  child: Tooltip(
                                    message: 'Filter Foods',
                                    child: Icon(
                                      Icons.tune_rounded,
                                      size: 20,
                                      color: activeFilterCount > 0
                                          ? primary
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (activeFilterCount > 0)
                              Positioned(
                                top: -4,
                                right: -4,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 18,
                                    minHeight: 18,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primary,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$activeFilterCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      fontFeatures: AppColors.tabularFigures,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ─── NON-SCROLLING QUICK TOGGLE (RECOMMENDED | RECENT | ALL) ───
                LiquidGlassSegmentedControl<_MealQuickTab>(
                  height: 44,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  selectedValue: _quickTab,
                  segments: const [
                    GlassSegment(
                      value: _MealQuickTab.recommended,
                      label: 'Recommended',
                    ),
                    GlassSegment(
                      value: _MealQuickTab.recent,
                      label: 'Recent',
                    ),
                    GlassSegment(
                      value: _MealQuickTab.all,
                      label: 'All',
                    ),
                  ],
                  onValueChanged: (tab) => setState(() => _quickTab = tab),
                ),

                // ─── GROUPED VERIFIED FOOD LIBRARY LIST ───
                Expanded(
                  child: (_isLoading && _quickTab != _MealQuickTab.recent)
                      ? const Center(child: CircularProgressIndicator())
                      : displayedFoods.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.search_off,
                                    size: 44,
                                    color: colorScheme.outline,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _quickTab == _MealQuickTab.recent
                                        ? 'No recent foods yet'
                                        : 'No foods found',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _quickTab == _MealQuickTab.recent
                                        ? 'Foods you log will appear here for quick re-entry.'
                                        : 'Try adjusting your search or filter settings.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: primary,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: _openAddCustomFood,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Custom Food'),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.only(top: 2, bottom: 28),
                              itemCount: displayedFoods.length,
                              itemBuilder: (context, index) {
                                final food = displayedFoods[index];
                                return FoodListTile(
                                  food: food,
                                  isGrouped: true,
                                  isFirst: index == 0,
                                  isLast: index == displayedFoods.length - 1,
                                  onTap: () => _onFoodTapped(food),
                                  onQuickAdd: () => _quickLogFood(food),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetFilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final Color primary;
  final VoidCallback onTap;

  const _SheetFilterPill({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final textColor =
        isSelected ? primary : Theme.of(context).colorScheme.onSurface;

    return MattePressScale(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : AppColors.well(isDark),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.42)
                    : AppColors.hairline(isDark),
                width: 0.75,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
