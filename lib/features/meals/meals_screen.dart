/// Role in Architecture: Presentation UI — Meals & Nutrition Screen
///
/// What it does: Displays today's calorie & macro summary card plus the 5
/// daily meal-slot cards that launch [FoodSearchScreen] for food logging.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import 'meal_picker_screen.dart';
import 'models/meal_slot.dart';
import 'providers/daily_log_provider.dart';
import 'widgets/meal_slot_card.dart';

export 'widgets/serving_picker_sheet.dart'
    show PortionMultiplierDialog, ServingPickerSheet;

/// Idiomatic alias for [LogMealScreen].
typedef MealsScreen = LogMealScreen;

/// Main Meals tab showing Today's Nutrition Summary and 5 time-aware meal slots.
///
/// Watches [dailyLogProvider], [targetCaloriesProvider], and
/// [todayMacroSummaryProvider] in `build()` so logging or deleting food in any
/// sub-screen automatically refreshes totals here.
class LogMealScreen extends ConsumerStatefulWidget {
  final MealSlot? initialMealSlot;

  const LogMealScreen({
    super.key,
    this.initialMealSlot,
  });

  @override
  ConsumerState<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends ConsumerState<LogMealScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialMealSlot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openSearchForSlot(widget.initialMealSlot!);
      });
    }
  }

  void _openSearchForSlot(MealSlot slot) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodSearchScreen(mealSlot: slot),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final logState = ref.watch(dailyLogProvider);
    final targetCalories = ref.watch(targetCaloriesProvider);
    final profile = ref.watch(userProfileProvider).value;
    final macroAsync = ref.watch(todayMacroSummaryProvider);
    final currentSlot = MealSlot.fromTime(DateTime.now());

    final goal = profile?.goal ?? FitnessGoal.maintenance;
    final int recCarbPct;
    final int recProteinPct;
    final int recFatPct;

    switch (goal) {
      case FitnessGoal.weightLoss:
        recCarbPct = 40;
        recProteinPct = 35;
        recFatPct = 25;
        break;
      case FitnessGoal.weightGain:
        recCarbPct = 45;
        recProteinPct = 30;
        recFatPct = 25;
        break;
      case FitnessGoal.maintenance:
        recCarbPct = 50;
        recProteinPct = 25;
        recFatPct = 25;
        break;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meals & Nutrition'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(dailyLogProvider.notifier).loadTodayLogs();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
          children: [
            // Search trigger opens picker locked to the active meal slot.
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openSearchForSlot(currentSlot),
              child: IgnorePointer(
                child: TextField(
                  readOnly: true,
                  decoration: InputDecoration(
                    hintText: 'Search Verified Food Library...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Today's Nutrition Summary card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Today's Nutrition Summary",
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${logState.totalCaloriesConsumed.toStringAsFixed(0)} / ${targetCalories.toStringAsFixed(0)} kcal',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: targetCalories > 0
                            ? (logState.totalCaloriesConsumed / targetCalories)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 8,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          logState.totalCaloriesConsumed > targetCalories
                              ? Colors.orange.shade800
                              : const Color(0xFF4ADE80),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Carbs / Protein / Fat horizontal bars
                    macroAsync.when(
                      data: (macro) {
                        final isDark = theme.brightness == Brightness.dark;
                        final carbsColor = AppColors.carbs(isDark);
                        final proteinColor = AppColors.protein(isDark);
                        final fatColor = AppColors.fat(isDark);

                        final targetCarbsG = targetCalories > 0
                            ? (targetCalories * (recCarbPct / 100.0)) / 4.0
                            : 0.0;
                        final targetProteinG = targetCalories > 0
                            ? (targetCalories * (recProteinPct / 100.0)) / 4.0
                            : 0.0;
                        final targetFatG = targetCalories > 0
                            ? (targetCalories * (recFatPct / 100.0)) / 9.0
                            : 0.0;

                        return Column(
                          children: [
                            MacroHorizontalBar(
                              label: 'Carbs',
                              eatenGrams: macro.totalCarbsGrams,
                              targetGrams: targetCarbsG,
                              recPct: recCarbPct,
                              color: carbsColor,
                            ),
                            const SizedBox(height: 10),
                            MacroHorizontalBar(
                              label: 'Protein',
                              eatenGrams: macro.totalProteinGrams,
                              targetGrams: targetProteinG,
                              recPct: recProteinPct,
                              color: proteinColor,
                            ),
                            const SizedBox(height: 10),
                            MacroHorizontalBar(
                              label: 'Fat',
                              eatenGrams: macro.totalFatGrams,
                              targetGrams: targetFatG,
                              recPct: recFatPct,
                              color: fatColor,
                            ),
                          ],
                        );
                      },
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12.0),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 5 Meal Slot Cards
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Meal Slots',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${logState.foodCount} foods logged',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            ...MealSlot.values.map((slot) {
              final slotLogs = logState.logsForSlot(slot);
              final slotCalories = logState.caloriesForSlot(slot);
              final isCurrent = slot == currentSlot;

              return MealSlotSectionCard(
                slot: slot,
                logs: slotLogs,
                slotCalories: slotCalories,
                targetCalories: targetCalories,
                isCurrentSlot: isCurrent,
                onAddPressed: () => _openSearchForSlot(slot),
                onDeleteLog: (id) {
                  // `ref.read` triggers a delete action inside the notifier.
                  ref.read(dailyLogProvider.notifier).deleteLog(id);
                },
              );
            }),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
