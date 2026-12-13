/// Role in Architecture: Presentation UI — Exercise Logging Modal Sheet
///
/// What it does: Hosts the live Calories/Duration/Est. Fat Burn preview card,
/// embeds the mode-locked form ([DistanceModeForm], [StrengthModeForm], etc.),
/// and saves completed exercises to SQLite via [dailyLogProvider].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../models/activity.dart';
import '../models/activity_item.dart';
import '../providers/activity_provider.dart';
import 'edit_exercise_sheet.dart';
import 'exercise_mode_forms.dart';
import 'workout_ui_helpers.dart';

/// Mode-locked bottom sheet for logging an exercise from the library.
class ExerciseLogSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final double userWeightKg;
  final List<String> availableCategories;
  final ValueChanged<Activity>? onActivityUpdated;

  const ExerciseLogSheet({
    super.key,
    required this.activity,
    required this.userWeightKg,
    this.availableCategories = const [
      'Gym',
      'Calisthenics',
      'Cardio',
      'Sports',
      'Yoga & Mobility',
    ],
    this.onActivityUpdated,
  });

  @override
  ConsumerState<ExerciseLogSheet> createState() => _ExerciseLogSheetState();
}

class _ExerciseLogSheetState extends ConsumerState<ExerciseLogSheet> {
  late Activity _activity;
  late ExerciseMode _mode;

  // Mode 1: Distance
  double _distanceKm = 3.0;
  int _distanceDurationMinutes = 30;

  // Mode 2: Strength
  int _sets = 3;
  int _reps = 10;
  double _weightLiftedKg = 20.0;
  int _restSeconds = 60;

  // Mode 3: Rounds
  int _skipsCount = 500;
  int _roundsCount = 3;
  double _roundDurationMinutes = 3.0;
  String _sportsIntensity = 'casual';

  // Mode 4: Yoga & Mobility
  double _yogaMet = 3.3;
  int _yogaDurationMinutes = 30;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _mode = _activity.defaultMode != null
        ? ExerciseMode.fromKey(_activity.defaultMode)
        : WorkoutCalculator.detectMode(
            name: _activity.name,
            category: _activity.category,
          );
    if (_activity.metValue <= 2.8) {
      _yogaMet = 2.5;
    } else if (_activity.metValue >= 3.7) {
      _yogaMet = 4.0;
    } else {
      _yogaMet = 3.3;
    }
  }

  bool get _isJumpRope =>
      _activity.name.toLowerCase().contains('jump rope') ||
      _activity.name.toLowerCase().contains('rope');

  bool get _isYogaOrMobility {
    final lower = _activity.category.trim().toLowerCase();
    return lower.contains('yoga') ||
        lower.contains('mobility') ||
        lower.contains('pilates');
  }

  Future<void> _openEditExerciseSheet(BuildContext context) async {
    final catsAsync = ref.read(activityCategoriesProvider);
    final categories = catsAsync.value ?? widget.availableCategories;

    final updated = await showModalBottomSheet<Activity>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => EditExerciseSheet(
        activity: _activity,
        currentMode: _mode,
        availableCategories: categories,
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _activity = updated;
        if (updated.defaultMode != null) {
          _mode = ExerciseMode.fromKey(updated.defaultMode);
        }
      });
      widget.onActivityUpdated?.call(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activity = _activity;
    final profile = ref.watch(userProfileProvider).value;
    final profileWeightKg = profile?.weightKg ?? widget.userWeightKg;
    final isBodyweight = activity.isBodyweight;

    final catLower = activity.category.trim().toLowerCase();
    final isNonBodyweightPillCategory =
        _isYogaOrMobility || catLower == 'cardio' || catLower == 'sports';
    final showBodyweightPill = isBodyweight && !isNonBodyweightPillCategory;

    double totalCaloriesBurned = 0.0;
    double workoutDurationMinutes = 0.0;

    if (_isYogaOrMobility) {
      totalCaloriesBurned = BiometricCalculator.calculateActivityBurn(
        metValue: _yogaMet,
        weightKg: profileWeightKg,
        durationMinutes: _yogaDurationMinutes,
      );
      workoutDurationMinutes = _yogaDurationMinutes.toDouble();
    } else {
      switch (_mode) {
        case ExerciseMode.distance:
          final speed = WorkoutCalculator.calculateSpeedKmh(
            distanceKm: _distanceKm,
            durationMinutes: _distanceDurationMinutes.toDouble(),
          );
          final dynamicMet = WorkoutCalculator.getDynamicDistanceMet(
            activityName: activity.name,
            speedKmh: speed,
            defaultMet: activity.metValue,
          );
          totalCaloriesBurned =
              WorkoutCalculator.calculateDistanceCaloriesBurned(
            met: dynamicMet,
            weightKg: profileWeightKg,
            durationMinutes: _distanceDurationMinutes.toDouble(),
          );
          workoutDurationMinutes = _distanceDurationMinutes.toDouble();
          break;

        case ExerciseMode.strength:
          totalCaloriesBurned =
              WorkoutCalculator.calculateStrengthCaloriesBurned(
            sets: _sets,
            reps: _reps,
            restSeconds: _restSeconds,
            weightKg: profileWeightKg,
            activeMet: activity.metValue > 0 ? activity.metValue : 6.0,
          );
          workoutDurationMinutes =
              WorkoutCalculator.calculateStrengthTotalDurationMinutes(
            sets: _sets,
            reps: _reps,
            restSeconds: _restSeconds,
          );
          break;

        case ExerciseMode.rounds:
          if (_isJumpRope) {
            totalCaloriesBurned =
                WorkoutCalculator.calculateJumpRopeCaloriesBurned(
              skips: _skipsCount,
              weightKg: profileWeightKg,
            );
            workoutDurationMinutes =
                WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);
          } else {
            totalCaloriesBurned =
                WorkoutCalculator.calculateRoundsCaloriesBurned(
              rounds: _roundsCount,
              roundDurationMinutes: _roundDurationMinutes,
              intensity: _sportsIntensity,
              weightKg: profileWeightKg,
            );
            workoutDurationMinutes = _roundsCount * _roundDurationMinutes;
          }
          break;
      }
    }

    final fatBurnedGrams =
        BiometricCalculator.calculateFatBurnedGrams(totalCaloriesBurned);
    final burnColor = AppColors.burned(isDark);
    final durationColor = AppColors.carbs(isDark);
    final fatBurnColor = AppColors.fat(isDark);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: MatteFrostedSheet(
        maxHeightFraction: 0.85,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    activity.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Edit Exercise',
                  onPressed: () => _openEditExerciseSheet(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      iconForWorkoutCategory(activity.category),
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      activity.category,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Live 3-Column Glass Summary Card
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: _WorkoutStatColumn(
                      icon: Icons.local_fire_department_rounded,
                      color: burnColor,
                      value: '${totalCaloriesBurned.toStringAsFixed(0)} kcal',
                      label: 'Calories Burned',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  Expanded(
                    child: _WorkoutStatColumn(
                      icon: Icons.timer_outlined,
                      color: durationColor,
                      value: '${workoutDurationMinutes.toStringAsFixed(1)} min',
                      label: 'Total Duration',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  Expanded(
                    child: _WorkoutStatColumn(
                      icon: Icons.water_drop_outlined,
                      color: fatBurnColor,
                      value: '${fatBurnedGrams.toStringAsFixed(1)} g',
                      label: 'Est. Fat Burn',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (showBodyweightPill) ...[
              BodyweightStatusRow(profileWeightKg: profileWeightKg),
              const SizedBox(height: 16),
            ],

            if (_isYogaOrMobility)
              YogaMobilityForm(
                yogaMet: _yogaMet,
                durationMinutes: _yogaDurationMinutes,
                onYogaMetChanged: (m) => setState(() => _yogaMet = m),
                onDurationChanged: (d) =>
                    setState(() => _yogaDurationMinutes = d),
              )
            else if (_mode == ExerciseMode.distance)
              DistanceModeForm(
                distanceKm: _distanceKm,
                durationMinutes: _distanceDurationMinutes,
                onDistanceChanged: (d) => setState(() => _distanceKm = d),
                onDurationChanged: (m) =>
                    setState(() => _distanceDurationMinutes = m),
              )
            else if (_mode == ExerciseMode.strength)
              StrengthModeForm(
                sets: _sets,
                reps: _reps,
                weightLiftedKg: _weightLiftedKg,
                restSeconds: _restSeconds,
                isBodyweight: isBodyweight,
                onSetsChanged: (s) => setState(() => _sets = s),
                onRepsChanged: (r) => setState(() => _reps = r),
                onWeightChanged: (w) => setState(() => _weightLiftedKg = w),
                onRestChanged: (r) => setState(() => _restSeconds = r),
              )
            else
              RoundsModeForm(
                isJumpRope: _isJumpRope,
                skipsCount: _skipsCount,
                roundsCount: _roundsCount,
                roundDurationMinutes: _roundDurationMinutes,
                sportsIntensity: _sportsIntensity,
                onSkipsChanged: (s) => setState(() => _skipsCount = s),
                onRoundsChanged: (r) => setState(() => _roundsCount = r),
                onRoundDurationChanged: (d) =>
                    setState(() => _roundDurationMinutes = d),
                onIntensityChanged: (i) =>
                    setState(() => _sportsIntensity = i),
              ),

            const SizedBox(height: 20),

            MattePressScale(
              child: FilledButton.icon(
                icon: const Icon(Icons.check),
                label: Text(
                  'Log Workout (${totalCaloriesBurned.toStringAsFixed(0)} kcal)',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () async {
                  final loggedWeightKg =
                      !_isYogaOrMobility && _mode == ExerciseMode.strength
                          ? (isBodyweight
                              ? double.parse(profileWeightKg.toStringAsFixed(1))
                              : _weightLiftedKg)
                          : null;

                  await ref.read(dailyLogProvider.notifier).addActivityLog(
                        itemId: activity.id,
                        name: activity.name,
                        durationMinutes: workoutDurationMinutes,
                        caloriesBurned: totalCaloriesBurned,
                        exerciseMode: _mode.name,
                        distanceKm: !_isYogaOrMobility &&
                                _mode == ExerciseMode.distance
                            ? _distanceKm
                            : null,
                        setsCount: !_isYogaOrMobility &&
                                _mode == ExerciseMode.strength
                            ? _sets
                            : null,
                        repsCount: !_isYogaOrMobility &&
                                _mode == ExerciseMode.strength
                            ? _reps
                            : null,
                        weightLiftedKg: loggedWeightKg,
                        roundsCount: !_isYogaOrMobility &&
                                _mode == ExerciseMode.rounds &&
                                !_isJumpRope
                            ? _roundsCount
                            : null,
                        skipsCount: !_isYogaOrMobility &&
                                _mode == ExerciseMode.rounds &&
                                _isJumpRope
                            ? _skipsCount
                            : null,
                      );

                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Logged ${activity.name} (${totalCaloriesBurned.toStringAsFixed(0)} kcal burned)',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _WorkoutStatColumn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _WorkoutStatColumn({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFeatures: AppColors.tabularFigures,
            ),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
