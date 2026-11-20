/// Role in Architecture: State Management (Riverpod — Workouts Feature)
/// What it does: Manages the 30-Day Progressive Workout Program state (PAL scaling,
/// completion date lock, scheduled rest check-ins, and manual pause/resume).
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/database_helper.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../models/activity_item.dart';
import '../models/workout_program.dart';

const String _kCurrentDayKey = 'virgo_program_current_day';
const String _kCompletedDaysKey = 'virgo_program_completed_days';
const String _kCompletedDatesKey = 'virgo_program_completed_dates';
const String _kLastCompletedDateKey = 'virgo_program_last_completed_date';
const String _kRestedDateKey = 'virgo_program_rested_date';

/// Immutable state snapshot for the 30-day progressive workout program.
@immutable
class WorkoutProgramState {
  final int currentDay; // 1 to 30
  final Set<int> completedDays; // e.g., {1, 2, 3}
  final Map<int, String> completedDates; // Day -> ISO date (YYYY-MM-DD)
  final String? lastCompletedDate; // Date when routine was last completed
  final String? restedDate; // Date when user chose an unscheduled Pause / Rest today
  final ActivityLevel activityLevel;
  final List<WorkoutProgramDay> programDays;
  final bool isLoading;
  final String? error;

  const WorkoutProgramState({
    this.currentDay = 1,
    this.completedDays = const <int>{},
    this.completedDates = const <int, String>{},
    this.lastCompletedDate,
    this.restedDate,
    this.activityLevel = ActivityLevel.moderatelyActive,
    this.programDays = const <WorkoutProgramDay>[],
    this.isLoading = false,
    this.error,
  });

  WorkoutProgramState copyWith({
    int? currentDay,
    Set<int>? completedDays,
    Map<int, String>? completedDates,
    String? lastCompletedDate,
    bool clearLastCompletedDate = false,
    String? restedDate,
    bool clearRestedDate = false,
    ActivityLevel? activityLevel,
    List<WorkoutProgramDay>? programDays,
    bool? isLoading,
    String? error,
  }) {
    return WorkoutProgramState(
      currentDay: currentDay ?? this.currentDay,
      completedDays: completedDays ?? this.completedDays,
      completedDates: completedDates ?? this.completedDates,
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      restedDate: clearRestedDate ? null : (restedDate ?? this.restedDate),
      activityLevel: activityLevel ?? this.activityLevel,
      programDays: programDays ?? this.programDays,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  WorkoutProgramDay? get todayRoutine {
    if (programDays.isEmpty) return null;
    final index = (currentDay - 1).clamp(0, programDays.length - 1);
    return programDays[index];
  }

  bool get isCurrentDayCompleted => completedDays.contains(currentDay);

  bool get isCompletedToday {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return lastCompletedDate == today;
  }

  bool get isPausedToday {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return restedDate == today && !isCompletedToday;
  }

  String get palBadgeLabel =>
      WorkoutProgramGenerator.palAdaptationBadgeLabel(activityLevel);

  /// Returns the day number (1-30) that was completed today, or `(currentDay - 1)` fallback.
  int get completedTodayDayNumber {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    for (final entry in completedDates.entries) {
      if (entry.value == today) {
        return entry.key;
      }
    }
    return (currentDay > 1 ? currentDay - 1 : 1).clamp(1, 30);
  }

  /// Returns the [WorkoutProgramDay] that was completed today.
  WorkoutProgramDay? get completedTodayRoutine {
    if (programDays.isEmpty) return null;
    final dayNum = completedTodayDayNumber;
    final index = (dayNum - 1).clamp(0, programDays.length - 1);
    return programDays[index];
  }

  double get completionPercentage {
    if (programDays.isEmpty) return 0.0;
    return completedDays.length / programDays.length;
  }
}

/// Notifier managing 30-Day Progressive Workout Program state with persistent storage.
class ProgramNotifier extends Notifier<WorkoutProgramState> {
  int _loadToken = 0;
  WorkoutProgramState? _lastState;

  void _setState(WorkoutProgramState next) {
    state = next;
    _lastState = next;
  }

  @override
  WorkoutProgramState build() {
    // Watching userProfileProvider regenerates the 30-day schedule whenever Goal or PAL changes.
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.value;
    final goal = profile?.goal ?? FitnessGoal.maintenance;
    final activityLevel =
        profile?.activityLevel ?? ActivityLevel.moderatelyActive;
    final days = WorkoutProgramGenerator.generate30DayProgram(
      goal,
      activityLevel: activityLevel,
      palMultiplier: profile?.palMultiplier,
    );

    final token = ++_loadToken;
    final previous = _lastState;
    if (previous != null && !previous.isLoading) {
      final preserved = previous.copyWith(
        activityLevel: activityLevel,
        programDays: days,
        isLoading: false,
      );
      _lastState = preserved;
      return preserved;
    }

    _loadFromPreferences(days, activityLevel, token);

    final initial = WorkoutProgramState(
      activityLevel: activityLevel,
      programDays: days,
      isLoading: true,
    );
    _lastState = initial;
    return initial;
  }

  Future<void> _loadFromPreferences(
    List<WorkoutProgramDay> days,
    ActivityLevel activityLevel,
    int token,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || token != _loadToken) return;
      final savedDay = prefs.getInt(_kCurrentDayKey) ?? 1;
      final savedCompletedList = prefs.getStringList(_kCompletedDaysKey) ?? [];
      final savedCompletedDatesJson =
          prefs.getString(_kCompletedDatesKey) ?? '{}';
      final lastCompletedDate = prefs.getString(_kLastCompletedDateKey);
      final restedDate = prefs.getString(_kRestedDateKey);

      final completedDays = savedCompletedList
          .map((s) => int.tryParse(s))
          .whereType<int>()
          .toSet();

      final Map<int, String> completedDates = {};
      try {
        final decoded =
            jsonDecode(savedCompletedDatesJson) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final k = int.tryParse(entry.key);
          if (k != null && entry.value is String) {
            completedDates[k] = entry.value as String;
          }
        }
      } catch (_) {}

      if (!ref.mounted || token != _loadToken) return;
      _setState(
        WorkoutProgramState(
          currentDay: savedDay.clamp(1, 30),
          completedDays: completedDays,
          completedDates: completedDates,
          lastCompletedDate: lastCompletedDate,
          restedDate: restedDate,
          activityLevel: activityLevel,
          programDays: days,
          isLoading: false,
        ),
      );
    } catch (e) {
      if (!ref.mounted || token != _loadToken) return;
      _setState(
        state.copyWith(
          activityLevel: activityLevel,
          programDays: days,
          isLoading: false,
          error: e.toString(),
        ),
      );
    }
  }

  Future<void> setCurrentDay(int day) async {
    if (state.isCompletedToday) return;
    _loadToken++;
    final clamped = day.clamp(1, 30);
    _setState(state.copyWith(currentDay: clamped));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCurrentDayKey, clamped);
  }

  Future<bool> completeDay(int day, {bool advanceIfCurrent = false}) async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCompletedDate == todayDate) {
      return false; // Already completed a routine today
    }

    _loadToken++;
    final clamped = day.clamp(1, 30);
    final newCompleted = Set<int>.from(state.completedDays)..add(clamped);
    final newDates = Map<int, String>.from(state.completedDates)
      ..[clamped] = todayDate;
    final bool shouldAdvance =
        advanceIfCurrent && clamped == state.currentDay && state.currentDay < 30;
    final int nextDay = shouldAdvance ? state.currentDay + 1 : state.currentDay;

    _setState(
      state.copyWith(
        currentDay: nextDay,
        completedDays: newCompleted,
        completedDates: newDates,
        lastCompletedDate: todayDate,
        clearRestedDate: true,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompletedDaysKey,
      newCompleted.map((d) => d.toString()).toList(),
    );
    await prefs.setString(
      _kCompletedDatesKey,
      jsonEncode(newDates.map((k, v) => MapEntry(k.toString(), v))),
    );
    await prefs.setString(_kLastCompletedDateKey, todayDate);
    await prefs.remove(_kRestedDateKey);
    if (shouldAdvance) {
      await prefs.setInt(_kCurrentDayKey, nextDay);
    }
    return true;
  }

  Future<void> uncompleteDay(int day) async {
    if (state.isCompletedToday && day != state.completedTodayDayNumber) {
      return;
    }
    _loadToken++;
    final newCompleted = Set<int>.from(state.completedDays)..remove(day);
    final newDates = Map<int, String>.from(state.completedDates)..remove(day);
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final bool clearToday = state.lastCompletedDate == todayDate;

    _setState(
      state.copyWith(
        completedDays: newCompleted,
        completedDates: newDates,
        clearLastCompletedDate: clearToday,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompletedDaysKey,
      newCompleted.map((d) => d.toString()).toList(),
    );
    await prefs.setString(
      _kCompletedDatesKey,
      jsonEncode(newDates.map((k, v) => MapEntry(k.toString(), v))),
    );
    if (clearToday) {
      await prefs.remove(_kLastCompletedDateKey);
    }
  }

  /// Undoes today's completed routine, resets completion lock, and removes
  /// any [Day X] workout logs from today's daily log.
  Future<void> undoToday() async {
    _loadToken++;
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    int? dayToRemove;
    for (final entry in state.completedDates.entries) {
      if (entry.value == todayDate) {
        dayToRemove = entry.key;
        break;
      }
    }

    final newCompleted = Set<int>.from(state.completedDays);
    final newDates = Map<int, String>.from(state.completedDates);
    if (dayToRemove != null) {
      newCompleted.remove(dayToRemove);
      newDates.remove(dayToRemove);
    }

    final targetDay = dayToRemove ?? state.currentDay;

    _setState(
      WorkoutProgramState(
        currentDay: targetDay,
        completedDays: newCompleted,
        completedDates: newDates,
        lastCompletedDate: null,
        restedDate: null,
        activityLevel: state.activityLevel,
        programDays: state.programDays,
        isLoading: false,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kCompletedDaysKey,
      newCompleted.map((d) => d.toString()).toList(),
    );
    await prefs.setString(
      _kCompletedDatesKey,
      jsonEncode(newDates.map((k, v) => MapEntry(k.toString(), v))),
    );
    await prefs.remove(_kLastCompletedDateKey);
    await prefs.remove(_kRestedDateKey);
    await prefs.setInt(_kCurrentDayKey, targetDay);

    await DatabaseHelper.instance.deleteProgramLogsForDate(todayDate);
    await ref.read(dailyLogProvider.notifier).loadTodayLogs();
  }

  /// Resets 30-day program back to Day 1, clears all completed state,
  /// and deletes program workout logs from today.
  Future<void> resetProgram() async {
    _loadToken++;
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _setState(
      state.copyWith(
        currentDay: 1,
        completedDays: const <int>{},
        completedDates: const <int, String>{},
        clearLastCompletedDate: true,
        clearRestedDate: true,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCurrentDayKey);
    await prefs.remove(_kCompletedDaysKey);
    await prefs.remove(_kCompletedDatesKey);
    await prefs.remove(_kLastCompletedDateKey);
    await prefs.remove(_kRestedDateKey);

    await DatabaseHelper.instance.deleteProgramLogsForDate(todayDate);
    await ref.read(dailyLogProvider.notifier).loadTodayLogs();
  }

  /// Logs chosen exercises from today's routine into `daily_logs`
  /// and locks program progression for today.
  Future<bool> logAndCompleteRoutine({List<ProgramExercise>? exercises}) async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCompletedDate == todayDate) {
      return false; // Prevent multiple completions on the same date!
    }

    final routine = state.todayRoutine;
    if (routine == null) return false;

    final targetExercises = exercises ?? routine.exercises;

    if (!routine.isRestDay && targetExercises.isNotEmpty) {
      final dailyLogNotifier = ref.read(dailyLogProvider.notifier);

      for (final ex in targetExercises) {
        final duration = ex.durationMinutes ??
            (ex.mode == ExerciseMode.strength &&
                    ex.sets != null &&
                    ex.reps != null
                ? WorkoutCalculator.calculateStrengthTotalDurationMinutes(
                    sets: ex.sets!,
                    reps: ex.reps!,
                    restSeconds: 60,
                  )
                : 20.0);

        await dailyLogNotifier.addActivityLog(
          itemId: null,
          name: ex.name,
          durationMinutes: duration,
          caloriesBurned: ex.estimatedCalories,
          exerciseMode: ex.mode.name,
          distanceKm: ex.distanceKm,
          setsCount: ex.sets,
          repsCount: ex.reps,
          weightLiftedKg: ex.weightKg,
          roundsCount: ex.rounds,
          skipsCount: ex.skips,
          programRoutineLabel: 'Day ${state.currentDay} Routine',
        );
      }
    }

    return await completeDay(state.currentDay, advanceIfCurrent: true);
  }

  /// Marks a PAL-scheduled Rest / Recovery day complete with 0 extra workout calories
  /// and advances to the next program day.
  Future<bool> checkInScheduledRestDay() async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCompletedDate == todayDate) {
      return false;
    }
    return await completeDay(state.currentDay, advanceIfCurrent: true);
  }

  /// Handles "Take a Rest Day Today":
  /// - If today is already a PAL-scheduled Rest Day, checks it in with 0 kcal.
  /// - If today is an active workout day, sets [restedDate] = today (0 kcal) WITHOUT
  ///   completing the active day or logging fake workout calories, keeping [currentDay] intact for tomorrow.
  Future<bool> takeRestDayToday() async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCompletedDate == todayDate) {
      return false;
    }
    if (state.todayRoutine?.isRestDay == true) {
      return checkInScheduledRestDay();
    }

    _loadToken++;
    _setState(state.copyWith(restedDate: todayDate));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRestedDateKey, todayDate);
    return true;
  }

  /// Resumes today's paused active workout day.
  Future<void> resumeWorkoutToday() async {
    _loadToken++;
    _setState(state.copyWith(clearRestedDate: true));
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kRestedDateKey);
  }
}

final workoutProgramProvider =
    NotifierProvider<ProgramNotifier, WorkoutProgramState>(ProgramNotifier.new);
