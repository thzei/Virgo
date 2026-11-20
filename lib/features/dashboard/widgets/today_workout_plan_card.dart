/// Role in Architecture: Presentation UI — Dashboard Today's Workout Plan Card
///
/// What it does: Renders today's PAL-adapted 30-Day Program state (Paused,
/// Completed & Locked, Scheduled Rest Check-In, or Active Routine exercises).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../../workouts/providers/program_provider.dart';
import '../../workouts/workouts_screen.dart';

/// Liquid Glass card surfacing Today's Workout Plan on the Dashboard.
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
    final isCompleted = programState.isCurrentDayCompleted || isCompletedToday;
    final emeraldColor = AppColors.target(isDark);
    final burnColor = AppColors.burned(isDark);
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
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.self_improvement_rounded,
                  size: 18,
                  color: durationColor,
                ),
                const SizedBox(width: 6),
                Text(
                  "Today's Workout Plan",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                            content: Text('Resumed Day $pausedDay workout!'),
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: const Text(
                    'View 30-Day Schedule',
                    style: TextStyle(fontSize: 12),
                  ),
                  onPressed: () =>
                      showThirtyDayScheduleSheet(context, userGoal, ref),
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
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.fitness_center_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  "Today's Workout Plan",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              "Great work! Today's workout is complete.",
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              completedRoutine?.isRestDay == true
                  ? 'You checked in Day $completedDayNum • Scheduled Recovery & Mobility (0 kcal). Rest up — Day $nextDayNum unlocks tomorrow.'
                  : 'You finished Day $completedDayNum (~$burnedKcal kcal burned). Rest up — Day $nextDayNum unlocks tomorrow.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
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
                const SizedBox(width: 8),
                OutlinedButton.icon(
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
              ],
            ),
          ],
        ),
      );
    }

    // State 3: Pending scheduled Rest Day or Active Day ready to start.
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
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'DAY ${routine.dayNumber} OF 30',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              _PlanStatusBadge(
                text: programState.palBadgeLabel,
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.fitness_center,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                "Today's Workout Plan",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: isCompleted
                    ? emeraldColor.withValues(alpha: 0.16)
                    : colorScheme.primaryContainer,
                child: Icon(
                  routine.isRestDay
                      ? Icons.self_improvement_rounded
                      : (isCompleted
                          ? Icons.check_circle
                          : Icons.fitness_center),
                  color: isCompleted ? emeraldColor : colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.isRestDay
                          ? 'Day ${routine.dayNumber} • Scheduled Recovery & Mobility (0 kcal)'
                          : 'Day ${routine.dayNumber} • ${routine.title}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (routine.isRestDay)
            Text(
              routine.tips,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            )
          else ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: routine.exercises.take(3).map((ex) {
                return Chip(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  label: Text(
                    '${ex.name} (${ex.summaryLabel})',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              }).toList(),
            ),
            if (routine.exercises.length > 3)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+${routine.exercises.length - 3} more exercises',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.outline,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 14,
                  color: burnColor,
                ),
                const SizedBox(width: 4),
                Text(
                  '~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: burnColor,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: durationColor,
                ),
                const SizedBox(width: 4),
                Text(
                  '~${routine.estimatedDurationMinutes.toStringAsFixed(0)} mins',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: durationColor,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Row(
              children: [
                Expanded(
                  child: routine.isRestDay
                      ? FilledButton.icon(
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
                        )
                      : FilledButton.icon(
                          icon: const Icon(Icons.play_arrow, size: 16),
                          label: const Text('Start'),
                          onPressed: () =>
                              showProgramRoutineChecklistSheet(context, routine),
                        ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LogActivityScreen(),
                      ),
                    );
                  },
                  child: const Text('Log Exercise'),
                ),
              ],
            ),
          ),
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
