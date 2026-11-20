/// Role in Architecture: Domain Model & Engine (Workouts Feature)
/// What it does: Defines ProgramExercise, WorkoutProgramDay, and WorkoutProgramGenerator
/// which adapts the 30-day workout schedules and volume to the user's PAL multiplier.
library;

import 'package:flutter/foundation.dart';
import '../../settings/models/user_profile.dart';
import 'activity_item.dart';
import 'workout_program_templates.dart';

/// Single exercise prescription within a structured workout program.
@immutable
class ProgramExercise {
  final String name;
  final String category; // 'gym', 'calisthenics', 'cardio', 'sports'
  final ExerciseMode mode; // strength, distance, rounds
  final int? sets;
  final int? reps;
  final double? weightKg;
  final double? distanceKm;
  final double? durationMinutes;
  final int? skips;
  final int? rounds;
  final double estimatedCalories;

  const ProgramExercise({
    required this.name,
    required this.category,
    required this.mode,
    this.sets,
    this.reps,
    this.weightKg,
    this.distanceKm,
    this.durationMinutes,
    this.skips,
    this.rounds,
    required this.estimatedCalories,
  });

  /// Returns a scaled copy of this exercise prescription by [factor].
  ProgramExercise scaleVolume(double factor) {
    final scaledSets =
        sets != null ? (sets! * factor).round().clamp(1, 10) : null;
    final scaledReps =
        reps != null ? (reps! * factor).round().clamp(1, 200) : null;
    final scaledDistance = distanceKm != null
        ? double.parse(
            (distanceKm! * factor).clamp(0.5, 50.0).toStringAsFixed(1),
          )
        : null;
    final scaledDuration = durationMinutes != null
        ? double.parse(
            (durationMinutes! * factor).clamp(5.0, 240.0).toStringAsFixed(0),
          )
        : null;
    final scaledSkips =
        skips != null ? (skips! * factor).round().clamp(50, 5000) : null;
    final scaledRounds =
        rounds != null ? (rounds! * factor).round().clamp(1, 20) : null;
    final double calorieFactor = (mode == ExerciseMode.strength &&
            scaledSets != null &&
            scaledReps != null &&
            sets != null &&
            reps != null &&
            sets! > 0 &&
            reps! > 0)
        ? (scaledSets * scaledReps) / (sets! * reps!)
        : factor;
    final scaledCalories = double.parse(
      (estimatedCalories * calorieFactor)
          .clamp(10.0, 2000.0)
          .toStringAsFixed(1),
    );

    return ProgramExercise(
      name: name,
      category: category,
      mode: mode,
      sets: scaledSets,
      reps: scaledReps,
      weightKg: weightKg,
      distanceKm: scaledDistance,
      durationMinutes: scaledDuration,
      skips: scaledSkips,
      rounds: scaledRounds,
      estimatedCalories: scaledCalories,
    );
  }

  String get summaryLabel {
    switch (mode) {
      case ExerciseMode.strength:
        final w = weightKg != null && weightKg! > 0 ? ' @ ${weightKg}kg' : '';
        final unit = name.toLowerCase().contains('plank') ? 'sec' : 'reps';
        return '$sets sets × $reps $unit$w';
      case ExerciseMode.distance:
        final d =
            distanceKm != null ? '${distanceKm!.toStringAsFixed(1)} km' : '';
        final m = durationMinutes != null
            ? ' (${durationMinutes!.toStringAsFixed(0)}m)'
            : '';
        return '$d$m';
      case ExerciseMode.rounds:
        if (skips != null && skips! > 0) {
          return '$skips skips';
        }
        return '$rounds rounds';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'mode': mode.name,
      'sets': sets,
      'reps': reps,
      'weight_kg': weightKg,
      'distance_km': distanceKm,
      'duration_minutes': durationMinutes,
      'skips': skips,
      'rounds': rounds,
      'estimated_calories': estimatedCalories,
    };
  }

  factory ProgramExercise.fromMap(Map<String, dynamic> map) {
    return ProgramExercise(
      name: map['name'] as String? ?? '',
      category: map['category'] as String? ?? 'gym',
      mode: ExerciseMode.fromKey(map['mode'] as String?),
      sets: (map['sets'] as num?)?.toInt(),
      reps: (map['reps'] as num?)?.toInt(),
      weightKg: (map['weight_kg'] as num?)?.toDouble(),
      distanceKm: (map['distance_km'] as num?)?.toDouble(),
      durationMinutes: (map['duration_minutes'] as num?)?.toDouble(),
      skips: (map['skips'] as num?)?.toInt(),
      rounds: (map['rounds'] as num?)?.toInt(),
      estimatedCalories: (map['estimated_calories'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Day structure in the 30-Day Progressive Program.
@immutable
class WorkoutProgramDay {
  final int dayNumber; // 1 to 30
  final String title;
  final String focus; // 'muscle', 'stamina', 'balanced'
  final bool isRestDay;
  final List<ProgramExercise> exercises;
  final String tips;

  const WorkoutProgramDay({
    required this.dayNumber,
    required this.title,
    required this.focus,
    this.isRestDay = false,
    this.exercises = const <ProgramExercise>[],
    required this.tips,
  });

  double get estimatedTotalCalories =>
      exercises.fold(0.0, (sum, ex) => sum + ex.estimatedCalories);

  double get estimatedDurationMinutes {
    double total = 0.0;
    for (final ex in exercises) {
      if (ex.durationMinutes != null) {
        total += ex.durationMinutes!;
      } else if (ex.mode == ExerciseMode.strength &&
          ex.sets != null &&
          ex.reps != null) {
        total += WorkoutCalculator.calculateStrengthTotalDurationMinutes(
          sets: ex.sets!,
          reps: ex.reps!,
          restSeconds: 60,
        );
      } else if (ex.skips != null) {
        total += WorkoutCalculator.calculateJumpRopeDurationMinutes(ex.skips!);
      } else if (ex.rounds != null) {
        total += ex.rounds! * 3.0;
      }
    }
    return double.parse(total.toStringAsFixed(0));
  }
}

/// Structured 30-day program generator tailored to the user's fitness goal and PAL.
class WorkoutProgramGenerator {
  WorkoutProgramGenerator._();

  static const Set<int> _kSedentaryRestDays = {
    2, 4, 6, 7, 9, 11, 13, 14, 16, 18, 20, 21, 23, 25, 27, 28, 30,
  };

  static const Set<int> _kLightlyActiveRestDays = {
    3, 6, 7, 10, 13, 14, 17, 20, 21, 24, 27, 28,
  };

  static const Set<int> _kModerateRestDays = {
    4, 7, 11, 14, 18, 21, 25, 28,
  };

  static const Set<int> _kVeryActiveRestDays = {
    7, 14, 21, 28,
  };

  static ActivityLevel resolveActivityLevel(
    ActivityLevel? level,
    double? palMultiplier,
  ) {
    if (palMultiplier != null) {
      if (palMultiplier <= 1.25) return ActivityLevel.sedentary;
      if (palMultiplier <= 1.45) return ActivityLevel.lightlyActive;
      if (palMultiplier <= 1.65) return ActivityLevel.moderatelyActive;
      return ActivityLevel.veryActive;
    }
    return level ?? ActivityLevel.moderatelyActive;
  }

  static Set<int> restDaysForPal(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return _kSedentaryRestDays;
      case ActivityLevel.lightlyActive:
        return _kLightlyActiveRestDays;
      case ActivityLevel.moderatelyActive:
        return _kModerateRestDays;
      case ActivityLevel.veryActive:
        return _kVeryActiveRestDays;
    }
  }

  static double volumeMultiplierForPal(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 0.65;
      case ActivityLevel.lightlyActive:
        return 0.85;
      case ActivityLevel.moderatelyActive:
        return 1.0;
      case ActivityLevel.veryActive:
        return 1.25;
    }
  }

  static String palAdaptationBadgeLabel(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 'Paced for Sedentary • 3 days/wk';
      case ActivityLevel.lightlyActive:
        return 'Paced for Lightly Active • 4 days/wk';
      case ActivityLevel.moderatelyActive:
        return 'Paced for Moderate • 5 days/wk';
      case ActivityLevel.veryActive:
        return 'Paced for Very Active • 6 days/wk';
    }
  }

  static List<WorkoutProgramDay> generate30DayProgram(
    FitnessGoal goal, {
    ActivityLevel activityLevel = ActivityLevel.moderatelyActive,
    double? palMultiplier,
  }) {
    final effectiveLevel = resolveActivityLevel(activityLevel, palMultiplier);
    final List<WorkoutProgramDay> baseDays;
    switch (goal) {
      case FitnessGoal.weightGain:
        baseDays = buildMuscleProgramTemplate();
        break;
      case FitnessGoal.weightLoss:
        baseDays = buildStaminaProgramTemplate();
        break;
      case FitnessGoal.maintenance:
        baseDays = buildBalancedProgramTemplate();
        break;
    }
    return _adaptProgramToPal(baseDays, goal, effectiveLevel);
  }

  static List<WorkoutProgramDay> _adaptProgramToPal(
    List<WorkoutProgramDay> baseDays,
    FitnessGoal goal,
    ActivityLevel level,
  ) {
    final restDays = restDaysForPal(level);
    final factor = volumeMultiplierForPal(level);

    return baseDays.map((day) {
      if (restDays.contains(day.dayNumber)) {
        return WorkoutProgramDay(
          dayNumber: day.dayNumber,
          title: 'Scheduled Recovery & Mobility',
          focus: day.focus,
          isRestDay: true,
          exercises: const <ProgramExercise>[],
          tips:
              'Scheduled recovery day for ${palAdaptationBadgeLabel(level).toLowerCase()}. Stretch, hydrate, and recharge (0 kcal).',
        );
      }

      // Ensure any active day has active exercises even if the raw template marked it rest/empty.
      final rawExercises = (day.exercises.isNotEmpty && !day.isRestDay)
          ? day.exercises
          : _fallbackActiveExercisesForDay(day.dayNumber, goal, day.focus);

      final title = (day.isRestDay || day.exercises.isEmpty)
          ? _fallbackActiveTitleForGoal(goal)
          : day.title;

      final adaptedExercises = rawExercises
          .map((ex) => _adaptExerciseToPal(ex, level, factor))
          .toList(growable: false);

      return WorkoutProgramDay(
        dayNumber: day.dayNumber,
        title: title,
        focus: day.focus,
        isRestDay: false,
        exercises: adaptedExercises,
        tips: day.tips,
      );
    }).toList(growable: false);
  }

  static String _fallbackActiveTitleForGoal(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.weightGain:
        return 'Hypertrophy Accessory & Core Conditioning';
      case FitnessGoal.weightLoss:
        return 'Aerobic Endurance & Steady Cardio';
      case FitnessGoal.maintenance:
        return 'Functional Mobility & Core Conditioning';
    }
  }

  static List<ProgramExercise> _fallbackActiveExercisesForDay(
    int dayNumber,
    FitnessGoal goal,
    String focus,
  ) {
    final week = ((dayNumber - 1) ~/ 7) + 1;
    switch (goal) {
      case FitnessGoal.weightGain:
        return [
          ProgramExercise(
            name: 'Standard Push-ups',
            category: 'calisthenics',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 10 + week,
            estimatedCalories: 65.0,
          ),
          ProgramExercise(
            name: 'Dumbbell Bicep Curls',
            category: 'gym',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 12,
            weightKg: 10.0 + (week * 1.0),
            estimatedCalories: 75.0,
          ),
          const ProgramExercise(
            name: 'Core Plank',
            category: 'calisthenics',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 45,
            estimatedCalories: 55.0,
          ),
        ];
      case FitnessGoal.weightLoss:
        return [
          ProgramExercise(
            name: 'Outdoor Running',
            category: 'cardio',
            mode: ExerciseMode.distance,
            distanceKm: 3.0 + (week * 0.5),
            durationMinutes: 22.0 + (week * 2.0),
            estimatedCalories: 195.0 + (week * 15.0),
          ),
        ];
      case FitnessGoal.maintenance:
        return [
          ProgramExercise(
            name: 'Standard Push-ups',
            category: 'calisthenics',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 12 + week,
            estimatedCalories: 70.0,
          ),
          ProgramExercise(
            name: 'Bodyweight Air Squats',
            category: 'calisthenics',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 16 + week,
            estimatedCalories: 80.0,
          ),
          const ProgramExercise(
            name: 'Core Plank',
            category: 'calisthenics',
            mode: ExerciseMode.strength,
            sets: 3,
            reps: 45,
            estimatedCalories: 60.0,
          ),
        ];
    }
  }

  static ProgramExercise _adaptExerciseToPal(
    ProgramExercise ex,
    ActivityLevel level,
    double factor,
  ) {
    if (level == ActivityLevel.moderatelyActive) {
      return ex;
    }

    if (ex.mode == ExerciseMode.distance) {
      final isRun = ex.name.toLowerCase().contains('run');
      if (isRun) {
        if (level == ActivityLevel.sedentary) {
          return const ProgramExercise(
            name: 'Brisk Walking',
            category: 'cardio',
            mode: ExerciseMode.distance,
            distanceKm: 1.5,
            durationMinutes: 18.0,
            estimatedCalories: 95.0,
          );
        }
        if (level == ActivityLevel.lightlyActive) {
          return const ProgramExercise(
            name: 'Light Jog / Brisk Walk',
            category: 'cardio',
            mode: ExerciseMode.distance,
            distanceKm: 2.5,
            durationMinutes: 20.0,
            estimatedCalories: 140.0,
          );
        }
      }
      // Non-running distance exercises (Bike, Rowing, Cycling) & Very active (1.25x)
      return ex.scaleVolume(factor);
    }

    if (ex.mode == ExerciseMode.strength) {
      final lower = ex.name.toLowerCase();
      int targetSets = ex.sets ?? 3;
      int targetReps = ex.reps ?? 10;

      if (level == ActivityLevel.sedentary) {
        targetSets = 2;
        if (lower.contains('push-up') && targetReps == 12) {
          targetReps = 8;
        } else if (lower.contains('squat') && targetReps == 17) {
          targetReps = 10;
        } else if (lower.contains('plank') && targetReps == 45) {
          targetReps = 25;
        } else {
          targetReps = (targetReps * factor).round().clamp(4, 60);
        }
      } else if (level == ActivityLevel.lightlyActive) {
        targetSets = 3;
        if (lower.contains('push-up') && targetReps == 12) {
          targetReps = 10;
        } else {
          targetReps = (targetReps * factor).round().clamp(5, 90);
        }
      } else if (level == ActivityLevel.veryActive) {
        targetSets = targetSets < 4 ? 4 : targetSets;
        targetReps = (targetReps * factor).round().clamp(4, 120);
      }

      final baseSets = (ex.sets ?? 3).clamp(1, 10);
      final baseReps = (ex.reps ?? 10).clamp(1, 120);
      final workRatio = (targetSets * targetReps) / (baseSets * baseReps);
      final scaledCalories = double.parse(
        (ex.estimatedCalories * workRatio)
            .clamp(15.0, 1000.0)
            .toStringAsFixed(1),
      );

      return ProgramExercise(
        name: ex.name,
        category: ex.category,
        mode: ex.mode,
        sets: targetSets,
        reps: targetReps,
        weightKg: ex.weightKg,
        estimatedCalories: scaledCalories,
      );
    }

    return ex.scaleVolume(factor);
  }
}
