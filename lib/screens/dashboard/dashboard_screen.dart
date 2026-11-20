import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/daily_log.dart';
import '../../models/meal_slot.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/program_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../../core/widgets/glass_card.dart';
import '../meal_planner/log_meal_screen.dart';
import '../settings/health_guide_screen.dart';
import '../workout_tracker/log_activity_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Virgo Tracker'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CustomPaint(
              foregroundPainter: SpecularRimPainter(
                borderRadius: BorderRadius.circular(20),
                isDark: isDark,
              ),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E2230).withValues(alpha: 0.72)
                      : const Color(0xFFFAF8F5).withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 20,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFEA580C),
                  ),
                  tooltip: isDark
                      ? 'Switch to Warm Light'
                      : 'Switch to Obsidian Dark',
                  onPressed: () {
                    ref
                        .read(themeModeProvider.notifier)
                        .toggleDarkLight(isDark);
                  },
                ),
              ),
            ),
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 105),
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
                    color: theme.brightness == Brightness.dark
                        ? const Color(0xFFFF5A5F)
                        : const Color(0xFFE11D48),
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
    final isDark = theme.brightness == Brightness.dark;
    final burnColor =
        isDark ? const Color(0xFFFF5A5F) : const Color(0xFFE11D48);

    // Strip any legacy [Day X] prefix from exercise title so it fits on 1 clean line
    final dayPrefixMatch =
        RegExp(r'^\[Day\s+(\d+)\]\s*(.*)$').firstMatch(log.name);
    final cleanName =
        dayPrefixMatch != null ? dayPrefixMatch.group(2)! : log.name;
    final legacyProgramLabel = dayPrefixMatch != null
        ? 'Day ${dayPrefixMatch.group(1)} Routine'
        : null;
    final programLabel =
        (log.mealSlot != null && log.mealSlot!.startsWith('Day '))
            ? log.mealSlot!
            : legacyProgramLabel;

    final parts = <String>[];
    if (programLabel != null && programLabel.isNotEmpty) {
      parts.add(programLabel);
    }
    if (log.setsCount != null && log.repsCount != null) {
      final unit = cleanName.toLowerCase().contains('plank') ? 'sec' : 'reps';
      var setPart = '${log.setsCount} sets × ${log.repsCount} $unit';
      if (log.weightLiftedKg != null && log.weightLiftedKg! > 0) {
        setPart += ' @ ${log.weightLiftedKg} kg';
      }
      parts.add(setPart);
    }
    if (log.distanceKm != null && log.distanceKm! > 0) {
      parts.add('${log.distanceKm!.toStringAsFixed(2)} km');
    }
    if (log.skipsCount != null && log.skipsCount! > 0) {
      parts.add('${log.skipsCount} skips');
    }
    if (log.roundsCount != null && log.roundsCount! > 0) {
      parts.add('${log.roundsCount} rounds');
    }
    parts.add('${log.quantityOrDuration.toStringAsFixed(0)} mins');
    final details = parts.join(' • ');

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
              content: Text('Removed "$cleanName"'),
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
            backgroundColor: burnColor.withValues(alpha: 0.14),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: burnColor,
            ),
          ),
          title: Text(
            cleanName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
                  color: burnColor,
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
            Builder(
              builder: (context) {
                final isDark = theme.brightness == Brightness.dark;
                final targetColor = isDark
                    ? const Color(0xFF34D399)
                    : const Color(0xFF059669);
                final eatenColor = isDark
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFD97706);
                final burnedColor = isDark
                    ? const Color(0xFFFF5A5F)
                    : const Color(0xFFE11D48);

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CalorieStat(
                      label: 'Target',
                      value: target.toStringAsFixed(0),
                      icon: Icons.flag_rounded,
                      color: targetColor,
                    ),
                    _CalorieStat(
                      label: 'Eaten',
                      value: consumed.toStringAsFixed(0),
                      icon: Icons.restaurant_rounded,
                      color: eatenColor,
                    ),
                    _CalorieStat(
                      label: 'Burned',
                      value: burned.toStringAsFixed(0),
                      icon: Icons.local_fire_department_rounded,
                      color: burnedColor,
                    ),
                  ],
                );
              },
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

  Color _getBmiColor(BmiCategory cat, bool isDark) {
    switch (cat) {
      case BmiCategory.underweight:
        return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
      case BmiCategory.normal:
        return isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
      case BmiCategory.overweight:
        return isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
      case BmiCategory.obese:
        return isDark ? const Color(0xFFFF5A5F) : const Color(0xFFE11D48);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bmiColor = _getBmiColor(bmiCategory, isDark);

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
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: bmiColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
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
                    icon: Icons.favorite_rounded,
                    color: const Color(0xFFFB7185),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'TDEE',
                    value: '${tdee.toStringAsFixed(0)} kcal',
                    subtitle: 'Daily Baseline',
                    icon: Icons.bolt_rounded,
                    color: const Color(0xFFFBBF24),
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
    final emeraldColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final burnColor =
        isDark ? const Color(0xFFFF5A5F) : const Color(0xFFE11D48);
    final durationColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: durationColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '⏸ RESTING TODAY • DAY $pausedDay PAUSED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: durationColor,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    programState.palBadgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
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

    if (isCompletedToday) {
      final completedDayNum = programState.completedTodayDayNumber;
      final completedRoutine = programState.completedTodayRoutine;
      final routineLogsBurn = ref
          .watch(dailyLogProvider)
          .logs
          .where(
            (l) =>
                l.isActivity && l.mealSlot == 'Day $completedDayNum Routine',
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: emeraldColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '✓ DAY $completedDayNum COMPLETED TODAY',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: emeraldColor,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    programState.palBadgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    programState.palBadgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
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
                            onPressed: () => showProgramRoutineChecklistSheet(
                              context,
                              routine,
                            ),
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
                final isDark = theme.brightness == Brightness.dark;
                final carbsColor = isDark
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFFD97706);
                final proteinColor = isDark
                    ? const Color(0xFFFF7E33)
                    : const Color(0xFFEA580C);
                final fatColor = isDark
                    ? const Color(0xFF38BDF8)
                    : const Color(0xFF0284C7);

                final targetCarbsG =
                    target > 0 ? (target * (recCarbPct / 100.0)) / 4.0 : 0.0;
                final targetProteinG =
                    target > 0 ? (target * (recProteinPct / 100.0)) / 4.0 : 0.0;
                final targetFatG =
                    target > 0 ? (target * (recFatPct / 100.0)) / 9.0 : 0.0;

                return Column(
                  children: [
                    _MacroHorizontalRow(
                      label: 'Carbs',
                      eatenGrams: macro.totalCarbsGrams,
                      targetGrams: targetCarbsG,
                      recPct: recCarbPct,
                      color: carbsColor,
                    ),
                    const SizedBox(height: 8),
                    _MacroHorizontalRow(
                      label: 'Protein',
                      eatenGrams: macro.totalProteinGrams,
                      targetGrams: targetProteinG,
                      recPct: recProteinPct,
                      color: proteinColor,
                    ),
                    const SizedBox(height: 8),
                    _MacroHorizontalRow(
                      label: 'Fat',
                      eatenGrams: macro.totalFatGrams,
                      targetGrams: targetFatG,
                      recPct: recFatPct,
                      color: fatColor,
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
          ],
        ),
      ),
    );
  }
}

class _MacroHorizontalRow extends StatelessWidget {
  final String label;
  final double eatenGrams;
  final double targetGrams;
  final int recPct;
  final Color color;

  const _MacroHorizontalRow({
    required this.label,
    required this.eatenGrams,
    required this.targetGrams,
    required this.recPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress =
        targetGrams > 0 ? (eatenGrams / targetGrams).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
            Text(
              '${eatenGrams.toInt()} / ${targetGrams.toInt()} g ($recPct%)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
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
