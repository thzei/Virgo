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

  String get summaryLabel {
    switch (mode) {
      case ExerciseMode.strength:
        final w = weightKg != null && weightKg! > 0 ? ' @ ${weightKg}kg' : '';
        return '$sets sets × $reps reps$w';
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

/// Structured 30-day program generator tailored to the user's fitness goal.
class WorkoutProgramGenerator {
  WorkoutProgramGenerator._();

  static List<WorkoutProgramDay> generate30DayProgram(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.weightGain:
        return _generateMuscleProgram();
      case FitnessGoal.weightLoss:
        return _generateStaminaProgram();
      case FitnessGoal.maintenance:
        return _generateBalancedProgram();
    }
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
