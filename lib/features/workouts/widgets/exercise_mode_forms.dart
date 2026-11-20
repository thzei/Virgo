/// Role in Architecture: Presentation UI — Workout Mode Form Builders
///
/// What it does: Provides dedicated sub-forms for each tracking mode inside the
/// exercise logging modal: Yoga & Mobility, Distance, Strength, and Rounds/Jump Rope.
library;

import 'package:flutter/material.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/glass_segmented_control.dart';
import '../models/activity_item.dart';
import 'workout_ui_helpers.dart';

/// Compact glass badge reminding users bodyweight exercises inherit profile weight.
class BodyweightStatusRow extends StatelessWidget {
  final double profileWeightKg;

  const BodyweightStatusRow({super.key, required this.profileWeightKg});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return CustomPaint(
      foregroundPainter: SpecularRimPainter(
        borderRadius: BorderRadius.circular(12),
        isDark: isDark,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.monitor_weight_outlined,
              size: 16,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Bodyweight • ${profileWeightKg.toStringAsFixed(1)} kg (From Profile)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flow-intensity & session-duration inputs for Yoga, Mobility, and Pilates.
class YogaMobilityForm extends StatelessWidget {
  final double yogaMet;
  final int durationMinutes;
  final ValueChanged<double> onYogaMetChanged;
  final ValueChanged<int> onDurationChanged;

  const YogaMobilityForm({
    super.key,
    required this.yogaMet,
    required this.durationMinutes,
    required this.onYogaMetChanged,
    required this.onDurationChanged,
  });

  static const _intensityPresets = <MapEntry<String, double>>[
    MapEntry('Gentle (2.5)', 2.5),
    MapEntry('Flow (3.3)', 3.3),
    MapEntry('Power (4.0)', 4.0),
  ];

  static const _durationPresets = [15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Flow Intensity:',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < _intensityPresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GlassHighlightCard(
                  label: _intensityPresets[i].key,
                  isSelected: (yogaMet - _intensityPresets[i].value).abs() < 0.1,
                  onTap: () => onYogaMetChanged(_intensityPresets[i].value),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Session Duration:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            Text(
              '$durationMinutes mins',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: durationMinutes.toDouble().clamp(5.0, 120.0),
          min: 5,
          max: 120,
          divisions: 23,
          label: '$durationMinutes mins',
          onChanged: (val) => onDurationChanged(val.round()),
        ),
        Row(
          children: [
            for (int i = 0; i < _durationPresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GlassHighlightCard(
                  label: '${_durationPresets[i]}m',
                  isSelected: durationMinutes == _durationPresets[i],
                  onTap: () => onDurationChanged(_durationPresets[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Speed/pace live pills plus Distance (km) and Duration (min) controls.
class DistanceModeForm extends StatelessWidget {
  final double distanceKm;
  final int durationMinutes;
  final ValueChanged<double> onDistanceChanged;
  final ValueChanged<int> onDurationChanged;

  const DistanceModeForm({
    super.key,
    required this.distanceKm,
    required this.durationMinutes,
    required this.onDistanceChanged,
    required this.onDurationChanged,
  });

  static const _distancePresets = [1.0, 3.0, 5.0, 10.0];
  static const _durationPresets = [15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final speed = WorkoutCalculator.calculateSpeedKmh(
      distanceKm: distanceKm,
      durationMinutes: durationMinutes.toDouble(),
    );
    final pace = WorkoutCalculator.calculatePaceMinPerKm(
      distanceKm: distanceKm,
      durationMinutes: durationMinutes.toDouble(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CustomPaint(
                foregroundPainter: SpecularRimPainter(
                  borderRadius: BorderRadius.circular(12),
                  isDark: isDark,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.speed, size: 16, color: colorScheme.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Speed: ${speed.toStringAsFixed(1)} km/h',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomPaint(
                foregroundPainter: SpecularRimPainter(
                  borderRadius: BorderRadius.circular(12),
                  isDark: isDark,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.av_timer,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Pace: ${pace.toStringAsFixed(1)} min/km',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Distance:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '${distanceKm.toStringAsFixed(2)} km',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: distanceKm.clamp(0.5, 30.0),
          min: 0.5,
          max: 30.0,
          divisions: 59,
          label: '${distanceKm.toStringAsFixed(1)} km',
          onChanged: (val) =>
              onDistanceChanged(double.parse(val.toStringAsFixed(2))),
        ),
        Row(
          children: [
            for (int i = 0; i < _distancePresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GlassHighlightCard(
                  label: '${_distancePresets[i].toInt()} km',
                  isSelected: (distanceKm - _distancePresets[i]).abs() < 0.1,
                  onTap: () => onDistanceChanged(_distancePresets[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Duration:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '$durationMinutes minutes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: durationMinutes.toDouble(),
          min: 5,
          max: 180,
          divisions: 175,
          label: '$durationMinutes mins',
          onChanged: (val) => onDurationChanged(val.round()),
        ),
        Row(
          children: [
            for (int i = 0; i < _durationPresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GlassHighlightCard(
                  label: '${_durationPresets[i]}m',
                  isSelected: durationMinutes == _durationPresets[i],
                  onTap: () => onDurationChanged(_durationPresets[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Sets, reps, optional external weight, and rest-interval controls for Strength.
class StrengthModeForm extends StatelessWidget {
  final int sets;
  final int reps;
  final double weightLiftedKg;
  final int restSeconds;
  final bool isBodyweight;
  final ValueChanged<int> onSetsChanged;
  final ValueChanged<int> onRepsChanged;
  final ValueChanged<double> onWeightChanged;
  final ValueChanged<int> onRestChanged;

  const StrengthModeForm({
    super.key,
    required this.sets,
    required this.reps,
    required this.weightLiftedKg,
    required this.restSeconds,
    required this.isBodyweight,
    required this.onSetsChanged,
    required this.onRepsChanged,
    required this.onWeightChanged,
    required this.onRestChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeMinutes = WorkoutCalculator.calculateStrengthActiveTimeMinutes(
      sets: sets,
      reps: reps,
    );
    final restMinutes = WorkoutCalculator.calculateStrengthRestTimeMinutes(
      sets: sets,
      restSeconds: restSeconds,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 8,
          runSpacing: 8,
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

        Row(
          children: [
            Expanded(
              child: NumericCounter(
                label: 'Sets',
                value: sets,
                min: 1,
                max: 20,
                onChanged: onSetsChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NumericCounter(
                label: 'Reps / Set',
                value: reps,
                min: 1,
                max: 100,
                onChanged: onRepsChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (!isBodyweight) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'External Weight (kg):',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${weightLiftedKg.toStringAsFixed(1)} kg',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: weightLiftedKg.clamp(0.0, 150.0),
            min: 0,
            max: 150,
            divisions: 30,
            label: '${weightLiftedKg.toStringAsFixed(0)} kg',
            onChanged: (val) => onWeightChanged(val.roundToDouble()),
          ),
        ],

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Rest Between Sets:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${restSeconds}s',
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
            return ChoiceChip(
              showCheckmark: false,
              label: Text('${s}s'),
              selected: restSeconds == s,
              onSelected: (sel) {
                if (sel) onRestChanged(s);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Skip counter (for Jump Rope) or match intensity + rounds counters for Sports.
class RoundsModeForm extends StatelessWidget {
  final bool isJumpRope;
  final int skipsCount;
  final int roundsCount;
  final double roundDurationMinutes;
  final String sportsIntensity;
  final ValueChanged<int> onSkipsChanged;
  final ValueChanged<int> onRoundsChanged;
  final ValueChanged<double> onRoundDurationChanged;
  final ValueChanged<String> onIntensityChanged;

  const RoundsModeForm({
    super.key,
    required this.isJumpRope,
    required this.skipsCount,
    required this.roundsCount,
    required this.roundDurationMinutes,
    required this.sportsIntensity,
    required this.onSkipsChanged,
    required this.onRoundsChanged,
    required this.onRoundDurationChanged,
    required this.onIntensityChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isJumpRope) {
      final estMinutes =
          WorkoutCalculator.calculateJumpRopeDurationMinutes(skipsCount);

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
                '$skipsCount skips (~$estMinutes min)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: skipsCount.toDouble().clamp(100.0, 3000.0),
            min: 100,
            max: 3000,
            divisions: 29,
            label: '$skipsCount skips',
            onChanged: (val) => onSkipsChanged(val.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [300, 500, 1000, 1500].map((skips) {
              return ChoiceChip(
                showCheckmark: false,
                label: Text('$skips'),
                selected: skipsCount == skips,
                onSelected: (sel) {
                  if (sel) onSkipsChanged(skips);
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Intensity:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LiquidGlassSegmentedControl<String>(
                selectedValue: sportsIntensity,
                segments: const [
                  GlassSegment(value: 'casual', label: 'Casual (4.5)'),
                  GlassSegment(
                    value: 'competitive',
                    label: 'Match (7.0)',
                  ),
                ],
                onValueChanged: onIntensityChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: NumericCounter(
                label: 'Rounds / Sets',
                value: roundsCount,
                min: 1,
                max: 15,
                onChanged: onRoundsChanged,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NumericCounter(
                label: 'Mins / Round',
                value: roundDurationMinutes.round(),
                min: 1,
                max: 60,
                onChanged: (v) => onRoundDurationChanged(v.toDouble()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
