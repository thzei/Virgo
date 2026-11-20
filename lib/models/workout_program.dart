import 'package:flutter/foundation.dart';
import 'activity_item.dart';
import 'user_profile.dart';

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
    final scaledSets = sets != null
        ? (sets! * factor).round().clamp(1, 10)
        : null;
    final scaledReps = reps != null
        ? (reps! * factor).round().clamp(1, 200)
        : null;
    final scaledDistance = distanceKm != null
        ? double.parse((distanceKm! * factor).clamp(0.5, 50.0).toStringAsFixed(1))
        : null;
    final scaledDuration = durationMinutes != null
        ? double.parse((durationMinutes! * factor).clamp(5.0, 240.0).toStringAsFixed(0))
        : null;
    final scaledSkips = skips != null
        ? (skips! * factor).round().clamp(50, 5000)
        : null;
    final scaledRounds = rounds != null
        ? (rounds! * factor).round().clamp(1, 20)
        : null;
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
      (estimatedCalories * calorieFactor).clamp(10.0, 2000.0).toStringAsFixed(1),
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
        final d = distanceKm != null ? '${distanceKm!.toStringAsFixed(1)} km' : '';
        final m = durationMinutes != null ? ' (${durationMinutes!.toStringAsFixed(0)}m)' : '';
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
        baseDays = _generateMuscleProgram();
        break;
      case FitnessGoal.weightLoss:
        baseDays = _generateStaminaProgram();
        break;
      case FitnessGoal.maintenance:
        baseDays = _generateBalancedProgram();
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

      // Ensure any active day has active exercises even if the raw template marked it rest/empty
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
        (ex.estimatedCalories * workRatio).clamp(15.0, 1000.0).toStringAsFixed(1),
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

    // ExerciseMode.rounds
    return ex.scaleVolume(factor);
  }

  // ─── 1. MUSCLE FOCUS (4-Day Split with Progressive Overload) ───
  static List<WorkoutProgramDay> _generateMuscleProgram() {
    final days = <WorkoutProgramDay>[];

    for (int day = 1; day <= 30; day++) {
      final week = ((day - 1) ~/ 7) + 1; // 1 to 5
      final dayOfWeek = ((day - 1) % 7) + 1; // 1 to 7

      // Weekly progression multiplier for reps and sets
      final int baseSets = week <= 2 ? 3 : 4;
      final int baseReps = 8 + (week * 2).clamp(0, 4); // 10, 12, 12, 12

      if (day == 29) {
        // Milestone PR Test
        days.add(
          const WorkoutProgramDay(
            dayNumber: 29,
            title: 'Strength Benchmark Test & Max Effort',
            focus: 'muscle',
            tips: 'Test your strength improvements safely. Record top sets with good form.',
            exercises: [
              ProgramExercise(
                name: 'Flat Bench Press',
                category: 'gym',
                mode: ExerciseMode.strength,
                sets: 3,
                reps: 5,
                weightKg: 60.0,
                estimatedCalories: 120.0,
              ),
              ProgramExercise(
                name: 'Barbell Squat',
                category: 'gym',
                mode: ExerciseMode.strength,
                sets: 3,
                reps: 5,
                weightKg: 70.0,
                estimatedCalories: 150.0,
              ),
              ProgramExercise(
                name: 'Barbell Deadlift',
                category: 'gym',
                mode: ExerciseMode.strength,
                sets: 3,
                reps: 5,
                weightKg: 80.0,
                estimatedCalories: 160.0,
              ),
            ],
          ),
        );
      } else if (day == 30) {
        // Recovery & Mobility Celebration
        days.add(
          const WorkoutProgramDay(
            dayNumber: 30,
            title: '30-Day Completion & Recovery Walk',
            focus: 'muscle',
            isRestDay: true,
            tips: 'Congratulations on completing 30 days! Rest and celebrate your muscle gains.',
            exercises: [
              ProgramExercise(
                name: 'Brisk Walking',
                category: 'cardio',
                mode: ExerciseMode.distance,
                distanceKm: 3.0,
                durationMinutes: 30.0,
                estimatedCalories: 130.0,
              ),
            ],
          ),
        );
      } else {
        switch (dayOfWeek) {
          case 1:
            // Upper Push
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Upper Body Push (Chest, Shoulders & Triceps)',
                focus: 'muscle',
                tips: 'Keep elbows tucked at 45 degrees. Squeeze your pecs and triceps at top.',
                exercises: [
                  ProgramExercise(
                    name: 'Flat Bench Press',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps,
                    weightKg: 40.0 + (week * 2.5),
                    estimatedCalories: 110.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Overhead Press',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps,
                    weightKg: 25.0 + (week * 2.0),
                    estimatedCalories: 95.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Tricep Pushdown',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps + 2,
                    weightKg: 20.0 + (week * 2.5),
                    estimatedCalories: 85.0 + (week * 10),
                  ),
                ],
              ),
            );
            break;

          case 2:
            // Lower Body Quad & Hamstring Dominant
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Lower Body Strength & Power',
                focus: 'muscle',
                tips: 'Hit parallel depth on squats with chest upright. Brace your core tightly.',
                exercises: [
                  ProgramExercise(
                    name: 'Barbell Squat',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps,
                    weightKg: 50.0 + (week * 2.5),
                    estimatedCalories: 130.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Leg Press',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps,
                    weightKg: 80.0 + (week * 5.0),
                    estimatedCalories: 120.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Walking Lunges',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 12,
                    estimatedCalories: 90.0,
                  ),
                ],
              ),
            );
            break;

          case 3:
            // Active Recovery / Light Walk
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Active Recovery & Aerobic Flush',
                focus: 'muscle',
                isRestDay: true,
                tips: 'Hydrate well and foam roll sore legs. Light walk helps lactic acid clearance.',
                exercises: const [
                  ProgramExercise(
                    name: 'Brisk Walking',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: 2.5,
                    durationMinutes: 25.0,
                    estimatedCalories: 110.0,
                  ),
                ],
              ),
            );
            break;

          case 4:
            // Upper Pull (Back & Biceps)
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Upper Body Pull (Lats, Traps & Biceps)',
                focus: 'muscle',
                tips: 'Drive with your elbows and retract scapulae. Squeeze bicep at peak contraction.',
                exercises: [
                  ProgramExercise(
                    name: 'Barbell Deadlift',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps - 2,
                    weightKg: 60.0 + (week * 2.5),
                    estimatedCalories: 140.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Lat Pulldown',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps,
                    weightKg: 35.0 + (week * 2.5),
                    estimatedCalories: 100.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Dumbbell Bicep Curls',
                    category: 'gym',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: baseReps + 2,
                    weightKg: 10.0 + (week * 1.0),
                    estimatedCalories: 80.0 + (week * 10),
                  ),
                ],
              ),
            );
            break;

          case 5:
            // Functional Core, Dips & Calisthenics Volume
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Core Stability & Calisthenics Pump',
                focus: 'muscle',
                tips: 'Hold solid hollow body posture on planks and slow eccentric on dips.',
                exercises: [
                  ProgramExercise(
                    name: 'Dips',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: baseSets,
                    reps: 8 + week,
                    estimatedCalories: 95.0,
                  ),
                  ProgramExercise(
                    name: 'Pull-ups',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 6 + week,
                    estimatedCalories: 105.0,
                  ),
                  const ProgramExercise(
                    name: 'Core Plank',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 60, // 60 seconds
                    estimatedCalories: 75.0,
                  ),
                ],
              ),
            );
            break;

          case 6:
          case 7:
            // Rest Days
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: dayOfWeek == 6 ? 'Deep Rest & Protein Recharge' : 'Full Rest & Week Prep',
                focus: 'muscle',
                isRestDay: true,
                tips: 'Muscle protein synthesis happens during rest. Sleep 7-8 hours.',
                exercises: const [],
              ),
            );
            break;
        }
      }
    }

    return days;
  }

  // ─── 2. STAMINA FOCUS (Running & Cardio Progression) ───
  static List<WorkoutProgramDay> _generateStaminaProgram() {
    final days = <WorkoutProgramDay>[];

    for (int day = 1; day <= 30; day++) {
      final week = ((day - 1) ~/ 7) + 1;
      final dayOfWeek = ((day - 1) % 7) + 1;

      final double baseKm = (3.0 + (week * 0.75)).clamp(3.0, 10.0);
      final double longRunKm = (4.5 + (week * 1.25)).clamp(4.5, 12.0);

      if (day == 29) {
        days.add(
          const WorkoutProgramDay(
            dayNumber: 29,
            title: '10km Endurance Milestone Test',
            focus: 'stamina',
            tips: 'Pace yourself in Zone 3/4. Steady cadence of 160-170 spm.',
            exercises: [
              ProgramExercise(
                name: 'Outdoor Running',
                category: 'cardio',
                mode: ExerciseMode.distance,
                distanceKm: 10.0,
                durationMinutes: 60.0,
                estimatedCalories: 620.0,
              ),
            ],
          ),
        );
      } else if (day == 30) {
        days.add(
          const WorkoutProgramDay(
            dayNumber: 30,
            title: 'Victory Recovery Walk & Stretch',
            focus: 'stamina',
            isRestDay: true,
            tips: 'You conquered the 30-day stamina challenge! Excellent VO2 max gains.',
            exercises: [
              ProgramExercise(
                name: 'Brisk Walking',
                category: 'cardio',
                mode: ExerciseMode.distance,
                distanceKm: 2.5,
                durationMinutes: 25.0,
                estimatedCalories: 105.0,
              ),
            ],
          ),
        );
      } else {
        switch (dayOfWeek) {
          case 1:
            // Aerobic Base Run
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Aerobic Base Foundation Run',
                focus: 'stamina',
                tips: 'Keep conversational pace. Heart rate around Zone 2 (65-75% max HR).',
                exercises: [
                  ProgramExercise(
                    name: 'Outdoor Running',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: baseKm,
                    durationMinutes: baseKm * 6.5,
                    estimatedCalories: baseKm * 62.0,
                  ),
                ],
              ),
            );
            break;

          case 2:
            // Cross-training: Rowing or Bike
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Cardio Cross-Training & Low-Impact Flush',
                focus: 'stamina',
                tips: 'Stationary bike or rowing machine minimizes joint impact while elevating VO2 max.',
                exercises: [
                  ProgramExercise(
                    name: week.isOdd ? 'Stationary Bike' : 'Rowing Machine',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: 8.0 + (week * 2.0),
                    durationMinutes: 30.0 + (week * 2.0),
                    estimatedCalories: 220.0 + (week * 20),
                  ),
                ],
              ),
            );
            break;

          case 3:
            // Recovery Walk
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Active Aerobic Recovery Walk',
                focus: 'stamina',
                isRestDay: true,
                tips: 'Gentle walk to facilitate recovery without taxing glycogen stores.',
                exercises: const [
                  ProgramExercise(
                    name: 'Brisk Walking',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: 3.0,
                    durationMinutes: 30.0,
                    estimatedCalories: 125.0,
                  ),
                ],
              ),
            );
            break;

          case 4:
            // Tempo / Interval Workout
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Tempo Threshold Run & Intervals',
                focus: 'stamina',
                tips: 'Push your lactate threshold with sustained fast cadence intervals.',
                exercises: [
                  ProgramExercise(
                    name: 'Treadmill Run',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: (baseKm * 0.9).clamp(3.0, 7.5),
                    durationMinutes: baseKm * 5.5,
                    estimatedCalories: baseKm * 68.0,
                  ),
                ],
              ),
            );
            break;

          case 5:
            // Sports or Jump Rope Circuit
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Agility, Jump Rope & Sports Match',
                focus: 'stamina',
                tips: 'Fast footwork enhances neuromuscular coordination and high caloric burn.',
                exercises: [
                  ProgramExercise(
                    name: 'Jump Rope',
                    category: 'sports',
                    mode: ExerciseMode.rounds,
                    skips: 400 + (week * 100),
                    estimatedCalories: 130.0 + (week * 20),
                  ),
                  const ProgramExercise(
                    name: 'Badminton (Match/Casual)',
                    category: 'sports',
                    mode: ExerciseMode.rounds,
                    rounds: 3,
                    durationMinutes: 30.0,
                    estimatedCalories: 190.0,
                  ),
                ],
              ),
            );
            break;

          case 6:
            // Weekly Long Run
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Weekly Long Progressive Run',
                focus: 'stamina',
                tips: 'Your weekly cornerstone endurance builder. Take water and maintain smooth rhythm.',
                exercises: [
                  ProgramExercise(
                    name: 'Outdoor Running',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: longRunKm,
                    durationMinutes: longRunKm * 6.5,
                    estimatedCalories: longRunKm * 65.0,
                  ),
                ],
              ),
            );
            break;

          case 7:
            // Full Rest
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Deep Recovery & Glycogen Replenishment',
                focus: 'stamina',
                isRestDay: true,
                tips: 'Refuel with complex carbohydrates and hydrate thoroughly.',
                exercises: const [],
              ),
            );
            break;
        }
      }
    }

    return days;
  }

  // ─── 3. BALANCED FITNESS (Calisthenics, Cardio & Functional Circuit) ───
  static List<WorkoutProgramDay> _generateBalancedProgram() {
    final days = <WorkoutProgramDay>[];

    for (int day = 1; day <= 30; day++) {
      final week = ((day - 1) ~/ 7) + 1;
      final dayOfWeek = ((day - 1) % 7) + 1;

      if (day == 29) {
        days.add(
          const WorkoutProgramDay(
            dayNumber: 29,
            title: 'Balanced Fitness Pentathlon Challenge',
            focus: 'balanced',
            tips: 'Test functional balance: push, pull, core, and 3km running tempo.',
            exercises: [
              ProgramExercise(
                name: 'Standard Push-ups',
                category: 'calisthenics',
                mode: ExerciseMode.strength,
                sets: 3,
                reps: 20,
                estimatedCalories: 75.0,
              ),
              ProgramExercise(
                name: 'Pull-ups',
                category: 'calisthenics',
                mode: ExerciseMode.strength,
                sets: 3,
                reps: 8,
                estimatedCalories: 80.0,
              ),
              ProgramExercise(
                name: 'Outdoor Running',
                category: 'cardio',
                mode: ExerciseMode.distance,
                distanceKm: 3.5,
                durationMinutes: 22.0,
                estimatedCalories: 210.0,
              ),
            ],
          ),
        );
      } else if (day == 30) {
        days.add(
          const WorkoutProgramDay(
            dayNumber: 30,
            title: '30-Day Balanced Master Celebration',
            focus: 'balanced',
            isRestDay: true,
            tips: 'You completed 30 days of balanced fitness! Calisthenics, cardio & stamina harmonized.',
            exercises: [
              ProgramExercise(
                name: 'Brisk Walking',
                category: 'cardio',
                mode: ExerciseMode.distance,
                distanceKm: 3.0,
                durationMinutes: 30.0,
                estimatedCalories: 125.0,
              ),
            ],
          ),
        );
      } else {
        switch (dayOfWeek) {
          case 1:
            // Calisthenics Foundation (Push & Squat)
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Calisthenics Upper & Lower Foundation',
                focus: 'balanced',
                tips: 'Clean form beats speed. Lock out push-ups and squat deep.',
                exercises: [
                  ProgramExercise(
                    name: 'Standard Push-ups',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3 + (week ~/ 3),
                    reps: 10 + (week * 2),
                    estimatedCalories: 65.0 + (week * 10),
                  ),
                  ProgramExercise(
                    name: 'Bodyweight Air Squats',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 15 + (week * 2),
                    estimatedCalories: 75.0 + (week * 10),
                  ),
                  const ProgramExercise(
                    name: 'Core Plank',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 45,
                    estimatedCalories: 60.0,
                  ),
                ],
              ),
            );
            break;

          case 2:
            // Aerobic Cardio (Running or Cycling)
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Aerobic Cardio Endurance',
                focus: 'balanced',
                tips: 'Smooth breathing rhythm. Balance intensity between 60-70% max heart rate.',
                exercises: [
                  ProgramExercise(
                    name: week.isEven ? 'Outdoor Road Cycling' : 'Outdoor Running',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: week.isEven ? 8.0 + (week * 2) : 3.5 + (week * 0.5),
                    durationMinutes: 25.0 + (week * 2),
                    estimatedCalories: 200.0 + (week * 20),
                  ),
                ],
              ),
            );
            break;

          case 3:
            // Pull & Lunges
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Back Strength, Lunges & Posture',
                focus: 'balanced',
                tips: 'Strengthening posterior chain counters sitting desk posture.',
                exercises: [
                  ProgramExercise(
                    name: 'Pull-ups',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 5 + week,
                    estimatedCalories: 85.0 + (week * 5),
                  ),
                  ProgramExercise(
                    name: 'Walking Lunges',
                    category: 'calisthenics',
                    mode: ExerciseMode.strength,
                    sets: 3,
                    reps: 12 + week,
                    estimatedCalories: 70.0 + (week * 5),
                  ),
                ],
              ),
            );
            break;

          case 4:
            // Active Recovery Walk
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Active Mobility & Recovery Walk',
                focus: 'balanced',
                isRestDay: true,
                tips: 'Focus on gentle stretching and hydration today.',
                exercises: const [
                  ProgramExercise(
                    name: 'Brisk Walking',
                    category: 'cardio',
                    mode: ExerciseMode.distance,
                    distanceKm: 2.5,
                    durationMinutes: 25.0,
                    estimatedCalories: 105.0,
                  ),
                ],
              ),
            );
            break;

          case 5:
            // HIIT Circuit & Jump Rope
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Functional HIIT & Jump Rope Circuit',
                focus: 'balanced',
                tips: 'Short bursts of explosive effort boost metabolic conditioning.',
                exercises: [
                  ProgramExercise(
                    name: 'Jump Rope',
                    category: 'sports',
                    mode: ExerciseMode.rounds,
                    skips: 400 + (week * 50),
                    estimatedCalories: 110.0 + (week * 10),
                  ),
                  const ProgramExercise(
                    name: 'HIIT Circuit',
                    category: 'sports',
                    mode: ExerciseMode.rounds,
                    rounds: 3,
                    durationMinutes: 20.0,
                    estimatedCalories: 180.0,
                  ),
                ],
              ),
            );
            break;

          case 6:
            // Fun Sports Day (Badminton, Futsal, Basketball)
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Recreational Sports & Play',
                focus: 'balanced',
                tips: 'Enjoy friendly sports with friends or family for functional cardio.',
                exercises: const [
                  ProgramExercise(
                    name: 'Badminton (Match/Casual)',
                    category: 'sports',
                    mode: ExerciseMode.rounds,
                    rounds: 3,
                    durationMinutes: 35.0,
                    estimatedCalories: 220.0,
                  ),
                ],
              ),
            );
            break;

          case 7:
            // Full Rest
            days.add(
              WorkoutProgramDay(
                dayNumber: day,
                title: 'Rest & Mental Recharge',
                focus: 'balanced',
                isRestDay: true,
                tips: 'Rest is an active part of discipline. Prepare your mind for the week ahead.',
                exercises: const [],
              ),
            );
            break;
        }
      }
    }

    return days;
  }
}
