/// Role in Architecture: Presentation UI — Main Dashboard Screen
///
/// What it does: Composes the daily home overview: Calorie Ring, Today's
/// Nutrition, Today's Workout Plan, Biometrics card, and Today's Workouts list.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../meals/providers/daily_log_provider.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/theme_provider.dart';
import '../settings/providers/user_profile_provider.dart';
import 'widgets/biometric_summary_card.dart';
import 'widgets/calorie_ring_card.dart';
import 'widgets/today_nutrition_card.dart';
import 'widgets/today_workout_plan_card.dart';
import 'widgets/workout_log_item.dart';

/// Home Dashboard tab displaying daily energy balance, macros, plan, and logs.
///
/// Uses `ConsumerWidget` + `ref.watch` so any meal or workout logged elsewhere
/// immediately updates the ring, macros, and workouts list.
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
    final isDark = theme.brightness == Brightness.dark;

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Could not load today's logs",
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
          CalorieRingCard(
            target: target,
            consumed: logState.totalCaloriesConsumed,
            burned: logState.totalCaloriesBurned,
            remaining: remaining,
          ),
          const SizedBox(height: 16),

          // 2. Today's Nutrition Card
          TodayNutritionCard(
            eaten: logState.totalCaloriesConsumed,
            target: target,
            goal: profile.goal,
          ),
          const SizedBox(height: 16),

          // 3. Today's Workout Plan Card
          const TodayWorkoutPlanCard(),
          const SizedBox(height: 16),

          // 4. Biometrics Summary Card
          BiometricSummaryCard(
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
                    color: AppColors.burned(isDark),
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
          else
            ...activities.map((act) => WorkoutLogItem(log: act)),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
