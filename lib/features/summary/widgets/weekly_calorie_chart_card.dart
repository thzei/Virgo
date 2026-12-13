/// Role in Architecture: Presentation UI — Summary Weekly Calorie Chart Card
///
/// What it does: Displays the 7-day calorie Eaten vs. Burned bar chart, chart
/// legend, and shared [StatItem] metric summary widgets.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/info_bubble_button.dart';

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
            fontFeatures: AppColors.tabularFigures,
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

/// Weekly 7-day calorie balance card with animated bars and tap/drag scrubbing.
class WeeklyCalorieCard extends StatefulWidget {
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
  State<WeeklyCalorieCard> createState() => _WeeklyCalorieCardState();
}

class _WeeklyCalorieCardState extends State<WeeklyCalorieCard> {
  int? _selectedIndex;

  void _updateScrubIndex(double localX, double width) {
    if (widget.summaries.isEmpty || width <= 0) return;
    final nextIdx = ((localX / width) * widget.summaries.length)
        .floor()
        .clamp(0, widget.summaries.length - 1);
    if (nextIdx != _selectedIndex) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = nextIdx);
    }
  }

  String _formatScrubDate(String rawDate) {
    try {
      final parsed = DateTime.parse(rawDate);
      return DateFormat('EEE, d MMM').format(parsed);
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final summaries = widget.summaries;
    final dailyTarget = widget.dailyTarget;
    final workoutMinutes = widget.workoutMinutes;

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
    final activeIdx =
        (_selectedIndex != null && _selectedIndex! < summaries.length)
            ? _selectedIndex
            : null;
    final scrubbedSummary = activeIdx != null ? summaries[activeIdx] : null;

    return GlassCard(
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
                  Icon(Icons.bar_chart, color: AppColors.target(isDark)),
                  const SizedBox(width: 8),
                  Text(
                    '7-Day Calorie Balance',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const InfoBubbleButton(
                    title: '7-Day Calorie Balance',
                    message:
                        'Compares daily net intake (Consumed − Burned) against your calorie target. Tap or drag across bars to inspect a day.',
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.target(isDark).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Target: ${dailyTarget.toStringAsFixed(0)} kcal',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppColors.tabularFigures,
                    color: AppColors.target(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              ChartLegend(
                color: AppColors.target(isDark),
                label: 'Eaten (Target)',
              ),
              const SizedBox(width: 12),
              ChartLegend(
                color: AppColors.eaten(isDark),
                label: 'Eaten (Surplus)',
              ),
              const SizedBox(width: 12),
              ChartLegend(
                color: AppColors.burned(isDark),
                label: 'Burned',
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Interactive scrubbed-day tooltip pill
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            child: scrubbedSummary == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey<String>(scrubbedSummary.date),
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.well(isDark),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.hairline(isDark),
                          width: 0.75,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _formatScrubDate(scrubbedSummary.date),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'In ${scrubbedSummary.caloriesEaten.toStringAsFixed(0)} • Out ${scrubbedSummary.caloriesBurned.toStringAsFixed(0)} • Net ${scrubbedSummary.netCalories.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppColors.tabularFigures,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => setState(() => _selectedIndex = null),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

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
                : LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) => _updateScrubIndex(
                        details.localPosition.dx,
                        constraints.maxWidth,
                      ),
                      onHorizontalDragStart: (details) => _updateScrubIndex(
                        details.localPosition.dx,
                        constraints.maxWidth,
                      ),
                      onHorizontalDragUpdate: (details) => _updateScrubIndex(
                        details.localPosition.dx,
                        constraints.maxWidth,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(summaries.length, (i) {
                          final s = summaries[i];
                          final isToday = s.date == todayStr;
                          return Expanded(
                            child: CalorieBarColumn(
                              summary: s,
                              targetCalories: dailyTarget,
                              maxCalorie: maxCalorie,
                              isToday: isToday,
                              isSelected: activeIdx == i,
                            ),
                          );
                        }),
                      ),
                    ),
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
                      ? AppColors.target(isDark)
                      : AppColors.eaten(isDark),
                ),
              ),
              Expanded(
                child: StatItem(
                  label: 'Workout Burn',
                  value: '${totalBurned.toStringAsFixed(0)} kcal',
                  color: AppColors.burned(isDark),
                ),
              ),
              if (workoutMinutes > 0)
                Expanded(
                  child: StatItem(
                    label: 'Active Mins',
                    value: '${workoutMinutes.toStringAsFixed(0)}m',
                    color: AppColors.carbs(isDark),
                  ),
                )
              else
                Expanded(
                  child: StatItem(
                    label: 'Total Eaten',
                    value: '${totalEaten.toStringAsFixed(0)} kcal',
                    color: AppColors.eaten(isDark),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Single day column inside the 7-day bar chart displaying animated eaten & burned bars.
class CalorieBarColumn extends StatelessWidget {
  final DailySummary summary;
  final double targetCalories;
  final double maxCalorie;
  final bool isToday;
  final bool isSelected;

  const CalorieBarColumn({
    super.key,
    required this.summary,
    required this.targetCalories,
    required this.maxCalorie,
    required this.isToday,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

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
        ? (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.08))
        : (isSurplus ? AppColors.eaten(isDark) : AppColors.target(isDark));

    final burned = summary.caloriesBurned;
    final burnedFraction =
        maxCalorie > 0 ? (burned / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final burnedBarHeight =
        math.max(burnedFraction * barMaxHeight, burned > 0 ? 8.0 : 4.0);
    final burnedColor = burned <= 0
        ? (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.08))
        : AppColors.burned(isDark);

    final highlighted = isSelected || isToday;
    final radius = BorderRadius.circular(10);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: highlighted
          ? BoxDecoration(
              color: isSelected
                  ? AppColors.well(isDark)
                  : colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: radius,
              border: isSelected
                  ? Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.35),
                      width: 0.75,
                    )
                  : null,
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
                fontWeight: highlighted ? FontWeight.bold : FontWeight.w600,
                fontFeatures: AppColors.tabularFigures,
                color: highlighted ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: barMaxHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: eatenBarHeight),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (context, h, _) => Container(
                      width: 7,
                      height: h,
                      decoration: BoxDecoration(
                        color: eatenColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: burnedBarHeight),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (context, h, _) => Container(
                      width: 7,
                      height: h,
                      decoration: BoxDecoration(
                        color: burnedColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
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
                fontWeight: highlighted ? FontWeight.bold : FontWeight.w500,
                color: highlighted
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
