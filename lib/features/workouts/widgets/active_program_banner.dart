/// Role in Architecture: Presentation UI — Active 30-Day Program Banner
///
/// What it does: Displays the hero 30-Day Program progress card on Workouts,
/// showing the PAL adaptation pill, today's active/rest/paused/completed state.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';
import '../providers/program_provider.dart';

/// Top hero banner on [LogActivityScreen] summarizing the active 30-Day Program.
class ActiveProgramBanner extends ConsumerWidget {
  final WorkoutProgramState programState;
  final FitnessGoal userGoal;
  final VoidCallback onOpenCalendar;
  final VoidCallback onLogRoutine;

  const ActiveProgramBanner({
    super.key,
    required this.programState,
    required this.userGoal,
    required this.onOpenCalendar,
    required this.onLogRoutine,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final routine = programState.todayRoutine;
    final isCompletedToday = programState.isCompletedToday;
    final isPausedToday = programState.isPausedToday;
    final isCompleted =
        programState.isCurrentDayCompleted || isCompletedToday;
    final emeraldColor = AppColors.target(isDark);
    final durationColor = AppColors.carbs(isDark);

    String programTitle;
    switch (userGoal) {
      case FitnessGoal.weightGain:
        programTitle = '30-Day Muscle Hypertrophy';
        break;
      case FitnessGoal.weightLoss:
        programTitle = '30-Day Aerobic Engine & VO2 Max';
        break;
      case FitnessGoal.maintenance:
        programTitle = '30-Day Functional Bodyweight & Sports';
        break;
    }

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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isCompletedToday
                          ? emeraldColor
                          : (isPausedToday
                              ? durationColor
                              : colorScheme.primary))
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isCompletedToday
                      ? '✓ DAY ${programState.completedTodayDayNumber} COMPLETED TODAY'
                      : (isPausedToday
                          ? '⏸ RESTING TODAY • DAY ${programState.currentDay} PAUSED'
                          : 'ACTIVE 30-DAY PROGRAM'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isCompletedToday
                        ? emeraldColor
                        : (isPausedToday
                            ? durationColor
                            : colorScheme.primary),
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: const Text(
                  'View 30-Day Calendar',
                  style: TextStyle(fontSize: 12),
                ),
                onPressed: onOpenCalendar,
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            programTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              programState.palBadgeLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Day ${programState.currentDay} of 30',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Flexible(
                child: Text(
                  '${(programState.completionPercentage * 100).toStringAsFixed(0)}% Completed (${programState.completedDays.length}/30)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: programState.completionPercentage,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),

          if (isPausedToday) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: durationColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resting Today • Day ${programState.currentDay} Paused',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Taking a recovery day (0 kcal). Day ${programState.currentDay} will be ready tomorrow!',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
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
                                  content: Text(
                                    'Resumed Day ${programState.currentDay} workout!',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 16,
                        ),
                        label: const Text(
                          'Schedule',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: onOpenCalendar,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (isCompletedToday) ...[
            Builder(
              builder: (context) {
                final completedDayNum = programState.completedTodayDayNumber;
                final completedRoutine = programState.completedTodayRoutine;
                final routineLogsBurn = ref
                    .watch(dailyLogProvider)
                    .logs
                    .where(
                      (l) =>
                          l.isActivity &&
                          l.mealSlot == 'Day $completedDayNum Routine',
                    )
                    .fold<double>(0.0, (sum, l) => sum + l.calories);
                final burnedKcal = completedRoutine?.isRestDay == true
                    ? 0
                    : (routineLogsBurn > 0
                        ? routineLogsBurn.round()
                        : (completedRoutine?.estimatedTotalCalories.round() ??
                            0));
                final nextDayNum = (completedDayNum + 1).clamp(1, 30);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: emeraldColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Great work! Today's workout is complete.",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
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
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              icon: const Icon(
                                Icons.calendar_month_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'View 30-Day Schedule',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: onOpenCalendar,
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
                                    content: Text(
                                      "Today's program routine undone.",
                                    ),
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
              },
            ),
          ] else if (routine != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.31,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isCompleted
                            ? emeraldColor.withValues(alpha: 0.18)
                            : colorScheme.primaryContainer,
                        child: Icon(
                          routine.isRestDay
                              ? Icons.self_improvement_rounded
                              : (isCompleted ? Icons.check : Icons.play_arrow),
                          color:
                              isCompleted ? emeraldColor : colorScheme.primary,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              routine.isRestDay
                                  ? '0 extra workout kcal • Recovery & mobility'
                                  : '${routine.exercises.length} exercises • ~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!routine.isRestDay)
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: isCompleted ? null : onLogRoutine,
                          child: Text(
                            isCompleted ? 'Done' : 'Start',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  if (routine.isRestDay) ...[
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      icon: const Icon(
                        Icons.self_improvement_rounded,
                        size: 16,
                      ),
                      label: const Text(
                        '✓ Check In Rest Day',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: isCompleted
                          ? null
                          : () async {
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
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
