import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../core/utils/recommendation_engine.dart';
import '../../models/daily_log.dart';
import '../../models/meal_slot.dart';
import '../../models/user_profile.dart';
import '../../models/workout_program.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/program_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../meal_planner/log_meal_screen.dart';
import '../settings/health_guide_screen.dart';
import '../settings/settings_screen.dart';
import '../workout_tracker/log_activity_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Virgo Tracker'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings & Backup',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('No profile found.'));
          }
          return _DashboardBody(profile: profile);
        },
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  final UserProfile profile;
  const _DashboardBody({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bmi = ref.watch(bmiProvider);
    final bmiCategory = ref.watch(bmiCategoryProvider);
    final bmr = ref.watch(bmrProvider);
    final tdee = ref.watch(tdeeProvider);
    final target = ref.watch(targetCaloriesProvider);
    final logState = ref.watch(dailyLogProvider);
    final remaining = ref.watch(remainingCaloriesProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final activities =
        logState.logs.where((l) => l.isActivity).toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(dailyLogProvider.notifier).loadTodayLogs();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (logState.error != null && logState.logs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Card(
                color: colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: colorScheme.onErrorContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Could not load today\'s logs',
                          style: TextStyle(color: colorScheme.onErrorContainer),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(dailyLogProvider.notifier).loadTodayLogs(),
                        child: const Text('RETRY'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 1. Daily Calorie Summary Ring
          _CalorieRingCard(
            target: target,
            consumed: logState.totalCaloriesConsumed,
            burned: logState.totalCaloriesBurned,
            remaining: remaining,
          ),
          const SizedBox(height: 16),

          // 2. Today's Nutrition (Eaten / Target + Macro Bars + '+ Log Meal' button)
          _TodayNutritionCard(
            eaten: logState.totalCaloriesConsumed,
            target: target,
            goal: profile.goal,
          ),
          const SizedBox(height: 16),

          // 3. Today's Workout Plan
          const _TodayRoutineCard(),
          const SizedBox(height: 16),

          // 4. Biometrics Summary Card
          _BiometricSummaryCard(
            bmi: bmi,
            bmiCategory: bmiCategory,
            bmr: bmr,
            tdee: tdee,
            isAthlete: profile.isAthlete,
          ),
          const SizedBox(height: 24),

          // 5. Today's Logged Workouts Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Workouts",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (activities.isNotEmpty)
                Text(
                  '${activities.length} workouts • -${logState.totalCaloriesBurned.toStringAsFixed(0)} kcal',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.teal.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (activities.isEmpty)
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.fitness_center_outlined,
                        size: 36,
                        color: colorScheme.outline,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No workouts logged today yet',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Start your 30-day program routine above or log an exercise.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            ...activities.map((act) => _WorkoutLogItem(log: act)),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _WorkoutLogItem extends ConsumerWidget {
  final DailyLog log;
  const _WorkoutLogItem({required this.log});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Build subtitle based on workout details
    String details = '${log.quantityOrDuration.toStringAsFixed(0)} mins';
    if (log.distanceKm != null && log.distanceKm! > 0) {
      details += ' • ${log.distanceKm!.toStringAsFixed(2)} km';
    }
    if (log.setsCount != null && log.repsCount != null) {
      details += ' • ${log.setsCount} sets × ${log.repsCount} reps';
      if (log.weightLiftedKg != null && log.weightLiftedKg! > 0) {
        details += ' @ ${log.weightLiftedKg} kg';
      }
    }
    if (log.skipsCount != null && log.skipsCount! > 0) {
      details += ' • ${log.skipsCount} skips';
    }
    if (log.roundsCount != null && log.roundsCount! > 0) {
      details += ' • ${log.roundsCount} rounds';
    }

    return Dismissible(
      key: ValueKey(log.id ?? log.hashCode),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        if (log.id != null) {
          ref.read(dailyLogProvider.notifier).deleteLog(log.id!);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Removed "${log.name}"'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal.withAlpha(30),
            child: Icon(
              Icons.directions_run,
              color: Colors.teal.shade800,
            ),
          ),
          title: Text(
            log.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            details,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '-${log.calories.toStringAsFixed(0)} kcal',
                style: TextStyle(
                  color: Colors.teal.shade800,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                color: colorScheme.outline,
                tooltip: 'Delete Workout Log',
                onPressed: () {
                  if (log.id != null) {
                    ref.read(dailyLogProvider.notifier).deleteLog(log.id!);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Calorie Ring Card
// ─────────────────────────────────────────────────

class _CalorieRingCard extends StatelessWidget {
  final double target;
  final double consumed;
  final double burned;
  final double remaining;

  const _CalorieRingCard({
    required this.target,
    required this.consumed,
    required this.burned,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.5) : 0.0;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Daily Calorie Summary',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              width: 160,
              child: CustomPaint(
                painter: _RingPainter(
                  progress: progress,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  progressColor: remaining >= 0
                      ? colorScheme.primary
                      : colorScheme.error,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        remaining.toStringAsFixed(0),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: remaining >= 0
                              ? colorScheme.primary
                              : colorScheme.error,
                        ),
                      ),
                      Text(
                        'kcal remaining',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CalorieStat(
                  label: 'Target',
                  value: target.toStringAsFixed(0),
                  icon: Icons.flag_outlined,
                  color: colorScheme.primary,
                ),
                _CalorieStat(
                  label: 'Eaten',
                  value: consumed.toStringAsFixed(0),
                  icon: Icons.restaurant,
                  color: Colors.orange,
                ),
                _CalorieStat(
                  label: 'Burned',
                  value: burned.toStringAsFixed(0),
                  icon: Icons.local_fire_department,
                  color: Colors.teal,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CalorieStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _CalorieStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
              ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;
  final Color progressColor;

  _RingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

// ─────────────────────────────────────────────────
// Biometric Summary Card
// ─────────────────────────────────────────────────

class _BiometricSummaryCard extends StatelessWidget {
  final double bmi;
  final BmiCategory bmiCategory;
  final double bmr;
  final double tdee;
  final bool isAthlete;

  const _BiometricSummaryCard({
    required this.bmi,
    required this.bmiCategory,
    required this.bmr,
    required this.tdee,
    required this.isAthlete,
  });

  Color _getBmiColor(BmiCategory cat) {
    switch (cat) {
      case BmiCategory.underweight:
        return Colors.blue;
      case BmiCategory.normal:
        return Colors.green;
      case BmiCategory.overweight:
        return Colors.orange;
      case BmiCategory.obese:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bmiColor = _getBmiColor(bmiCategory);

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      'Biometrics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.info_outline, size: 18),
                      tooltip: 'Health & Calculation Guide',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HealthGuideScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: bmiColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: bmiColor, width: 1.5),
                    ),
                    child: Text(
                      'BMI ${bmi.toStringAsFixed(1)} • ${bmiCategory.label}',
                      style: TextStyle(
                        color: bmiColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // BMR and TDEE
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'BMR',
                    value: '${bmr.toStringAsFixed(0)} kcal',
                    subtitle: 'Resting Burn',
                    icon: Icons.favorite_outline,
                    color: Colors.red.shade300,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'TDEE',
                    value: '${tdee.toStringAsFixed(0)} kcal',
                    subtitle: 'Daily Baseline',
                    icon: Icons.bolt_outlined,
                    color: Colors.amber.shade700,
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

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(100),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Today's Routine Highlight Card (Phase 6)
// ─────────────────────────────────────────────────

class _TodayRoutineCard extends ConsumerWidget {
  const _TodayRoutineCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programState = ref.watch(workoutProgramProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (programState.programDays.isEmpty) {
      return const SizedBox.shrink();
    }

    final routine = programState.todayRoutine;
    if (routine == null) return const SizedBox.shrink();

    final isCompleted = programState.isCurrentDayCompleted;

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? Colors.teal.shade300
              : colorScheme.primary.withAlpha(80),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.fitness_center,
                  size: 18,
                  color: Color(0xFF38BDF8),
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
                      ? Colors.teal.shade50
                      : colorScheme.primaryContainer,
                  child: Icon(
                    routine.isRestDay
                        ? Icons.nightlife
                        : (isCompleted
                            ? Icons.check_circle
                            : Icons.fitness_center),
                    color: isCompleted
                        ? Colors.teal.shade700
                        : colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(6),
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
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? Colors.teal.shade100
                                  : colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isCompleted
                                  ? 'COMPLETED'
                                  : routine.focus.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isCompleted
                                    ? Colors.teal.shade900
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Day ${routine.dayNumber} • ${routine.title}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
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
                    Icons.local_fire_department,
                    size: 14,
                    color: Colors.orange.shade700,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade900,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '~${routine.estimatedDurationMinutes.toStringAsFixed(0)} mins',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: isCompleted || programState.isCompletedToday
                  ? OutlinedButton.icon(
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Routine Completed Today'),
                      onPressed: () => _openChecklistModal(context, ref, routine),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(Icons.play_arrow, size: 16),
                            label: const Text('Start'),
                            onPressed: () =>
                                _openChecklistModal(context, ref, routine),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const LogActivityScreen(),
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
      ),
    );
  }

  void _openChecklistModal(
    BuildContext context,
    WidgetRef ref,
    dynamic routine,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _RoutineChecklistSheet(routine: routine),
    );
  }
}

// ─────────────────────────────────────────────────
// Today's Routine Checklist Sheet (Stops Spam & Records Routine)
// ─────────────────────────────────────────────────

class _RoutineChecklistSheet extends ConsumerStatefulWidget {
  final dynamic routine;
  const _RoutineChecklistSheet({required this.routine});

  @override
  ConsumerState<_RoutineChecklistSheet> createState() =>
      _RoutineChecklistSheetState();
}

class _RoutineChecklistSheetState
    extends ConsumerState<_RoutineChecklistSheet> {
  late List<bool> _checked;

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(widget.routine.exercises.length, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final programState = ref.watch(workoutProgramProvider);
    final routine = widget.routine;
    final isCompletedToday = programState.isCompletedToday;

    if (isCompletedToday) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 48),
            const SizedBox(height: 12),
            const Text(
              'Today\'s Routine Already Completed!',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Only 1 program day can be completed per calendar date. Progression unlocks tomorrow.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await ref
                          .read(workoutProgramProvider.notifier)
                          .undoToday();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reset today\'s program routine status'),
                          ),
                        );
                      }
                    },
                    child: const Text('Reset / Undo Today'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (routine.isRestDay) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'DAY ${routine.dayNumber}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Rest & Active Recovery',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              routine.tips,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('Mark Rest Day Completed'),
              onPressed: () async {
                await ref
                    .read(workoutProgramProvider.notifier)
                    .logAndCompleteRoutine();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Completed Day ${routine.dayNumber} Rest Day!'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'DAY ${routine.dayNumber} ROUTINE',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  routine.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Check off exercises and tap Complete to record your routine:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.4,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: routine.exercises.length,
              itemBuilder: (context, idx) {
                final ex = routine.exercises[idx];
                return CheckboxListTile(
                  value: _checked[idx],
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    ex.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: _checked[idx]
                          ? TextDecoration.none
                          : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(
                    '${ex.summaryLabel} • ~${ex.estimatedCalories.toStringAsFixed(0)} kcal',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _checked[idx] = val ?? false;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: const Text("Complete Today's Routine"),
            onPressed: () async {
              final selected = <ProgramExercise>[];
              for (int i = 0; i < routine.exercises.length; i++) {
                if (_checked[i]) {
                  selected.add(routine.exercises[i] as ProgramExercise);
                }
              }
              if (selected.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select at least 1 exercise'),
                  ),
                );
                return;
              }
              final success = await ref
                  .read(workoutProgramProvider.notifier)
                  .logAndCompleteRoutine(exercises: selected);
              if (context.mounted) {
                Navigator.of(context).pop();
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Day ${routine.dayNumber} routine logged! Locked until tomorrow.',
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Today's Nutrition Summary Card with '+ Log Meal'
// ─────────────────────────────────────────────────

class _TodayNutritionCard extends ConsumerWidget {
  final double eaten;
  final double target;
  final FitnessGoal goal;

  const _TodayNutritionCard({
    required this.eaten,
    required this.target,
    required this.goal,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final macroAsync = ref.watch(todayMacroSummaryProvider);
    final allFoodsAsync = ref.watch(allFoodsProvider);
    final profile = ref.watch(userProfileProvider).value;
    final currentSlot = MealSlot.fromTime(DateTime.now());

    final int recCarbPct;
    final int recProteinPct;
    final int recFatPct;

    switch (goal) {
      case FitnessGoal.weightLoss:
        recCarbPct = 40;
        recProteinPct = 35;
        recFatPct = 25;
        break;
      case FitnessGoal.weightGain:
        recCarbPct = 45;
        recProteinPct = 30;
        recFatPct = 25;
        break;
      case FitnessGoal.maintenance:
        recCarbPct = 50;
        recProteinPct = 25;
        recFatPct = 25;
        break;
    }

    final progress = target > 0 ? (eaten / target).clamp(0.0, 1.0) : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Today's Nutrition",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${eaten.toStringAsFixed(0)} / ${target.toStringAsFixed(0)} kcal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: eaten > target
                              ? colorScheme.error
                              : const Color(0xFFFB923C),
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LogMealScreen(initialMealSlot: currentSlot),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Log Meal'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(
                  eaten > target ? colorScheme.error : const Color(0xFF4ADE80),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Macro Breakdown',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Flexible(
                  child: Text(
                    '$recCarbPct%C • $recProteinPct%P • $recFatPct%F',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: colorScheme.outline,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            macroAsync.when(
              data: (macro) {
                return Column(
                  children: [
                    _MacroHorizontalRow(
                      label: 'Carbs',
                      grams: macro.totalCarbsGrams,
                      actualPct: macro.carbsPercent,
                      recPct: recCarbPct,
                      color: const Color(0xFFFB923C),
                    ),
                    const SizedBox(height: 8),
                    _MacroHorizontalRow(
                      label: 'Protein',
                      grams: macro.totalProteinGrams,
                      actualPct: macro.proteinPercent,
                      recPct: recProteinPct,
                      color: const Color(0xFF4ADE80),
                    ),
                    const SizedBox(height: 8),
                    _MacroHorizontalRow(
                      label: 'Fat',
                      grams: macro.totalFatGrams,
                      actualPct: macro.fatPercent,
                      recPct: recFatPct,
                      color: const Color(0xFF38BDF8),
                    ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: MealSlot.values.map((slot) {
                final logs = ref.watch(dailyLogProvider).logs;
                final slotLogs =
                    logs.where((l) => l.isFood && l.mealSlot == slot.name);
                final slotKcal =
                    slotLogs.fold<double>(0.0, (sum, l) => sum + l.calories);

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withAlpha(60),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        slot.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (slotKcal > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '${slotKcal.toStringAsFixed(0)} kcal',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFB923C),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
            allFoodsAsync.when(
              data: (foods) {
                if (profile == null || foods.isEmpty) {
                  return const SizedBox.shrink();
                }
                var recs = RecommendationEngine.recommendFoodsForSlot(
                  profile: profile,
                  slot: currentSlot,
                  allFoods: foods,
                  limit: 4,
                );
                if (recs.isEmpty) {
                  recs = RecommendationEngine.recommendFoodsForSlot(
                    profile: profile,
                    slot: MealSlot.breakfast,
                    allFoods: foods,
                    limit: 4,
                  );
                }
                if (recs.isEmpty) {
                  recs = foods.take(3).toList();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Recommended for You',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: recs.map((rec) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6.0),
                            child: ActionChip(
                              avatar: const Icon(Icons.add, size: 14),
                              label: Text(
                                '${rec.name} (${rec.calories.toStringAsFixed(0)} kcal)',
                                style: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => PortionMultiplierDialog(
                                    food: rec,
                                    mealSlot: currentSlot,
                                  ),
                                );
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroHorizontalRow extends StatelessWidget {
  final String label;
  final double grams;
  final double actualPct;
  final int recPct;
  final Color color;

  const _MacroHorizontalRow({
    required this.label,
    required this.grams,
    required this.actualPct,
    required this.recPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = (actualPct / 100.0).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$label: ${grams.toStringAsFixed(0)}g',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            Text(
              '${actualPct.toStringAsFixed(0)}% (Target: $recPct%)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
