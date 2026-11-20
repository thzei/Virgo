/// Role in Architecture: Presentation UI — Summary Weekly Calorie Chart Card
///
/// What it does: Displays the 7-day calorie Eaten vs. Burned bar chart, chart
/// legend, and shared [StatItem] metric summary widgets.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';

/// Vertical label + bold value stat column reused across Summary cards.
class StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const StatItem({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Color dot + label pair used in Weekly and Monthly chart legends.
class ChartLegend extends StatelessWidget {
  final Color color;
  final String label;

  const ChartLegend({super.key, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

/// Weekly 7-day calorie balance card showing Eaten vs. Burned bars and averages.
class WeeklyCalorieCard extends StatelessWidget {
  final List<DailySummary> summaries;
  final double dailyTarget;
  final double workoutMinutes;

  const WeeklyCalorieCard({
    super.key,
    required this.summaries,
    required this.dailyTarget,
    this.workoutMinutes = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    double totalEaten = 0.0;
    double totalBurned = 0.0;
    for (final s in summaries) {
      totalEaten += s.caloriesEaten;
      totalBurned += s.caloriesBurned;
    }
    final avgNet = summaries.isNotEmpty
        ? (totalEaten - totalBurned) / summaries.length
        : 0.0;

    double maxCalorie = dailyTarget > 0 ? dailyTarget : 1500.0;
    for (final s in summaries) {
      if (s.caloriesEaten > maxCalorie) maxCalorie = s.caloriesEaten;
      if (s.caloriesBurned > maxCalorie) maxCalorie = s.caloriesBurned;
    }
    maxCalorie = maxCalorie * 1.15;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bar_chart, color: Color(0xFF4ADE80)),
                    const SizedBox(width: 8),
                    Text(
                      '7-Day Calorie Balance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4ADE80).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Target: ${dailyTarget.toStringAsFixed(0)} kcal',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Net intake (Consumed − Burned) vs Target',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),

            const Row(
              children: [
                ChartLegend(
                  color: Color(0xFF34D399),
                  label: 'Eaten (Target)',
                ),
                SizedBox(width: 12),
                ChartLegend(
                  color: Color(0xFFF59E0B),
                  label: 'Eaten (Surplus)',
                ),
                SizedBox(width: 12),
                ChartLegend(
                  color: Color(0xFFFF5A5F),
                  label: 'Burned',
                ),
              ],
            ),
            const SizedBox(height: 14),

            SizedBox(
              height: 170,
              child: summaries.isEmpty
                  ? Center(
                      child: Text(
                        'No activity logged in the last 7 days',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: summaries.map((s) {
                        final isToday = s.date == todayStr;
                        return Expanded(
                          child: CalorieBarColumn(
                            summary: s,
                            targetCalories: dailyTarget,
                            maxCalorie: maxCalorie,
                            isToday: isToday,
                          ),
                        );
                      }).toList(growable: false),
                    ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: StatItem(
                    label: 'Avg Net Intake',
                    value: '${avgNet.toStringAsFixed(0)} kcal',
                    color: avgNet <= dailyTarget
                        ? const Color(0xFF34D399)
                        : const Color(0xFFF59E0B),
                  ),
                ),
                Expanded(
                  child: StatItem(
                    label: 'Workout Burn',
                    value: '${totalBurned.toStringAsFixed(0)} kcal',
                    color: const Color(0xFFFF5A5F),
                  ),
                ),
                if (workoutMinutes > 0)
                  Expanded(
                    child: StatItem(
                      label: 'Active Mins',
                      value: '${workoutMinutes.toStringAsFixed(0)}m',
                      color: const Color(0xFFFBBF24),
                    ),
                  )
                else
                  Expanded(
                    child: StatItem(
                      label: 'Total Eaten',
                      value: '${totalEaten.toStringAsFixed(0)} kcal',
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Single day column inside the 7-day bar chart displaying eaten & burned bars.
class CalorieBarColumn extends StatelessWidget {
  final DailySummary summary;
  final double targetCalories;
  final double maxCalorie;
  final bool isToday;

  const CalorieBarColumn({
    super.key,
    required this.summary,
    required this.targetCalories,
    required this.maxCalorie,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    DateTime date;
    try {
      date = DateTime.parse(summary.date);
    } catch (_) {
      date = DateTime.now();
    }
    final dayLabel = DateFormat('E').format(date);

    const barMaxHeight = 100.0;

    final eaten = summary.caloriesEaten;
    final eatenFraction =
        maxCalorie > 0 ? (eaten / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final eatenBarHeight =
        math.max(eatenFraction * barMaxHeight, eaten > 0 ? 8.0 : 4.0);
    final isSurplus = targetCalories > 0 && eaten > targetCalories;
    final eatenColor = eaten <= 0
        ? colorScheme.surfaceContainerHighest
        : (isSurplus ? const Color(0xFFFB923C) : const Color(0xFF4ADE80));

    final burned = summary.caloriesBurned;
    final burnedFraction =
        maxCalorie > 0 ? (burned / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final burnedBarHeight =
        math.max(burnedFraction * barMaxHeight, burned > 0 ? 8.0 : 4.0);
    final burnedColor = burned <= 0
        ? colorScheme.surfaceContainerHighest
        : const Color(0xFFFF5A5F);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: isToday
          ? BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.31),
                width: 1.0,
              ),
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            summary.netCalories > 0
                ? summary.netCalories.toStringAsFixed(0)
                : (eaten > 0 ? eaten.toStringAsFixed(0) : '-'),
            style: TextStyle(
              fontSize: 9,
              fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
              color: isToday ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: barMaxHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 7,
                  height: eatenBarHeight,
                  decoration: BoxDecoration(
                    color: eatenColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 3),
                Container(
                  width: 7,
                  height: burnedBarHeight,
                  decoration: BoxDecoration(
                    color: burnedColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            dayLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
              color: isToday
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          if (isToday)
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
