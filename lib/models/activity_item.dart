/// Exercise logging input modes following Samsung Health & Mi Fitness paradigms.
enum ExerciseMode {
  distance('Distance', 'Track distance, duration, speed & pace'),
  strength('Strength & Reps', 'Track sets, reps, load weight & rest intervals'),
  rounds('Rounds & Count', 'Track rope skips or sport rounds with intensity');

  final String label;
  final String description;
  const ExerciseMode(this.label, this.description);

  static ExerciseMode fromKey(String? key) {
    if (key == null) return ExerciseMode.distance;
    final normalized = key.trim().toLowerCase();
    if (normalized == 'distance & pace') return ExerciseMode.distance;
    for (final mode in ExerciseMode.values) {
      if (mode.name.toLowerCase() == normalized ||
          mode.label.toLowerCase() == normalized) {
        return mode;
      }
    }
    return ExerciseMode.distance;
  }
}

/// Dynamic calculations for Samsung Health / Mi Fitness exercise modalities.
class WorkoutCalculator {
  WorkoutCalculator._();

  // --- MODE 1: DISTANCE CALCULATIONS ---

  /// Dynamic MET lookup based on speed for walking & running.
  /// Walking:
  ///   < 4.0 km/h: 2.8 METs
  ///   4.0 - 5.5 km/h: 3.8 METs
  ///   > 5.5 km/h: 5.0 METs
  /// Running:
  ///   < 8.0 km/h: 7.5 METs
  ///   8.0 - 10.0 km/h: 9.8 METs
  ///   10.0 - 12.0 km/h: 11.5 METs
  ///   >= 12.0 km/h: 13.5 METs
  static double getDynamicDistanceMet({
    required String activityName,
    required double speedKmh,
    double defaultMet = 6.0,
  }) {
    final lower = activityName.toLowerCase();
    final isWalking = lower.contains('walk') || lower.contains('hiking');
    final isRunning = lower.contains('run') || lower.contains('jog');

    if (isWalking) {
      if (speedKmh < 4.0) {
        return 2.8;
      } else if (speedKmh <= 5.5) {
        return 3.8;
      } else {
        return 5.0;
      }
    } else if (isRunning) {
      if (speedKmh < 8.0) {
        return 7.5;
      } else if (speedKmh < 10.0) {
        return 9.8;
      } else if (speedKmh < 12.0) {
        return 11.5;
      } else {
        return 13.5;
      }
    }

    // Fallback for cycling or other distance workouts:
    if (lower.contains('cycl')) {
      if (speedKmh < 15.0) {
        return 4.0;
      } else if (speedKmh <= 20.0) {
        return 6.8;
      } else {
        return 10.0;
      }
    }

    return defaultMet;
  }

  /// Calculates speed in km/h.
  static double calculateSpeedKmh({
    required double distanceKm,
    required double durationMinutes,
  }) {
    if (durationMinutes <= 0 || distanceKm <= 0) return 0.0;
    final hours = durationMinutes / 60.0;
    final speed = distanceKm / hours;
    if (speed.isNaN || speed.isInfinite) return 0.0;
    return double.parse(speed.toStringAsFixed(2));
  }

  /// Calculates pace in minutes per km.
  static double calculatePaceMinPerKm({
    required double distanceKm,
    required double durationMinutes,
  }) {
    if (distanceKm <= 0 || durationMinutes <= 0) return 0.0;
    final pace = durationMinutes / distanceKm;
    if (pace.isNaN || pace.isInfinite) return 0.0;
    return double.parse(pace.toStringAsFixed(2));
  }

  /// Calculates calories burned for Mode 1 (Distance):
  /// `Burn = (Dynamic MET * 3.5 * weightKg / 200) * durationMinutes`
  static double calculateDistanceCaloriesBurned({
    required double met,
    required double weightKg,
    required double durationMinutes,
  }) {
    if (durationMinutes <= 0 || weightKg <= 0 || met <= 0) return 0.0;
    final burn = (met * 3.5 * weightKg / 200.0) * durationMinutes;
    if (burn.isNaN || burn.isInfinite) return 0.0;
    return double.parse(burn.toStringAsFixed(1));
  }

  // --- MODE 2: STRENGTH & REPS CALCULATIONS ---

  /// Active Time = (Sets * Reps * 3.5 seconds) / 60 seconds.
  static double calculateStrengthActiveTimeMinutes({
    required int sets,
    required int reps,
  }) {
    if (sets <= 0 || reps <= 0) return 0.0;
    final activeMinutes = (sets * reps * 3.5) / 60.0;
    return double.parse(activeMinutes.toStringAsFixed(2));
  }

  /// Rest Time = ((Sets - 1) * restSeconds) / 60 seconds.
  static double calculateStrengthRestTimeMinutes({
    required int sets,
    required int restSeconds,
  }) {
    if (sets <= 1 || restSeconds <= 0) return 0.0;
    final restMinutes = ((sets - 1) * restSeconds) / 60.0;
    return double.parse(restMinutes.toStringAsFixed(2));
  }

  /// Total workout duration in minutes for strength workout.
  static double calculateStrengthTotalDurationMinutes({
    required int sets,
    required int reps,
    required int restSeconds,
  }) {
    final active = calculateStrengthActiveTimeMinutes(sets: sets, reps: reps);
    final rest = calculateStrengthRestTimeMinutes(
      sets: sets,
      restSeconds: restSeconds,
    );
    return double.parse((active + rest).toStringAsFixed(1));
  }

  /// Calorie Burn Formula for Strength:
  /// `((activeMet * 3.5 * weight / 200) * Active Time) + ((1.5 * 3.5 * weight / 200) * Rest Time)`
  static double calculateStrengthCaloriesBurned({
    required int sets,
    required int reps,
    required int restSeconds,
    required double weightKg,
    double activeMet = 6.0,
  }) {
    if (sets <= 0 || reps <= 0 || weightKg <= 0) return 0.0;
    final activeTime = calculateStrengthActiveTimeMinutes(
      sets: sets,
      reps: reps,
    );
    final restTime = calculateStrengthRestTimeMinutes(
      sets: sets,
      restSeconds: restSeconds,
    );

    final effectiveMet = activeMet > 0 ? activeMet : 6.0;
    final activeBurn = (effectiveMet * 3.5 * weightKg / 200.0) * activeTime;
    final restBurn = (1.5 * 3.5 * weightKg / 200.0) * restTime;
    final total = activeBurn + restBurn;
    if (total.isNaN || total.isInfinite) return 0.0;
    return double.parse(total.toStringAsFixed(1));
  }

  // --- MODE 3: ROUNDS & COUNT CALCULATIONS ---

  /// Jump Rope:
  /// Duration = Skips / 110 minutes
  /// MET = 11.8
  /// Calorie Burn = (11.8 * 3.5 * weight / 200) * (skips / 110)
  static double calculateJumpRopeDurationMinutes(int skips) {
    if (skips <= 0) return 0.0;
    final minutes = skips / 110.0;
    return double.parse(minutes.toStringAsFixed(1));
  }

  static double calculateJumpRopeCaloriesBurned({
    required int skips,
    required double weightKg,
  }) {
    if (skips <= 0 || weightKg <= 0) return 0.0;
    final duration = skips / 110.0;
    const met = 11.8;
    final burn = (met * 3.5 * weightKg / 200.0) * duration;
    if (burn.isNaN || burn.isInfinite) return 0.0;
    return double.parse(burn.toStringAsFixed(1));
  }

  /// Sports / Rounds (Boxing, Badminton, HIIT, Martial Arts):
  /// Intensity: 'casual' (MET 4.5) vs 'competitive' (MET 7.0)
  /// Total Duration = Rounds * Round Duration in minutes
  /// Calorie Burn = (MET * 3.5 * weight / 200) * Duration
  static double calculateRoundsCaloriesBurned({
    required int rounds,
    required double roundDurationMinutes,
    required String intensity, // 'casual' or 'competitive'
    required double weightKg,
  }) {
    if (rounds <= 0 || roundDurationMinutes <= 0 || weightKg <= 0) return 0.0;
    final totalDuration = rounds * roundDurationMinutes;
    final met = intensity.toLowerCase() == 'competitive' ? 7.0 : 4.5;
    final burn = (met * 3.5 * weightKg / 200.0) * totalDuration;
    if (burn.isNaN || burn.isInfinite) return 0.0;
    return double.parse(burn.toStringAsFixed(1));
  }

  /// Suggests the best default ExerciseMode given an activity's name and category.
  static ExerciseMode detectMode({
    required String name,
    required String category,
  }) {
    final lower = '$name $category'.toLowerCase();
    if (lower.contains('jump rope') ||
        lower.contains('boxing') ||
        lower.contains('hiit') ||
        lower.contains('badminton') ||
        lower.contains('futsal') ||
        lower.contains('football') ||
        lower.contains('takraw') ||
        lower.contains('sports') ||
        lower.contains('round')) {
      return ExerciseMode.rounds;
    }
    if (lower.contains('weight') ||
        lower.contains('lifting') ||
        lower.contains('circuit') ||
        lower.contains('calisthenic') ||
        lower.contains('push-up') ||
        lower.contains('squat') ||
        lower.contains('pull-up') ||
        lower.contains('gym') ||
        lower.contains('muscle') ||
        lower.contains('resistance')) {
      return ExerciseMode.strength;
    }
    return ExerciseMode.distance;
  }
}
