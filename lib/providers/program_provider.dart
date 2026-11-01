import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/database/database_helper.dart';
import '../models/models.dart';
import 'daily_log_provider.dart';
import 'user_profile_provider.dart';

const String _kCurrentDayKey = 'virgo_program_current_day';
const String _kCompletedDaysKey = 'virgo_program_completed_days';
const String _kCompletedDatesKey = 'virgo_program_completed_dates';
const String _kLastCompletedDateKey = 'virgo_program_last_completed_date';

/// State of the 30-day progressive workout program.
@immutable
class WorkoutProgramState {
  final int currentDay; // 1 to 30
  final Set<int> completedDays; // e.g., {1, 2, 3}
  final Map<int, String> completedDates; // Day -> ISO date (YYYY-MM-DD)
  final String? lastCompletedDate; // Date when routine was last completed
  final List<WorkoutProgramDay> programDays;
  final bool isLoading;
  final String? error;

  const WorkoutProgramState({
    this.currentDay = 1,
    this.completedDays = const <int>{},
    this.completedDates = const <int, String>{},
    this.lastCompletedDate,
    this.programDays = const <WorkoutProgramDay>[],
    this.isLoading = false,
    this.error,
  });

  WorkoutProgramState copyWith({
    int? currentDay,
    Set<int>? completedDays,
    Map<int, String>? completedDates,
    String? lastCompletedDate,
    List<WorkoutProgramDay>? programDays,
    bool? isLoading,
    String? error,
  }) {
    return WorkoutProgramState(
      currentDay: currentDay ?? this.currentDay,
      completedDays: completedDays ?? this.completedDays,
      completedDates: completedDates ?? this.completedDates,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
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

  double get completionPercentage {
    if (programDays.isEmpty) return 0.0;
    return completedDays.length / programDays.length;
  }
}

/// Notifier managing 30-Day Progressive Workout Program state with persistent storage.
class ProgramNotifier extends Notifier<WorkoutProgramState> {
  @override
  WorkoutProgramState build() {
    final profileAsync = ref.watch(userProfileProvider);
    final goal = profileAsync.value?.goal ?? FitnessGoal.maintenance;
    final days = WorkoutProgramGenerator.generate30DayProgram(goal);

    _loadFromPreferences(days);

    return WorkoutProgramState(
      programDays: days,
      isLoading: true,
    );
  }

  Future<void> _loadFromPreferences(List<WorkoutProgramDay> days) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDay = prefs.getInt(_kCurrentDayKey) ?? 1;
      final savedCompletedList = prefs.getStringList(_kCompletedDaysKey) ?? [];
      final savedCompletedDatesJson =
          prefs.getString(_kCompletedDatesKey) ?? '{}';
      final lastCompletedDate = prefs.getString(_kLastCompletedDateKey);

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

      state = WorkoutProgramState(
        currentDay: savedDay.clamp(1, 30),
        completedDays: completedDays,
        completedDates: completedDates,
        lastCompletedDate: lastCompletedDate,
        programDays: days,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        programDays: days,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> setCurrentDay(int day) async {
    final clamped = day.clamp(1, 30);
    state = state.copyWith(currentDay: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCurrentDayKey, clamped);
  }

  Future<bool> completeDay(int day) async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (state.lastCompletedDate == todayDate) {
      return false; // Already completed a routine today
    }

    final clamped = day.clamp(1, 30);
    final newCompleted = Set<int>.from(state.completedDays)..add(clamped);
    final newDates = Map<int, String>.from(state.completedDates)
      ..[clamped] = todayDate;

    state = state.copyWith(
      completedDays: newCompleted,
      completedDates: newDates,
      lastCompletedDate: todayDate,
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
    return true;
  }

  Future<void> uncompleteDay(int day) async {
    final newCompleted = Set<int>.from(state.completedDays)..remove(day);
    final newDates = Map<int, String>.from(state.completedDates)..remove(day);
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

    String? updatedLastDate = state.lastCompletedDate;
    if (updatedLastDate == todayDate) {
      updatedLastDate = null;
    }

    state = state.copyWith(
      completedDays: newCompleted,
      completedDates: newDates,
      lastCompletedDate: updatedLastDate,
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
    if (updatedLastDate == null) {
      await prefs.remove(_kLastCompletedDateKey);
    }
  }

  /// Undoes today's completed routine, resets completion lock, and removes
  /// any spammed [Day X] workout logs from today's daily log.
  Future<void> undoToday() async {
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

    state = WorkoutProgramState(
      currentDay: targetDay,
      completedDays: newCompleted,
      completedDates: newDates,
      lastCompletedDate: null,
      programDays: state.programDays,
      isLoading: false,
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
    await prefs.setInt(_kCurrentDayKey, targetDay);

    // Delete spammed [Day X] workout logs for today from SQLite
    await DatabaseHelper.instance.deleteProgramLogsForDate(todayDate);
    await ref.read(dailyLogProvider.notifier).loadTodayLogs();
  }

  /// Resets 30-day program back to Day 1, clears all completed state,
  /// and deletes spammed [Day X] workout logs from today.
  Future<void> resetProgram() async {
    final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    state = state.copyWith(
      currentDay: 1,
      completedDays: const <int>{},
      completedDates: const <int, String>{},
      lastCompletedDate: null,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCurrentDayKey);
    await prefs.remove(_kCompletedDaysKey);
    await prefs.remove(_kCompletedDatesKey);
    await prefs.remove(_kLastCompletedDateKey);

    // Delete spammed [Day X] workout logs for today from SQLite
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
            (ex.mode == ExerciseMode.strength && ex.sets != null && ex.reps != null
                ? WorkoutCalculator.calculateStrengthTotalDurationMinutes(
                    sets: ex.sets!,
                    reps: ex.reps!,
                    restSeconds: 60,
                  )
                : 20.0);

        await dailyLogNotifier.addActivityLog(
          itemId: null,
          name: '[Day ${state.currentDay}] ${ex.name}',
          durationMinutes: duration,
          caloriesBurned: ex.estimatedCalories,
          exerciseMode: ex.mode.name,
          distanceKm: ex.distanceKm,
          setsCount: ex.sets,
          repsCount: ex.reps,
          weightLiftedKg: ex.weightKg,
          roundsCount: ex.rounds,
          skipsCount: ex.skips,
        );
      }
    }

    final completed = await completeDay(state.currentDay);
    if (completed && state.currentDay < 30) {
      await setCurrentDay(state.currentDay + 1);
    }
    return completed;
  }
}

final workoutProgramProvider =
    NotifierProvider<ProgramNotifier, WorkoutProgramState>(ProgramNotifier.new);
