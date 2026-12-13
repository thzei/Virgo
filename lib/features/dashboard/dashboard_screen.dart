/// Role in Architecture: Presentation UI — Main Dashboard Screen
///
/// What it does: Composes the daily home overview: unified Calorie Ring + Macros
/// card, Today's Workout Plan, compact Biometrics strip, and Today's Workouts.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
import '../../core/widgets/theme_reveal_overlay.dart';
import '../meals/providers/daily_log_provider.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/theme_provider.dart';
import '../settings/providers/user_profile_provider.dart';
import '../workouts/workouts_screen.dart';
import 'widgets/biometric_summary_card.dart';
import 'widgets/calorie_ring_card.dart';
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

    return AmbientGlassBackground.wrapIfNeeded(
      context,
      child: MatteScrollHost(
        builder: (context, isScrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: MatteFrostedAppBar(
            isScrolled: isScrolled,
            title: const Text('Virgo'),
            centerTitle: true,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: MattePressScale(
                  child: Builder(
                    builder: (buttonContext) => GlassCard(
                      padding: EdgeInsets.zero,
                      borderRadius: BorderRadius.circular(20),
                      useBlur: true,
                      blurSigma: 22.0,
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, anim) {
                              return RotationTransition(
                                turns: Tween<double>(begin: 0.75, end: 1.0)
                                    .animate(
                                  CurvedAnimation(
                                    parent: anim,
                                    curve: Curves.easeOutBack,
                                  ),
                                ),
                                child: ScaleTransition(scale: anim, child: child),
                              );
                            },
                            child: Icon(
                              isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              key: ValueKey<bool>(isDark),
                              size: 20,
                              color: AppColors.primary(isDark),
                            ),
                          ),
                          tooltip: isDark
                              ? 'Switch to Light'
                              : 'Switch to Dark',
                          onPressed: () {
                            final renderBox = buttonContext.findRenderObject();
                            var tapOrigin = Offset.zero;
                            if (renderBox is RenderBox && renderBox.hasSize) {
                              tapOrigin = renderBox.localToGlobal(
                                renderBox.size.center(Offset.zero),
                              );
                            }
                            final reveal = ThemeRevealOverlay.maybeOf(context);
                            if (reveal != null) {
                              reveal.triggerReveal(
                                origin: tapOrigin,
                                onSwitchTheme: () {
                                  ref
                                      .read(themeModeProvider.notifier)
                                      .toggleDarkLight(isDark);
                                },
                              );
                            } else {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .toggleDarkLight(isDark);
                            }
                          },
                        ),
                      ),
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
        ),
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

    final topInset = MediaQuery.paddingOf(context).top + 12.0;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(dailyLogProvider.notifier).loadTodayLogs();
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, topInset, 16, 112),
        children: [
          if (logState.error != null && logState.logs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: GlassCard(
                borderColor: colorScheme.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Could not load today's logs",
                        style: TextStyle(color: colorScheme.onSurface),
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

          // 1. Unified Energy & Nutrition Card (Ring + Target/Eaten/Burned + Macros)
          MatteEntrance(
            index: 0,
            child: CalorieRingCard(
              target: target,
              consumed: logState.totalCaloriesConsumed,
              burned: logState.totalCaloriesBurned,
              remaining: remaining,
              goal: profile.goal,
            ),
          ),
          const SizedBox(height: 14),

          // 2. Today's Workout Plan Card (Single flat surface)
          const MatteEntrance(
            index: 1,
            child: TodayWorkoutPlanCard(),
          ),
          const SizedBox(height: 14),

          // 3. Compact 3-Column Biometrics Strip (BMI | BMR | TDEE)
          MatteEntrance(
            index: 2,
            child: BiometricSummaryCard(
              bmi: bmi,
              bmiCategory: bmiCategory,
              bmr: bmr,
              tdee: tdee,
              isAthlete: profile.isAthlete,
            ),
          ),
          const SizedBox(height: 18),

          // 4. Today's Logged Workouts Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Workouts",
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (activities.isNotEmpty)
                Text(
                  '${activities.length} workouts • -${logState.totalCaloriesBurned.toStringAsFixed(0)} kcal',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.burned(isDark),
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppColors.tabularFigures,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (activities.isEmpty)
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.fitness_center_outlined,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No workouts logged today',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LogActivityScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Log'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.primary(isDark),
                    ),
                  ),
                ],
              ),
            )
          else
            GlassCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  children: [
                    for (var i = 0; i < activities.length; i++) ...[
                      WorkoutLogItem(log: activities[i], isGrouped: true),
                      if (i < activities.length - 1)
                        const HairlineDivider(indent: 16, endIndent: 16),
                    ],
                  ],
                ),
              ),
            ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
