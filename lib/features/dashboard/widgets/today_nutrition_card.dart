/// Role in Architecture: Presentation UI — Dashboard Nutrition Summary Card
///
/// What it does: Displays Today's Nutrition progress, goal-based Carbs/Protein/Fat
/// horizontal bars, quick meal-slot calorie tags, and the "+ Log Meal" shortcut.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../meals/meals_screen.dart';
import '../../meals/models/meal_slot.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';

/// Dashboard nutrition summary card watching today's macro breakdown & logs.
class TodayNutritionCard extends ConsumerWidget {
  final double eaten;
  final double target;
  final FitnessGoal goal;

  const TodayNutritionCard({
    super.key,
    required this.eaten,
    required this.target,
    required this.goal,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final macroAsync = ref.watch(todayMacroSummaryProvider);
    final logs = ref.watch(dailyLogProvider).logs;
    final currentSlot = MealSlot.fromTime(DateTime.now());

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

    final progress = target > 0 ? (eaten / target).clamp(0.0, 1.0) : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Today's Nutrition",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${eaten.toStringAsFixed(0)} / ${target.toStringAsFixed(0)} kcal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: eaten > target
                              ? colorScheme.error
                              : const Color(0xFFFB923C),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LogMealScreen(initialMealSlot: currentSlot),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Log Meal'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(
                  eaten > target ? colorScheme.error : const Color(0xFF4ADE80),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Macro Breakdown',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Flexible(
                  child: Text(
                    '$recCarbPct%C • $recProteinPct%P • $recFatPct%F',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: colorScheme.outline,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            macroAsync.when(
              data: (macro) {
                final targetCarbsG =
                    target > 0 ? (target * (recCarbPct / 100.0)) / 4.0 : 0.0;
                final targetProteinG =
                    target > 0 ? (target * (recProteinPct / 100.0)) / 4.0 : 0.0;
                final targetFatG =
                    target > 0 ? (target * (recFatPct / 100.0)) / 9.0 : 0.0;

                return Column(
                  children: [
                    MacroHorizontalRow(
                      label: 'Carbs',
                      eatenGrams: macro.totalCarbsGrams,
                      targetGrams: targetCarbsG,
                      recPct: recCarbPct,
                      color: AppColors.carbs(isDark),
                    ),
                    const SizedBox(height: 8),
                    MacroHorizontalRow(
                      label: 'Protein',
                      eatenGrams: macro.totalProteinGrams,
                      targetGrams: targetProteinG,
                      recPct: recProteinPct,
                      color: AppColors.protein(isDark),
                    ),
                    const SizedBox(height: 8),
                    MacroHorizontalRow(
                      label: 'Fat',
                      eatenGrams: macro.totalFatGrams,
                      targetGrams: targetFatG,
                      recPct: recFatPct,
                      color: AppColors.fat(isDark),
                    ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: MealSlot.values.map((slot) {
                final slotLogs =
                    logs.where((l) => l.isFood && l.mealSlot == slot.name);
                final slotKcal =
                    slotLogs.fold<double>(0.0, (sum, l) => sum + l.calories);

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        slot.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (slotKcal > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '${slotKcal.toStringAsFixed(0)} kcal',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFB923C),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact horizontal macro bar used inside [TodayNutritionCard].
class MacroHorizontalRow extends StatelessWidget {
  final String label;
  final double eatenGrams;
  final double targetGrams;
  final int recPct;
  final Color color;

  const MacroHorizontalRow({
    super.key,
    required this.label,
    required this.eatenGrams,
    required this.targetGrams,
    required this.recPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress =
        targetGrams > 0 ? (eatenGrams / targetGrams).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
            Text(
              '${eatenGrams.toInt()} / ${targetGrams.toInt()} g ($recPct%)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
