/// Role in Architecture: Presentation UI — 30-Day Program Schedule Calendar
///
/// What it does: Displays all 30 PAL-adapted workout and rest days, per-day
/// exercise previews, rest-day pause/resume controls, and undo/reset actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../settings/models/user_profile.dart';
import '../models/workout_program.dart';
import '../providers/program_provider.dart';
import 'workout_ui_helpers.dart';

/// Opens the scrollable 30-Day Program Schedule bottom sheet.
void showThirtyDayScheduleSheet(
  BuildContext context,
  FitnessGoal userGoal,
  WidgetRef ref,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return _ThirtyDayCalendarSheet(
        userGoal: userGoal,
        onDayTapped: (day, isCurrent, isCompleted) {
          _showProgramDayDetailSheet(context, ref, day, isCurrent, isCompleted);
        },
      );
    },
  );
}

void _showProgramDayDetailSheet(
  BuildContext context,
  WidgetRef ref,
  WorkoutProgramDay day,
  bool isCurrentDay,
  bool isCompleted,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return Consumer(
        builder: (ctx, ref, _) {
          final theme = Theme.of(ctx);
          final colorScheme = theme.colorScheme;
          final programState = ref.watch(workoutProgramProvider);
          final liveIsCompleted =
              programState.completedDays.contains(day.dayNumber);
          final liveIsCurrent = day.dayNumber == programState.currentDay;

          return MatteFrostedSheet(
            maxHeightFraction: 0.85,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'DAY ${day.dayNumber}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          day.focus.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    day.isRestDay
                        ? 'Day ${day.dayNumber} • Scheduled Recovery & Mobility (0 kcal)'
                        : day.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.tips,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Divider(height: 24),
                  if (day.isRestDay)
                    const Text(
                      'Scheduled Rest Day (0 kcal): Focus on hydration, gentle mobility, and recovery.',
                    )
                  else ...[
                    const Text(
                      'Prescribed Exercises:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...day.exercises.map((ex) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Icon(
                              iconForWorkoutCategory(ex.category),
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ex.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              ex.summaryLabel,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 20),
                  if (!programState.isCompletedToday)
                    Row(
                      children: [
                        if (!liveIsCurrent)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                ref
                                    .read(workoutProgramProvider.notifier)
                                    .setCurrentDay(day.dayNumber);
                                Navigator.of(ctx).pop();
                              },
                              child: const Text('Set as Active Day'),
                            ),
                          ),
                        if (!liveIsCurrent) const SizedBox(width: 12),
                        Expanded(
                          child: day.isRestDay &&
                                  liveIsCurrent &&
                                  !liveIsCompleted
                              ? FilledButton.icon(
                                  icon: const Icon(
                                    Icons.self_improvement_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('✓ Check In Rest Day'),
                                  onPressed: () async {
                                    await ref
                                        .read(workoutProgramProvider.notifier)
                                        .checkInScheduledRestDay();
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                    }
                                  },
                                )
                              : FilledButton(
                                  onPressed: () {
                                    if (liveIsCompleted) {
                                      ref
                                          .read(
                                            workoutProgramProvider.notifier,
                                          )
                                          .uncompleteDay(day.dayNumber);
                                    } else {
                                      ref
                                          .read(
                                            workoutProgramProvider.notifier,
                                          )
                                          .completeDay(
                                            day.dayNumber,
                                            advanceIfCurrent: liveIsCurrent,
                                          );
                                    }
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(
                                    liveIsCompleted
                                        ? 'Mark Incomplete'
                                        : 'Mark Completed',
                                  ),
                                ),
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.31),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Routine locked for today — Day ${programState.currentDay} unlocks tomorrow.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _ThirtyDayCalendarSheet extends ConsumerWidget {
  final FitnessGoal userGoal;
  final void Function(WorkoutProgramDay day, bool isCurrent, bool isCompleted)
      onDayTapped;

  const _ThirtyDayCalendarSheet({
    required this.userGoal,
    required this.onDayTapped,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
            final theme = Theme.of(context);
            final colorScheme = theme.colorScheme;
            final programState = ref.watch(workoutProgramProvider);

            return MatteFrostedSheet(
              maxHeightFraction: 0.88,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '30-Day Program Schedule',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        icon: const Icon(Icons.restart_alt, size: 16),
                        label: const Text(
                          'Reset / Undo',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: () => _showResetOrUndoDialog(context, ref),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            ),
            Text(
              programState.isCompletedToday
                  ? "Today's routine is completed and locked. Next program day unlocks tomorrow."
                  : 'Tap any day to preview prescribed exercises or take a recovery day.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.self_improvement_rounded, size: 18),
              label: Text(
                programState.isCompletedToday
                    ? 'Locked Until Tomorrow (Completed Today)'
                    : (programState.isPausedToday
                        ? "Resume Today's Workout (Paused)"
                        : (programState.todayRoutine?.isRestDay == true
                            ? '✓ Check In Rest Day'
                            : 'Take a Rest Day Today')),
              ),
              onPressed: programState.isCompletedToday
                  ? null
                  : () async {
                      if (programState.isPausedToday) {
                        await ref
                            .read(workoutProgramProvider.notifier)
                            .resumeWorkoutToday();
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Resumed Day ${programState.currentDay} workout!',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      final ok = await ref
                          .read(workoutProgramProvider.notifier)
                          .takeRestDayToday();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        if (ok) {
                          final isScheduledRest =
                              programState.todayRoutine?.isRestDay == true;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isScheduledRest
                                    ? 'Checked in Scheduled Rest Day (0 kcal)!'
                                    : 'Day ${programState.currentDay} paused for recovery (0 kcal) — ready tomorrow!',
                              ),
                            ),
                          );
                        }
                      }
                    },
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: programState.programDays.length,
                itemBuilder: (context, index) {
                  final d = programState.programDays[index];
                  final dayCompleted =
                      programState.completedDays.contains(d.dayNumber);
                  final isCurrent = d.dayNumber == programState.currentDay;
                  final isActiveToday =
                      isCurrent && !programState.isCompletedToday;
                  final isTomorrowLocked =
                      isCurrent && programState.isCompletedToday;

                  return MattePressScale(
                    child: GlassCard(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: EdgeInsets.zero,
                      borderRadius: BorderRadius.circular(14),
                      borderColor: isActiveToday ? colorScheme.primary : null,
                      child: ListTile(
                        onTap: () {
                          Navigator.of(context).pop();
                          onDayTapped(d, isCurrent, dayCompleted);
                        },
                        leading: CircleAvatar(
                          backgroundColor: dayCompleted
                              ? const Color(0xFF34D399).withValues(alpha: 0.20)
                              : (isActiveToday
                                  ? colorScheme.primaryContainer
                                  : colorScheme.surfaceContainerHighest),
                          child: dayCompleted
                              ? const Icon(
                                  Icons.check,
                                  color: Color(0xFF059669),
                                  size: 20,
                                )
                              : Text(
                                  '${d.dayNumber}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: AppColors.tabularFigures,
                                    color: isActiveToday
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                        ),
                        title: Text(
                          d.isRestDay
                              ? 'Day ${d.dayNumber} • Scheduled Recovery & Mobility'
                              : 'Day ${d.dayNumber} • ${d.title}',
                          style: TextStyle(
                            fontWeight: isActiveToday
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          d.isRestDay
                              ? 'Scheduled Recovery & Mobility (0 kcal)'
                              : '${d.exercises.length} exercises • ~${d.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: AppColors.tabularFigures,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: isActiveToday
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              )
                            : (isTomorrowLocked
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 10,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'TOMORROW',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 12,
                                  )),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

  void _showResetOrUndoDialog(BuildContext context, WidgetRef ref) {
    showMatteDialog<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Reset or Undo Program',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose an action:\n\n'
              '• Undo Today: Unmarks today\'s routine and deletes today\'s program workout log so you can re-log.\n\n'
              '• Reset to Day 1: Restarts the entire 30-day program from Day 1.',
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await ref.read(workoutProgramProvider.notifier).undoToday();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Today's program routine undone."),
                        ),
                      );
                    }
                  },
                  child: const Text('Undo Today'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await ref
                        .read(workoutProgramProvider.notifier)
                        .resetProgram();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Program reset back to Day 1.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Reset to Day 1'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
