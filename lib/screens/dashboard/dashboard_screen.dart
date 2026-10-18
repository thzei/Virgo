import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/daily_log.dart';
import '../../models/meal_slot.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../meal_planner/log_meal_screen.dart';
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

    final currentSlot = MealSlot.fromTime(DateTime.now());
    final activities =
        logState.logs.where((l) => l.isActivity).toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(dailyLogProvider.notifier).loadTodayLogs();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Calorie Ring Card ---
          _CalorieRingCard(
            target: target,
            consumed: logState.totalCaloriesConsumed,
            burned: logState.totalCaloriesBurned,
            remaining: remaining,
          ),
          const SizedBox(height: 16),

          // --- Biometric Summary Card ---
          _BiometricSummaryCard(
            bmi: bmi,
            bmiCategory: bmiCategory,
            bmr: bmr,
            tdee: tdee,
            isAthlete: profile.isAthlete,
          ),
          const SizedBox(height: 16),

          // --- Macro Breakdown Bar ---
          _MacroBreakdownCard(goal: profile.goal),
          const SizedBox(height: 16),

          // --- Quick Actions ---
          const _QuickActionsRow(),
          const SizedBox(height: 24),

          // ─── 5-SLOT MEAL TRACKER (Samsung Health Architecture) ───
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Meals by Slot',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${logState.foodCount} logged • ${logState.totalCaloriesConsumed.toStringAsFixed(0)} kcal',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          ...MealSlot.values.map((slot) {
            final slotLogs = logState.logsForSlot(slot);
            final slotCalories = logState.caloriesForSlot(slot);
            final isCurrent = slot == currentSlot;

            return _MealSlotCard(
              slot: slot,
              logs: slotLogs,
              calories: slotCalories,
              isCurrentSlot: isCurrent,
            );
          }),
          const SizedBox(height: 24),

          // ─── TODAY'S WORKOUTS SECTION ───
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
                        'Tap "Log Exercise" above to record your workout.',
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

// ─────────────────────────────────────────────────
// 5-Slot Meal Card (Collapsible)
// ─────────────────────────────────────────────────

class _MealSlotCard extends ConsumerWidget {
  final MealSlot slot;
  final List<DailyLog> logs;
  final double calories;
  final bool isCurrentSlot;

  const _MealSlotCard({
    required this.slot,
    required this.logs,
    required this.calories,
    required this.isCurrentSlot,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasItems = logs.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: hasItems || isCurrentSlot ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isCurrentSlot
            ? BorderSide(color: colorScheme.primary.withAlpha(120), width: 1.5)
            : BorderSide.none,
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: hasItems || isCurrentSlot,
          leading: CircleAvatar(
            backgroundColor: isCurrentSlot
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            child: Icon(
              slot.icon,
              size: 20,
              color: isCurrentSlot
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          title: Row(
            children: [
              Text(
                slot.label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (isCurrentSlot) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withAlpha(25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'NOW',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Text(
            slot.timeRange,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${calories.toStringAsFixed(0)} kcal',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: hasItems ? Colors.orange.shade800 : colorScheme.outline,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: colorScheme.primary,
                tooltip: 'Log for ${slot.label}',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LogMealScreen(initialMealSlot: slot),
                    ),
                  );
                },
              ),
            ],
          ),
          children: [
            if (logs.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'No foods logged yet.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.outline,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 14),
                      label: const Text('Log'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                LogMealScreen(initialMealSlot: slot),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: logs.map((log) {
                    return _DailyFoodLogTile(log: log);
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DailyFoodLogTile extends ConsumerWidget {
  final DailyLog log;
  const _DailyFoodLogTile({required this.log});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Dismissible(
      key: ValueKey(log.id ?? log.hashCode),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(10),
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
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(
          log.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${log.quantityOrDuration} serving(s)',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '+${log.calories.toStringAsFixed(0)} kcal',
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 16),
              color: colorScheme.outline,
              tooltip: 'Delete Log',
              onPressed: () {
                if (log.id != null) {
                  ref.read(dailyLogProvider.notifier).deleteLog(log.id!);
                }
              },
            ),
          ],
        ),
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
            const SizedBox(height: 8),
            Text(
              'Remaining = Target − Eaten + Burned',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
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
                Expanded(
                  child: Text(
                    'Biometric Summary',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: bmiColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: bmiColor, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'BMI ${bmi.toStringAsFixed(1)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: bmiColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        bmiCategory.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: bmiColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '(Asian Standard)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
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
                    subtitle: isAthlete ? 'Katch-McArdle' : 'Henry Oxford',
                    icon: Icons.favorite_outline,
                    color: Colors.red.shade300,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    label: 'TDEE',
                    value: '${tdee.toStringAsFixed(0)} kcal',
                    subtitle: 'BMR × PAL',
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
// Macro Breakdown Card
// ─────────────────────────────────────────────────

class _MacroBreakdownCard extends StatelessWidget {
  final FitnessGoal goal;
  const _MacroBreakdownCard({required this.goal});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final double carbPercent;
    final double proteinPercent;
    final double fatPercent;
    final String plateLabel;

    switch (goal) {
      case FitnessGoal.maintenance:
        carbPercent = 0.50;
        proteinPercent = 0.25;
        fatPercent = 0.25;
        plateLabel =
            'Balanced Plate Split (25% Protein, 25% Carbs, 50% Greens)';
      case FitnessGoal.weightLoss:
        carbPercent = 0.40;
        proteinPercent = 0.35;
        fatPercent = 0.25;
        plateLabel = 'Higher Protein / Deficit Mode';
      case FitnessGoal.weightGain:
        carbPercent = 0.45;
        proteinPercent = 0.30;
        fatPercent = 0.25;
        plateLabel = 'High Protein / Surplus Mode';
    }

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
                Expanded(
                  child: Text(
                    'Macro Breakdown',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withAlpha(25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    goal == FitnessGoal.maintenance
                        ? 'Balanced (25/25/50)'
                        : (goal == FitnessGoal.weightLoss
                            ? 'Deficit'
                            : 'Surplus'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              plateLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            // Macro bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    Expanded(
                      flex: (carbPercent * 100).toInt(),
                      child: Container(color: Colors.amber),
                    ),
                    Expanded(
                      flex: (proteinPercent * 100).toInt(),
                      child: Container(color: Colors.blue),
                    ),
                    Expanded(
                      flex: (fatPercent * 100).toInt(),
                      child: Container(color: Colors.red.shade300),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MacroLegend(
                  label: 'Carbs',
                  percent: (carbPercent * 100).toInt(),
                  color: Colors.amber,
                ),
                _MacroLegend(
                  label: 'Protein',
                  percent: (proteinPercent * 100).toInt(),
                  color: Colors.blue,
                ),
                _MacroLegend(
                  label: 'Fat',
                  percent: (fatPercent * 100).toInt(),
                  color: Colors.red.shade300,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroLegend extends StatelessWidget {
  final String label;
  final int percent;
  final Color color;

  const _MacroLegend({
    required this.label,
    required this.percent,
    required this.color,
  });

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
          '$label $percent%',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────
// Quick Actions Row
// ─────────────────────────────────────────────────

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LogMealScreen()),
              );
            },
            icon: const Icon(Icons.restaurant),
            label: const Text('Log Meal'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LogActivityScreen(),
                ),
              );
            },
            icon: const Icon(Icons.fitness_center),
            label: const Text('Log Exercise'),
          ),
        ),
      ],
    );
  }
}
