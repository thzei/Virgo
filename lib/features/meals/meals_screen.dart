/// Role in Architecture: Presentation UI — Meals & Nutrition Screen
///
/// What it does: Displays today's calorie & macro summary card plus all 5 daily
/// meal slots merged inside one grouped Layer-1 container with 0.75px hairlines.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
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

/// Main Meals tab showing Today's Nutrition Summary and 5 grouped meal slots.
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

    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final calProgress = targetCalories > 0
        ? (logState.totalCaloriesConsumed / targetCalories).clamp(0.0, 1.0)
        : 0.0;

    return AmbientGlassBackground.wrapIfNeeded(
      context,
      child: MatteScrollHost(
        builder: (context, isScrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: MatteFrostedAppBar(
            isScrolled: isScrolled,
            title: const Text('Meals & Nutrition'),
          ),
          body: Builder(
            builder: (bodyContext) {
              final topInset = MediaQuery.paddingOf(bodyContext).top + 12.0;
              return RefreshIndicator(
                onRefresh: () async {
                  await ref.read(dailyLogProvider.notifier).loadTodayLogs();
                },
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, topInset, 16, 112),
                  children: [
                    // Search trigger opens picker locked to the active meal slot.
                    MattePressScale(
                      child: GlassCard(
                        padding: EdgeInsets.zero,
                        borderRadius: BorderRadius.circular(14),
                        backgroundColor: AppColors.well(isDark),
                        onTap: () => _openSearchForSlot(currentSlot),
                        child: const IgnorePointer(
                          child: TextField(
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: 'Search foods...',
                              prefixIcon: Icon(Icons.search),
                              fillColor: Colors.transparent,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Today's Nutrition Summary card
                    MatteEntrance(
                      index: 0,
                      child: GlassCard(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    "Today's Nutrition Summary",
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${logState.totalCaloriesConsumed.toStringAsFixed(0)} / ${targetCalories.toStringAsFixed(0)} kcal',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: AppColors.tabularFigures,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: calProgress),
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              builder: (context, animVal, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: animVal,
                                  minHeight: 7,
                                  backgroundColor: AppColors.well(isDark),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    logState.totalCaloriesConsumed >
                                            targetCalories
                                        ? AppColors.burned(isDark)
                                        : AppColors.target(isDark),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Carbs / Protein / Fat horizontal bars
                            macroAsync.when(
                              data: (macro) {
                                final carbsColor = AppColors.carbs(isDark);
                                final proteinColor = AppColors.protein(isDark);
                                final fatColor = AppColors.fat(isDark);

                                final targetCarbsG = targetCalories > 0
                                    ? (targetCalories * (recCarbPct / 100.0)) /
                                        4.0
                                    : 0.0;
                                final targetProteinG = targetCalories > 0
                                    ? (targetCalories *
                                            (recProteinPct / 100.0)) /
                                        4.0
                                    : 0.0;
                                final targetFatG = targetCalories > 0
                                    ? (targetCalories * (recFatPct / 100.0)) /
                                        9.0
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
                    const SizedBox(height: 18),

                    // Section header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Meal Slots',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${logState.foodCount} foods logged',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: AppColors.tabularFigures,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // All 5 Meal Slots grouped inside ONE clean Layer-1 container
                    GlassCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < MealSlot.values.length; i++) ...[
                            MealSlotSectionCard(
                              slot: MealSlot.values[i],
                              logs: logState.logsForSlot(MealSlot.values[i]),
                              slotCalories:
                                  logState.caloriesForSlot(MealSlot.values[i]),
                              targetCalories: targetCalories,
                              isCurrentSlot: MealSlot.values[i] == currentSlot,
                              embedded: true,
                              onAddPressed: () =>
                                  _openSearchForSlot(MealSlot.values[i]),
                              onDeleteLog: (id) {
                                ref
                                    .read(dailyLogProvider.notifier)
                                    .deleteLog(id);
                              },
                            ),
                            if (i < MealSlot.values.length - 1)
                              const HairlineDivider(indent: 16, endIndent: 16),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
