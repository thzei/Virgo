/// Role in Architecture: Presentation UI — Summary Day View Tab
///
/// What it does: Displays the 7-day horizontal date selector, daily calorie
/// balance card, and deletable meal & workout logs for the chosen calendar day.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        HorizontalDateStrip(
          selectedDate: selectedDate,
          onDateSelected: onDateSelected,
        ),
        const SizedBox(height: 16),

        Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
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
        ),
        const SizedBox(height: 16),

        Text(
          'Meals Logged (${foodLogs.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (foodLogs.isEmpty)
          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'No food logged for this date.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            ),
          )
        else
          ...foodLogs.map((log) {
            final slotLabel = log.slot?.label ?? 'Meal';
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: eatenColor.withValues(alpha: 0.16),
                  child: Icon(
                    Icons.restaurant_rounded,
                    color: eatenColor,
                    size: 18,
                  ),
                ),
                title: Text(
                  log.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '$slotLabel • ${log.quantityOrDuration > 1 ? '${log.quantityOrDuration.toStringAsFixed(1)}x • ' : ''}${log.calories.toStringAsFixed(0)} kcal',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  tooltip: 'Delete Log',
                  onPressed: () => onDeleteLog(log),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),

        Text(
          'Workouts Logged (${actLogs.length})',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (actLogs.isEmpty)
          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'No workouts logged for this date.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            ),
          )
        else
          ...actLogs.map((log) {
            final cleanName = log.name.replaceFirst(
              RegExp(r'^\[Day\s+\d+\]\s*'),
              '',
            );
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: burnedColor.withValues(alpha: 0.16),
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    color: burnedColor,
                    size: 18,
                  ),
                ),
                title: Text(
                  cleanName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${log.quantityOrDuration.toStringAsFixed(0)} mins • ~${log.calories.toStringAsFixed(0)} kcal burned',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  tooltip: 'Delete Log',
                  onPressed: () => onDeleteLog(log),
                ),
              ),
            );
          }),
      ],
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
    final days = List.generate(7, (i) => selectedDate.add(Duration(days: i - 3)));

    return Row(
      children: days.map((d) {
        final isSelected = d.year == selectedDate.year &&
            d.month == selectedDate.month &&
            d.day == selectedDate.day;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onDateSelected(d),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.24,
                        ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('E').format(d).substring(0, 3),
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? colorScheme.onPrimary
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
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
