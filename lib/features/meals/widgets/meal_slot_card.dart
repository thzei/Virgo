/// Role in Architecture: Presentation UI — Meal Slot & Macro Progress Widgets
///
/// What it does: Renders the horizontal Carbs/Protein/Fat progress bars and the
/// 5 daily meal-slot cards (Breakfast through Late Snack) with "+ Add" buttons.
library;

import 'package:flutter/material.dart';
import '../models/daily_log.dart';
import '../models/meal_slot.dart';

/// Single macro progress bar showing eaten grams, target grams, and goal %.
class MacroHorizontalBar extends StatelessWidget {
  final String label;
  final double eatenGrams;
  final double targetGrams;
  final int recPct;
  final Color color;

  const MacroHorizontalBar({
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
    final fraction =
        targetGrams > 0 ? (eatenGrams / targetGrams).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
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
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${eatenGrams.toInt()} / ${targetGrams.toInt()} g ($recPct%)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

/// Card for one of the 5 daily meal slots showing time window, calorie target
/// recommendation, logged foods, and an "+ Add" action button.
class MealSlotSectionCard extends StatelessWidget {
  final MealSlot slot;
  final List<DailyLog> logs;
  final double slotCalories;
  final double targetCalories;
  final bool isCurrentSlot;
  final VoidCallback onAddPressed;
  final ValueChanged<int> onDeleteLog;

  const MealSlotSectionCard({
    super.key,
    required this.slot,
    required this.logs,
    required this.slotCalories,
    required this.targetCalories,
    required this.isCurrentSlot,
    required this.onAddPressed,
    required this.onDeleteLog,
  });

  String _getRecommendedRange() {
    final target = targetCalories > 0 ? targetCalories : 2000.0;
    switch (slot) {
      case MealSlot.breakfast:
        final min = (target * 0.20).round();
        final max = (target * 0.25).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.lunch:
        final min = (target * 0.30).round();
        final max = (target * 0.35).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.afternoonSnack:
        final min = (target * 0.08).round();
        final max = (target * 0.12).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.dinner:
        final min = (target * 0.25).round();
        final max = (target * 0.30).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.lateSnack:
        final min = (target * 0.04).round();
        final max = (target * 0.08).round();
        return 'Rec: $min – $max kcal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasLogs = logs.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: hasLogs || isCurrentSlot ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isCurrentSlot
            ? BorderSide(
                color: colorScheme.primary.withValues(alpha: 0.47),
                width: 1.5,
              )
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: isCurrentSlot
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  child: Icon(
                    slot.icon,
                    size: 18,
                    color: isCurrentSlot
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            slot.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (isCurrentSlot) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary
                                    .withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'NOW',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${slot.timeRange} • ${_getRecommendedRange()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${slotCalories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: hasLogs
                            ? Colors.orange.shade800
                            : colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                      onPressed: onAddPressed,
                      icon: const Icon(Icons.add, size: 14),
                      label: const Text('Add', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),

            if (hasLogs) ...[
              const Divider(height: 18),
              ...logs.map((log) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${log.name} (${log.quantityOrDuration} serving)',
                          style: const TextStyle(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '+${log.calories.toStringAsFixed(0)} kcal',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade800,
                            ),
                          ),
                          if (log.id != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 14),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => onDeleteLog(log.id!),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
