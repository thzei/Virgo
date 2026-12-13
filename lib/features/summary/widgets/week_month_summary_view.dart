/// Role in Architecture: Presentation UI — Summary Week & Month View Tabs
///
/// What it does: Renders the Week tab (chart + macros + weight) and Month tab
/// (interactive monthly activity calendar grid + totals + weight tracker).
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/info_bubble_button.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../settings/models/user_profile.dart';
import '../models/weight_log.dart';
import 'macro_adherence_card.dart';
import 'weekly_calorie_chart_card.dart';
import 'weight_tracking_card.dart';

/// Week perspective stacking the 7-day calorie chart, macro balance, & weight.
class WeekSummaryView extends StatelessWidget {
  final List<DailySummary> weeklySummaries;
  final MacroSummary macroSummary;
  final List<WeightLog> weightLogs;
  final double targetCalories;
  final double workoutMinutes;
  final FitnessGoal goal;
  final UserProfile? profile;
  final VoidCallback onLogWeightPressed;
  final Future<void> Function(int id) onDeleteWeight;

  const WeekSummaryView({
    super.key,
    required this.weeklySummaries,
    required this.macroSummary,
    required this.weightLogs,
    required this.targetCalories,
    required this.workoutMinutes,
    required this.goal,
    required this.profile,
    required this.onLogWeightPressed,
    required this.onDeleteWeight,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        WeeklyCalorieCard(
          summaries: weeklySummaries,
          dailyTarget: targetCalories,
          workoutMinutes: workoutMinutes,
        ),
        const SizedBox(height: 16),
        MacroAdherenceCard(
          macroSummary: macroSummary,
          goal: goal,
        ),
        const SizedBox(height: 16),
        WeightTrackingCard(
          weightLogs: weightLogs,
          profile: profile,
          onLogWeightPressed: onLogWeightPressed,
          onDeleteWeight: onDeleteWeight,
        ),
      ],
    );
  }
}

/// Month perspective displaying a tappable activity grid, totals, and weight.
class MonthSummaryView extends StatelessWidget {
  final DateTime selectedMonth;
  final List<DailySummary> monthSummaries;
  final List<WeightLog> weightLogs;
  final UserProfile? profile;
  final ValueChanged<DateTime> onDayTapped;
  final VoidCallback onLogWeightPressed;
  final Future<void> Function(int id) onDeleteWeight;

  const MonthSummaryView({
    super.key,
    required this.selectedMonth,
    required this.monthSummaries,
    required this.weightLogs,
    required this.profile,
    required this.onDayTapped,
    required this.onLogWeightPressed,
    required this.onDeleteWeight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final eatenDotColor = AppColors.eaten(isDark);
    final burnedDotColor = AppColors.burned(isDark);

    double monthEaten = 0.0;
    double monthBurned = 0.0;
    int activeDays = 0;
    int workoutDays = 0;

    final summaryMap = <int, DailySummary>{};
    for (final s in monthSummaries) {
      try {
        final d = DateTime.parse(s.date).day;
        summaryMap[d] = s;
        monthEaten += s.caloriesEaten;
        monthBurned += s.caloriesBurned;
        if (s.caloriesEaten > 0) activeDays++;
        if (s.caloriesBurned > 0) workoutDays++;
      } catch (_) {}
    }

    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(selectedMonth.year, selectedMonth.month, 1).weekday;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Monthly Activity Grid',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const InfoBubbleButton(
                        title: 'Monthly Activity Grid',
                        message:
                            'Dots mark days with logged meals or workouts. Tap any day to inspect or manage its records.',
                      ),
                    ],
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(selectedMonth),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  WeekdayHeader(label: 'M'),
                  WeekdayHeader(label: 'T'),
                  WeekdayHeader(label: 'W'),
                  WeekdayHeader(label: 'T'),
                  WeekdayHeader(label: 'F'),
                  WeekdayHeader(label: 'S'),
                  WeekdayHeader(label: 'S'),
                ],
              ),
              const SizedBox(height: 8),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 1.0,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                ),
                itemCount: (firstWeekday - 1) + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < firstWeekday - 1) {
                    return const SizedBox();
                  }
                  final dayNum = index - (firstWeekday - 1) + 1;
                  final dayDate = DateTime(
                    selectedMonth.year,
                    selectedMonth.month,
                    dayNum,
                  );
                  final now = DateTime.now();
                  final isToday = now.year == dayDate.year &&
                      now.month == dayDate.month &&
                      now.day == dayDate.day;

                  final summary = summaryMap[dayNum];
                  final hasFood = (summary?.caloriesEaten ?? 0) > 0;
                  final hasWorkout = (summary?.caloriesBurned ?? 0) > 0;
                  final cellRadius = BorderRadius.circular(10);

                  return MattePressScale(
                    child: InkWell(
                      borderRadius: cellRadius,
                      onTap: () => onDayTapped(dayDate),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isToday
                              ? colorScheme.primary.withValues(alpha: 0.14)
                              : AppColors.well(isDark),
                          borderRadius: cellRadius,
                          border: isToday
                              ? Border.all(
                                  color: colorScheme.primary
                                      .withValues(alpha: 0.45),
                                  width: 0.75,
                                )
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 11,
                                fontFeatures: AppColors.tabularFigures,
                                color: isToday ? colorScheme.primary : null,
                                fontWeight: isToday
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasFood)
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: eatenDotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasFood && hasWorkout)
                                  const SizedBox(width: 2),
                                if (hasWorkout)
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: burnedDotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChartLegend(
                    color: eatenDotColor,
                    label: 'Nutrition Logged',
                  ),
                  const SizedBox(width: 16),
                  ChartLegend(
                    color: burnedDotColor,
                    label: 'Workout Burned',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        GlassCard(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Monthly Totals',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatItem(
                      label: 'Consumed',
                      value: '${monthEaten.toStringAsFixed(0)} kcal',
                      color: AppColors.eaten(isDark),
                    ),
                  ),
                  Expanded(
                    child: StatItem(
                      label: 'Burned',
                      value: '${monthBurned.toStringAsFixed(0)} kcal',
                      color: AppColors.burned(isDark),
                    ),
                  ),
                  Expanded(
                    child: StatItem(
                      label: 'Active Days',
                      value: '$activeDays days',
                      color: AppColors.target(isDark),
                    ),
                  ),
                  Expanded(
                    child: StatItem(
                      label: 'Workouts',
                      value: '$workoutDays days',
                      color: AppColors.burned(isDark),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        WeightTrackingCard(
          weightLogs: weightLogs,
          profile: profile,
          onLogWeightPressed: onLogWeightPressed,
          onDeleteWeight: onDeleteWeight,
        ),
      ],
    );
  }
}

/// Weekday column header letter (`M T W T F S S`) above the month grid.
class WeekdayHeader extends StatelessWidget {
  final String label;

  const WeekdayHeader({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }
}
