/// Role in Architecture: Presentation UI — Dashboard Today's Workout Plan Card
///
/// What it does: Renders today's PAL-adapted 30-Day Program state (Paused,
/// Completed & Locked, Scheduled Rest Check-In, or Active Routine exercises)
/// inside a single flat Layer-1 card.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../../workouts/providers/program_provider.dart';
import '../../workouts/workouts_screen.dart';

/// Flat Layer-1 card surfacing Today's Workout Plan on the Dashboard.
class TodayWorkoutPlanCard extends ConsumerWidget {
  const TodayWorkoutPlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programState = ref.watch(workoutProgramProvider);
    final profile = ref.watch(userProfileProvider).value;
    final userGoal = profile?.goal ?? FitnessGoal.maintenance;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (programState.programDays.isEmpty) {
      return const SizedBox.shrink();
    }

    final routine = programState.todayRoutine;
    if (routine == null) return const SizedBox.shrink();

    final isCompletedToday = programState.isCompletedToday;
    final isPausedToday = programState.isPausedToday;
    final primary = AppColors.primary(isDark);
    final emeraldColor = AppColors.target(isDark);
    final durationColor = AppColors.carbs(isDark);

    // State 1: Active workout paused manually today (0 kcal, resumes tomorrow).
    if (isPausedToday) {
      final pausedDay = programState.currentDay;
      return GlassCard(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _PlanStatusBadge(
                  text: '⏸ RESTING TODAY • DAY $pausedDay PAUSED',
                  color: durationColor,
                ),
                _PlanStatusBadge(
                  text: programState.palBadgeLabel,
                  color: primary,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              "Today's Workout Plan",
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Resting Today • Day $pausedDay Paused',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Taking a recovery day (0 kcal). Day $pausedDay will be ready tomorrow!',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: MattePressScale(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text(
                        'Resume Workout',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () async {
                        await ref
                            .read(workoutProgramProvider.notifier)
                            .resumeWorkoutToday();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Resumed Day $pausedDay workout!'),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                MattePressScale(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text(
                      'Schedule',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: () =>
                        showThirtyDayScheduleSheet(context, userGoal, ref),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // State 2: Today's routine or rest day already completed & locked.
    if (isCompletedToday) {
      final completedDayNum = programState.completedTodayDayNumber;
      final completedRoutine = programState.completedTodayRoutine;
      final routineLogsBurn = ref
          .watch(dailyLogProvider)
          .logs
          .where(
            (l) => l.isActivity && l.mealSlot == 'Day $completedDayNum Routine',
          )
          .fold<double>(0.0, (sum, l) => sum + l.calories);
      final burnedKcal = completedRoutine?.isRestDay == true
          ? 0
          : (routineLogsBurn > 0
              ? routineLogsBurn.round()
              : (completedRoutine?.estimatedTotalCalories.round() ?? 0));
      final nextDayNum = (completedDayNum + 1).clamp(1, 30);

      return GlassCard(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _PlanStatusBadge(
                  text: '✓ DAY $completedDayNum COMPLETED TODAY',
                  color: emeraldColor,
                ),
                _PlanStatusBadge(
                  text: programState.palBadgeLabel,
                  color: primary,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              "Today's Workout Plan",
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "Great work! Today's workout is complete.",
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              completedRoutine?.isRestDay == true
                  ? 'Checked in Day $completedDayNum • Scheduled Recovery & Mobility (0 kcal). Day $nextDayNum unlocks tomorrow.'
                  : 'Finished Day $completedDayNum (~$burnedKcal kcal burned). Day $nextDayNum unlocks tomorrow.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: MattePressScale(
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.calendar_month_rounded, size: 16),
                      label: const Text(
                        'View 30-Day Schedule',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () =>
                          showThirtyDayScheduleSheet(context, userGoal, ref),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                MattePressScale(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.undo_rounded, size: 16),
                    label: const Text(
                      'Undo',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: () async {
                      await ref
                          .read(workoutProgramProvider.notifier)
                          .undoToday();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Today's program routine undone."),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // State 3: Pending scheduled Rest Day or Active Day ready to start.
    final previewText = routine.isRestDay
        ? routine.tips
        : routine.exercises
            .take(3)
            .map((e) => e.name)
            .join(' • ');

    return GlassCard(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.well(isDark),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'DAY ${routine.dayNumber} OF 30',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              _PlanStatusBadge(
                text: programState.palBadgeLabel,
                color: primary,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Workout Plan",
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      routine.isRestDay
                          ? 'Day ${routine.dayNumber} • Scheduled Recovery & Mobility (0 kcal)'
                          : 'Day ${routine.dayNumber} • ${routine.title}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (previewText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        previewText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (!routine.isRestDay) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${routine.exercises.length} exercises • ~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal • ~${routine.estimatedDurationMinutes.toStringAsFixed(0)} mins',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontFeatures: AppColors.tabularFigures,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!routine.isRestDay) ...[
                const SizedBox(width: 12),
                MattePressScale(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () =>
                        showProgramRoutineChecklistSheet(context, routine),
                    child: const Text(
                      'Start',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (routine.isRestDay) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: MattePressScale(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(
                    Icons.self_improvement_rounded,
                    size: 16,
                  ),
                  label: const Text('✓ Check In Rest Day'),
                  onPressed: () async {
                    final ok = await ref
                        .read(workoutProgramProvider.notifier)
                        .checkInScheduledRestDay();
                    if (context.mounted && ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Checked in Day ${routine.dayNumber} Scheduled Rest Day (0 kcal)!',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanStatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  final FontWeight fontWeight;

  const _PlanStatusBadge({
    required this.text,
    required this.color,
    this.fontWeight = FontWeight.bold,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: fontWeight,
          color: color,
        ),
      ),
    );
  }
}
