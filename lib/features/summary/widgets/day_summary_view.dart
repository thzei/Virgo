/// Role in Architecture: Presentation UI — Summary Day View Tab
///
/// What it does: Displays the 7-day horizontal date selector, daily calorie
/// balance card, and grouped meal & workout logs for the chosen calendar day.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../meals/models/daily_log.dart';
import 'weekly_calorie_chart_card.dart';

/// Day perspective showing a 7-day date strip, Daily Balance, and logs list.
class DaySummaryView extends StatelessWidget {
  final DateTime selectedDate;
  final double targetCalories;
  final List<DailyLog> dayLogs;
  final DailySummary? daySummary;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<DailyLog> onDeleteLog;

  const DaySummaryView({
    super.key,
    required this.selectedDate,
    required this.targetCalories,
    required this.dayLogs,
    required this.daySummary,
    required this.onDateSelected,
    required this.onDeleteLog,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final targetColor = AppColors.target(isDark);
    final eatenColor = AppColors.eaten(isDark);
    final burnedColor = AppColors.burned(isDark);

    final foodLogs = dayLogs.where((l) => l.isFood).toList();
    final actLogs = dayLogs.where((l) => l.isActivity).toList();

    final eaten = daySummary?.caloriesEaten ?? 0.0;
    final burned = daySummary?.caloriesBurned ?? 0.0;
    final net = eaten - burned;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
      children: [
        HorizontalDateStrip(
          selectedDate: selectedDate,
          onDateSelected: onDateSelected,
        ),
        const SizedBox(height: 14),

        GlassCard(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daily Balance',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: targetColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Target: ${targetCalories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppColors.tabularFigures,
                        color: targetColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatItem(
                      label: 'Eaten',
                      value: '${eaten.toStringAsFixed(0)} kcal',
                      color: eatenColor,
                    ),
                  ),
                  Expanded(
                    child: StatItem(
                      label: 'Burned',
                      value: '${burned.toStringAsFixed(0)} kcal',
                      color: burnedColor,
                    ),
                  ),
                  Expanded(
                    child: StatItem(
                      label: 'Net Total',
                      value: '${net.toStringAsFixed(0)} kcal',
                      color: net <= targetCalories ? targetColor : eatenColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'Meals Logged (${foodLogs.length})',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (foodLogs.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(14.0),
            child: Center(
              child: Text(
                'No food logged for this date.',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          GlassCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: [
                  for (var i = 0; i < foodLogs.length; i++) ...[
                    _buildFoodLogRow(foodLogs[i], eatenColor),
                    if (i < foodLogs.length - 1)
                      const HairlineDivider(indent: 16, endIndent: 16),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: 18),

        Text(
          'Workouts Logged (${actLogs.length})',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (actLogs.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(14.0),
            child: Center(
              child: Text(
                'No workouts logged for this date.',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          GlassCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: [
                  for (var i = 0; i < actLogs.length; i++) ...[
                    _buildWorkoutLogRow(actLogs[i], burnedColor),
                    if (i < actLogs.length - 1)
                      const HairlineDivider(indent: 16, endIndent: 16),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFoodLogRow(DailyLog log, Color eatenColor) {
    final slotLabel = log.slot?.label ?? 'Meal';
    return Dismissible(
      key: ValueKey('summary_food_${log.id ?? log.hashCode}'),
      direction: DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: const MatteSwipeDeleteBackground(),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        onDeleteLog(log);
      },
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: eatenColor.withValues(alpha: 0.14),
          child: Icon(
            Icons.restaurant_rounded,
            color: eatenColor,
            size: 18,
          ),
        ),
        title: Text(
          log.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$slotLabel • ${log.quantityOrDuration > 1 ? '${log.quantityOrDuration.toStringAsFixed(1)}x • ' : ''}${log.calories.toStringAsFixed(0)} kcal',
          style: const TextStyle(
            fontSize: 11.5,
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
        trailing: Text(
          '+${log.calories.toStringAsFixed(0)} kcal',
          style: TextStyle(
            color: eatenColor,
            fontWeight: FontWeight.bold,
            fontFeatures: AppColors.tabularFigures,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }

  Widget _buildWorkoutLogRow(DailyLog log, Color burnedColor) {
    final cleanName = log.name.replaceFirst(
      RegExp(r'^\[Day\s+\d+\]\s*'),
      '',
    );
    return Dismissible(
      key: ValueKey('summary_act_${log.id ?? log.hashCode}'),
      direction: DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: const MatteSwipeDeleteBackground(),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        onDeleteLog(log);
      },
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: burnedColor.withValues(alpha: 0.14),
          child: Icon(
            Icons.local_fire_department_rounded,
            color: burnedColor,
            size: 18,
          ),
        ),
        title: Text(
          cleanName,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${log.quantityOrDuration.toStringAsFixed(0)} mins • ${log.calories.toStringAsFixed(0)} kcal',
          style: const TextStyle(
            fontSize: 11.5,
            fontFeatures: AppColors.tabularFigures,
          ),
        ),
        trailing: Text(
          '-${log.calories.toStringAsFixed(0)} kcal',
          style: TextStyle(
            color: burnedColor,
            fontWeight: FontWeight.bold,
            fontFeatures: AppColors.tabularFigures,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}

/// 7-day horizontal strip centered on [selectedDate] (3 days before & after).
class HorizontalDateStrip extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  const HorizontalDateStrip({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final days = List.generate(7, (i) => selectedDate.add(Duration(days: i - 3)));

    return Row(
      children: days.map((d) {
        final isSelected = d.year == selectedDate.year &&
            d.month == selectedDate.month &&
            d.day == selectedDate.day;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: MattePressScale(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onDateSelected(d),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? primary : AppColors.surface(isDark),
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected
                        ? null
                        : Border.all(
                            color: AppColors.hairline(isDark),
                            width: 0.75,
                          ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('E').format(d).substring(0, 3),
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected
                              ? Colors.white
                              : colorScheme.onSurfaceVariant,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 14,
                          fontFeatures: AppColors.tabularFigures,
                          color: isSelected
                              ? Colors.white
                              : colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
