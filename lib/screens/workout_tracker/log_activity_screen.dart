import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/activity.dart';
import '../../models/activity_item.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';

class LogActivityScreen extends ConsumerStatefulWidget {
  const LogActivityScreen({super.key});

  @override
  ConsumerState<LogActivityScreen> createState() => _LogActivityScreenState();
}

class _LogActivityScreenState extends ConsumerState<LogActivityScreen> {
  final _searchController = TextEditingController();
  List<Activity> _allActivities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    final query = _searchController.text.trim();
    final results = query.isEmpty
        ? await DatabaseHelper.instance.getAllActivities()
        : await DatabaseHelper.instance.searchActivities(query);

    if (mounted) {
      setState(() {
        _allActivities = results;
        _isLoading = false;
      });
    }
  }

  String _targetFocusForGoal(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.weightGain:
        return 'muscle';
      case FitnessGoal.weightLoss:
        return 'stamina';
      case FitnessGoal.maintenance:
        return 'balanced';
    }
  }

  void _onActivitySelected(Activity activity, double userWeightKg) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SamsungHealthWorkoutSheet(
        activity: activity,
        userWeightKg: userWeightKg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = ref.watch(userProfileProvider).value;
    final userWeight = profile?.weightKg ?? 70.0;
    final userGoal = profile?.goal ?? FitnessGoal.maintenance;
    final recommendedFocus = _targetFocusForGoal(userGoal);

    // Split activities into recommended and others
    final recommendedActivities = _allActivities
        .where((a) => a.targetFocus == recommendedFocus)
        .toList(growable: false);

    final otherActivities = _allActivities
        .where((a) => a.targetFocus != recommendedFocus)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Exercise'),
      ),
      body: Column(
        children: [
          // Search input
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search workouts (Walking, Badminton, Gym)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadActivities();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (_) => _loadActivities(),
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _allActivities.isEmpty
                    ? Center(
                        child: Text(
                          'No activities found',
                          style: theme.textTheme.titleMedium,
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (_searchController.text.trim().isEmpty &&
                              recommendedActivities.isNotEmpty) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.stars,
                                  color: Colors.amber.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Recommended For You (${userGoal.label.split('(').first.trim()})',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...recommendedActivities.map(
                              (act) => _ActivityTile(
                                activity: act,
                                userWeightKg: userWeight,
                                isRecommended: true,
                                onTap: () => _onActivitySelected(act, userWeight),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'All Activities',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...otherActivities.map(
                              (act) => _ActivityTile(
                                activity: act,
                                userWeightKg: userWeight,
                                isRecommended: false,
                                onTap: () => _onActivitySelected(act, userWeight),
                              ),
                            ),
                          ] else ...[
                            ..._allActivities.map(
                              (act) => _ActivityTile(
                                activity: act,
                                userWeightKg: userWeight,
                                isRecommended: false,
                                onTap: () => _onActivitySelected(act, userWeight),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final Activity activity;
  final double userWeightKg;
  final bool isRecommended;
  final VoidCallback onTap;

  const _ActivityTile({
    required this.activity,
    required this.userWeightKg,
    required this.isRecommended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final detectedMode = WorkoutCalculator.detectMode(
      name: activity.name,
      category: activity.category,
    );

    // Estimated calories burned for standard 30 min session
    final estBurn30Min = BiometricCalculator.calculateActivityBurn(
      metValue: activity.metValue,
      weightKg: userWeightKg,
      durationMinutes: 30,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: isRecommended ? 2 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isRecommended
            ? BorderSide(color: colorScheme.primary.withAlpha(120), width: 1.5)
            : BorderSide.none,
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: isRecommended
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          child: Icon(
            _iconForCategory(activity.category),
            color: isRecommended
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                activity.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                detectedMode.label,
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${activity.category} • MET ${activity.metValue} • ~${estBurn30Min.toStringAsFixed(0)} kcal / 30m',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'running':
        return Icons.directions_run;
      case 'walking':
        return Icons.directions_walk;
      case 'cycling':
        return Icons.directions_bike;
      case 'swimming':
        return Icons.pool;
      case 'gym':
        return Icons.fitness_center;
      case 'sports':
        return Icons.sports_tennis;
      case 'flexibility':
        return Icons.self_improvement;
      default:
        return Icons.local_fire_department;
    }
  }
}

// ─────────────────────────────────────────────────
// Samsung Health / Mi Fitness Workout Bottom Sheet
// ─────────────────────────────────────────────────

class _SamsungHealthWorkoutSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final double userWeightKg;

  const _SamsungHealthWorkoutSheet({
    required this.activity,
    required this.userWeightKg,
  });

  @override
  ConsumerState<_SamsungHealthWorkoutSheet> createState() =>
      _SamsungHealthWorkoutSheetState();
}

class _SamsungHealthWorkoutSheetState
    extends ConsumerState<_SamsungHealthWorkoutSheet> {
  late ExerciseMode _mode;

  // Mode 1: Distance
  double _distanceKm = 3.0;
  int _distanceDurationMinutes = 30;

  // Mode 2: Strength
  int _sets = 3;
  int _reps = 10;
  double _weightLiftedKg = 0.0;
  int _restSeconds = 60;

  // Mode 3: Rounds (Jump rope or sports)
  int _skipsCount = 500;
  int _roundsCount = 3;
  double _roundDurationMinutes = 3.0;
  String _sportsIntensity = 'casual'; // 'casual' or 'competitive'

  @override
  void initState() {
    super.initState();
    _mode = WorkoutCalculator.detectMode(
      name: widget.activity.name,
      category: widget.activity.category,
    );
  }

  bool get _isJumpRope =>
      widget.activity.name.toLowerCase().contains('jump rope') ||
      widget.activity.name.toLowerCase().contains('rope');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activity = widget.activity;

    // Compute live metrics based on selected mode
    double totalCaloriesBurned = 0.0;
    double workoutDurationMinutes = 0.0;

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
        totalCaloriesBurned = WorkoutCalculator.calculateDistanceCaloriesBurned(
          met: dynamicMet,
          weightKg: widget.userWeightKg,
          durationMinutes: _distanceDurationMinutes.toDouble(),
        );
        workoutDurationMinutes = _distanceDurationMinutes.toDouble();
        break;

      case ExerciseMode.strength:
        totalCaloriesBurned = WorkoutCalculator.calculateStrengthCaloriesBurned(
          sets: _sets,
          reps: _reps,
          restSeconds: _restSeconds,
          weightKg: widget.userWeightKg,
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
          totalCaloriesBurned = WorkoutCalculator.calculateJumpRopeCaloriesBurned(
            skips: _skipsCount,
            weightKg: widget.userWeightKg,
          );
          workoutDurationMinutes =
              WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);
        } else {
          totalCaloriesBurned = WorkoutCalculator.calculateRoundsCaloriesBurned(
            rounds: _roundsCount,
            roundDurationMinutes: _roundDurationMinutes,
            intensity: _sportsIntensity,
            weightKg: widget.userWeightKg,
          );
          workoutDurationMinutes = _roundsCount * _roundDurationMinutes;
        }
        break;
    }

    final fatBurnedGrams =
        BiometricCalculator.calculateFatBurnedGrams(totalCaloriesBurned);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Name and Category
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  activity.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Chip(
                avatar: const Icon(Icons.fitness_center, size: 14),
                label: Text(activity.category),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ─── MODE SELECTOR (Samsung Health / Mi Fitness Style) ───
          SegmentedButton<ExerciseMode>(
            segments: const [
              ButtonSegment(
                value: ExerciseMode.distance,
                label: Text('Distance'),
                icon: Icon(Icons.route_outlined, size: 16),
              ),
              ButtonSegment(
                value: ExerciseMode.strength,
                label: Text('Strength'),
                icon: Icon(Icons.fitness_center_outlined, size: 16),
              ),
              ButtonSegment(
                value: ExerciseMode.rounds,
                label: Text('Rounds'),
                icon: Icon(Icons.timer_outlined, size: 16),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selected) {
              setState(() => _mode = selected.first);
            },
          ),
          const SizedBox(height: 16),

          // ─── LIVE BURN PREVIEW BANNER ───
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade800, Colors.teal.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${totalCaloriesBurned.toStringAsFixed(0)} kcal',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Calories Burned',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Container(width: 1, height: 44, color: Colors.white24),
                Column(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${workoutDurationMinutes.toStringAsFixed(1)} min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Total Duration',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Container(width: 1, height: 44, color: Colors.white24),
                Column(
                  children: [
                    const Icon(
                      Icons.water_drop_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fatBurnedGrams.toStringAsFixed(1)} g',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Est. Fat Burn',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── DYNAMIC FORM RENDERING BY MODE ───
          if (_mode == ExerciseMode.distance)
            _buildDistanceForm(theme, colorScheme, activity)
          else if (_mode == ExerciseMode.strength)
            _buildStrengthForm(theme, colorScheme)
          else
            _buildRoundsForm(theme, colorScheme),

          const SizedBox(height: 20),

          // ─── LOG WORKOUT ACTION BUTTON ───
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(
              'Log Workout (${totalCaloriesBurned.toStringAsFixed(0)} kcal)',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: () async {
              await ref.read(dailyLogProvider.notifier).addActivityLog(
                    itemId: activity.id,
                    name: activity.name,
                    durationMinutes: workoutDurationMinutes,
                    caloriesBurned: totalCaloriesBurned,
                    exerciseMode: _mode.name,
                    distanceKm: _mode == ExerciseMode.distance ? _distanceKm : null,
                    setsCount: _mode == ExerciseMode.strength ? _sets : null,
                    repsCount: _mode == ExerciseMode.strength ? _reps : null,
                    weightLiftedKg:
                        _mode == ExerciseMode.strength ? _weightLiftedKg : null,
                    roundsCount: _mode == ExerciseMode.rounds && !_isJumpRope
                        ? _roundsCount
                        : null,
                    skipsCount: _mode == ExerciseMode.rounds && _isJumpRope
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
        ],
      ),
    );
  }

  // ─── MODE 1 BUILDER: DISTANCE ───
  Widget _buildDistanceForm(
    ThemeData theme,
    ColorScheme colorScheme,
    Activity activity,
  ) {
    final speed = WorkoutCalculator.calculateSpeedKmh(
      distanceKm: _distanceKm,
      durationMinutes: _distanceDurationMinutes.toDouble(),
    );
    final pace = WorkoutCalculator.calculatePaceMinPerKm(
      distanceKm: _distanceKm,
      durationMinutes: _distanceDurationMinutes.toDouble(),
    );
    final dynamicMet = WorkoutCalculator.getDynamicDistanceMet(
      activityName: activity.name,
      speedKmh: speed,
      defaultMet: activity.metValue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Speed, Pace & MET Chips
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Chip(
              avatar: const Icon(Icons.speed, size: 16),
              label: Text('Speed: ${speed.toStringAsFixed(1)} km/h'),
            ),
            Chip(
              avatar: const Icon(Icons.av_timer, size: 16),
              label: Text('Pace: ${pace.toStringAsFixed(1)} min/km'),
            ),
            Chip(
              avatar: const Icon(Icons.bolt, size: 16),
              label: Text('MET: ${dynamicMet.toStringAsFixed(1)}'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Distance Stepper / Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Distance:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '${_distanceKm.toStringAsFixed(2)} km',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _distanceKm.clamp(0.5, 30.0),
          min: 0.5,
          max: 30.0,
          divisions: 59,
          label: '${_distanceKm.toStringAsFixed(1)} km',
          onChanged: (val) {
            setState(() => _distanceKm = double.parse(val.toStringAsFixed(2)));
          },
        ),

        // Quick Distance chips
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [1.0, 3.0, 5.0, 10.0].map((d) {
            final isSelected = (_distanceKm - d).abs() < 0.1;
            return ChoiceChip(
              label: Text('${d.toInt()} km'),
              selected: isSelected,
              onSelected: (sel) {
                if (sel) setState(() => _distanceKm = d);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // Duration Stepper / Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Duration:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '$_distanceDurationMinutes minutes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _distanceDurationMinutes.toDouble(),
          min: 5,
          max: 180,
          divisions: 35,
          label: '$_distanceDurationMinutes mins',
          onChanged: (val) {
            setState(() => _distanceDurationMinutes = val.round());
          },
        ),
      ],
    );
  }

  // ─── MODE 2 BUILDER: STRENGTH ───
  Widget _buildStrengthForm(ThemeData theme, ColorScheme colorScheme) {
    final activeMinutes = WorkoutCalculator.calculateStrengthActiveTimeMinutes(
      sets: _sets,
      reps: _reps,
    );
    final restMinutes = WorkoutCalculator.calculateStrengthRestTimeMinutes(
      sets: _sets,
      restSeconds: _restSeconds,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Active vs Rest Time
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Chip(
              avatar: const Icon(Icons.flash_on, size: 16),
              label: Text('Active: ${activeMinutes.toStringAsFixed(1)} min'),
            ),
            Chip(
              avatar: const Icon(Icons.airline_seat_recline_normal, size: 16),
              label: Text('Rest: ${restMinutes.toStringAsFixed(1)} min'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Sets and Reps Counter
        Row(
          children: [
            Expanded(
              child: _NumericCounter(
                label: 'Sets',
                value: _sets,
                min: 1,
                max: 20,
                onChanged: (v) => setState(() => _sets = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumericCounter(
                label: 'Reps / Set',
                value: _reps,
                min: 1,
                max: 100,
                onChanged: (v) => setState(() => _reps = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Load Weight Stepper (optional for bodyweight)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Weight (kg):',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              _weightLiftedKg == 0 ? 'Bodyweight' : '$_weightLiftedKg kg',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _weightLiftedKg.clamp(0.0, 150.0),
          min: 0,
          max: 150,
          divisions: 30,
          label: '${_weightLiftedKg.toStringAsFixed(0)} kg',
          onChanged: (val) {
            setState(() => _weightLiftedKg = val.roundToDouble());
          },
        ),

        // Rest Time Interval Selection
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Rest Between Sets:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${_restSeconds}s',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [30, 45, 60, 90, 120].map((s) {
            final isSelected = _restSeconds == s;
            return ChoiceChip(
              label: Text('${s}s'),
              selected: isSelected,
              onSelected: (sel) {
                if (sel) setState(() => _restSeconds = s);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── MODE 3 BUILDER: ROUNDS ───
  Widget _buildRoundsForm(ThemeData theme, ColorScheme colorScheme) {
    if (_isJumpRope) {
      // Jump Rope Skips Mode
      final estMinutes =
          WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Skips Count:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              Text(
                '$_skipsCount skips (~$estMinutes min)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _skipsCount.toDouble().clamp(100.0, 3000.0),
            min: 100,
            max: 3000,
            divisions: 29,
            label: '$_skipsCount skips',
            onChanged: (val) {
              setState(() => _skipsCount = val.round());
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [300, 500, 1000, 1500].map((skips) {
              final isSelected = _skipsCount == skips;
              return ChoiceChip(
                label: Text('$skips'),
                selected: isSelected,
                onSelected: (sel) {
                  if (sel) setState(() => _skipsCount = skips);
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    // Sports / Rounds Mode
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Intensity selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Intensity:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'casual', label: Text('Casual (4.5)')),
                ButtonSegment(
                  value: 'competitive',
                  label: Text('Match (7.0)'),
                ),
              ],
              selected: {_sportsIntensity},
              onSelectionChanged: (val) {
                setState(() => _sportsIntensity = val.first);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Rounds and Round Duration Counters
        Row(
          children: [
            Expanded(
              child: _NumericCounter(
                label: 'Rounds / Sets',
                value: _roundsCount,
                min: 1,
                max: 15,
                onChanged: (v) => setState(() => _roundsCount = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumericCounter(
                label: 'Mins / Round',
                value: _roundDurationMinutes.round(),
                min: 1,
                max: 60,
                onChanged: (v) =>
                    setState(() => _roundDurationMinutes = v.toDouble()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NumericCounter extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _NumericCounter({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove, size: 18),
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 18),
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
