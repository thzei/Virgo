/// Role in Architecture: Presentation UI — Summary & Progress Analytics Screen
///
/// What it does: Coordinates the Day / Week / Month views, date navigation,
/// database queries for historical summaries, and live refresh on daily log changes.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/database/database_helper.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../meals/models/daily_log.dart';
import '../meals/providers/daily_log_provider.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import 'models/weight_log.dart';
import 'widgets/day_summary_view.dart';
import 'widgets/week_month_summary_view.dart';
import 'widgets/weight_tracking_card.dart';

/// Timeframes selectable on [AnalyticsScreen].
enum SummaryTimeframe { day, week, month }

/// Idiomatic alias for [AnalyticsScreen].
typedef SummaryScreen = AnalyticsScreen;

/// Multi-timeframe Summary tab providing Day, Week, and Month analytics.
///
/// Optional initial parameters allow widget tests to render deterministically
/// without touching SQLite.
class AnalyticsScreen extends ConsumerStatefulWidget {
  final List<DailySummary>? initialSummaries;
  final MacroSummary? initialMacroSummary;
  final List<WeightLog>? initialWeightLogs;

  const AnalyticsScreen({
    super.key,
    this.initialSummaries,
    this.initialMacroSummary,
    this.initialWeightLogs,
  });

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  SummaryTimeframe _timeframe = SummaryTimeframe.week;
  DateTime _selectedDate = DateTime.now();
  DateTime _selectedWeekEnd = DateTime.now();
  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);

  bool _isLoading = true;

  // Day view state
  List<DailyLog> _dayLogs = [];
  DailySummary? _daySummary;

  // Week view state
  List<DailySummary> _weeklySummaries = [];
  MacroSummary _macroSummary = const MacroSummary.zero();
  double _weeklyWorkoutMinutes = 0.0;

  // Month view state
  List<DailySummary> _monthSummaries = [];

  // Weight logs
  List<WeightLog> _weightLogs = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialSummaries != null) {
      _weeklySummaries = widget.initialSummaries!;
      _macroSummary = widget.initialMacroSummary ?? const MacroSummary.zero();
      _weightLogs = widget.initialWeightLogs ?? [];
      _isLoading = false;
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final db = DatabaseHelper.instance;

      // 1. Day view data
      final dayStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final dayLogs = await db.getDailyLogsByDate(dayStr);
      final daySummary = await db.getDailySummary(dayStr);

      // 2. Week view data
      final now = DateTime.now();
      DateTime queryEnd = _selectedWeekEnd;
      final isCurrentWeek =
          (now.difference(_selectedWeekEnd).inDays.abs() < 7) &&
              (_selectedWeekEnd.isAfter(now) ||
                  (_selectedWeekEnd.year == now.year &&
                      _selectedWeekEnd.month == now.month &&
                      _selectedWeekEnd.day == now.day));
      if (isCurrentWeek) {
        queryEnd = now;
      }
      final summaries = await db.getSummariesForLastDays(7, queryEnd);
      final weekStart = queryEnd.subtract(const Duration(days: 6));
      final weekStartStr = DateFormat('yyyy-MM-dd').format(weekStart);
      final weekEndStr = DateFormat('yyyy-MM-dd').format(queryEnd);
      final macros =
          await db.getMacroSummaryBetweenDates(weekStartStr, weekEndStr);
      final weekLogs =
          await db.getDailyLogsBetweenDates(weekStartStr, weekEndStr);
      final workoutMins = weekLogs
          .where((l) => l.isActivity)
          .fold<double>(0.0, (sum, l) => sum + l.quantityOrDuration);

      // 3. Month view data
      final monthStart =
          DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final monthEnd =
          DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
      final monthSummaries = await db.getSummariesBetweenDates(
        DateFormat('yyyy-MM-dd').format(monthStart),
        DateFormat('yyyy-MM-dd').format(monthEnd),
      );

      // 4. Weight history
      final weights = await db.getWeightLogs(limit: 30);

      if (mounted) {
        setState(() {
          _dayLogs = dayLogs;
          _daySummary = daySummary;
          _weeklySummaries = summaries;
          _macroSummary = macros;
          _weeklyWorkoutMinutes = workoutMins;
          _monthSummaries = monthSummaries;
          _weightLogs = weights;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateDate(int delta) {
    setState(() {
      switch (_timeframe) {
        case SummaryTimeframe.day:
          _selectedDate = _selectedDate.add(Duration(days: delta));
          break;
        case SummaryTimeframe.week:
          _selectedWeekEnd = _selectedWeekEnd.add(Duration(days: delta * 7));
          break;
        case SummaryTimeframe.month:
          _selectedMonth = DateTime(
            _selectedMonth.year,
            _selectedMonth.month + delta,
            1,
          );
          break;
      }
    });
    _loadData();
  }

  String _getDateRangeLabel() {
    switch (_timeframe) {
      case SummaryTimeframe.day:
        final now = DateTime.now();
        if (_selectedDate.year == now.year &&
            _selectedDate.month == now.month &&
            _selectedDate.day == now.day) {
          return 'Today (${DateFormat('MMM d').format(_selectedDate)})';
        }
        return DateFormat('EEE, MMM d, yyyy').format(_selectedDate);
      case SummaryTimeframe.week:
        final start = _selectedWeekEnd.subtract(const Duration(days: 6));
        final f1 = DateFormat('MMM d').format(start);
        final f2 = DateFormat('MMM d, yyyy').format(_selectedWeekEnd);
        return '$f1 – $f2';
      case SummaryTimeframe.month:
        return DateFormat('MMMM yyyy').format(_selectedMonth);
    }
  }

  Future<void> _deleteDailyLog(DailyLog log) async {
    if (log.id != null) {
      await DatabaseHelper.instance.deleteDailyLog(log.id!);
    }
    await ref.read(dailyLogProvider.notifier).loadTodayLogs();
    await _loadData();
    if (!mounted) return;
    final cleanName = log.name.replaceFirst(RegExp(r'^\[Day\s+\d+\]\s*'), '');
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed "$cleanName"'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await ref.read(dailyLogProvider.notifier).restoreLog(log);
              await _loadData();
            },
          ),
        ),
      );
  }

  void _openLogWeightDialog(UserProfile? profile) {
    showLogWeightDialog(
      context: context,
      ref: ref,
      profile: profile,
      isMounted: () => mounted,
      onSaved: _loadData,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-fetch analytics whenever today's logs mutate via Riverpod.
    if (widget.initialSummaries == null) {
      ref.listen(dailyLogProvider, (prev, next) {
        _loadData();
      });
    }

    final profile = ref.watch(userProfileProvider).value;
    final targetCalories = ref.watch(targetCaloriesProvider);
    final goal = profile?.goal ?? FitnessGoal.maintenance;

    return AmbientGlassBackground.wrapIfNeeded(
      context,
      child: MatteScrollHost(
        builder: (context, isScrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: MatteFrostedAppBar(
            isScrolled: isScrolled,
            title: const Text('Summary'),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh Summary',
                onPressed: _loadData,
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: LiquidGlassSegmentedControl<SummaryTimeframe>(
                    selectedValue: _timeframe,
                    segments: const [
                      GlassSegment(value: SummaryTimeframe.day, label: 'Day'),
                      GlassSegment(value: SummaryTimeframe.week, label: 'Week'),
                      GlassSegment(
                        value: SummaryTimeframe.month,
                        label: 'Month',
                      ),
                    ],
                    onValueChanged: (timeframe) {
                      if (_timeframe != timeframe) {
                        setState(() => _timeframe = timeframe);
                        _loadData();
                      }
                    },
                  ),
                ),

                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        tooltip: 'Previous',
                        onPressed: () => _navigateDate(-1),
                      ),
                      Expanded(
                        child: Text(
                          _getDateRangeLabel(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        tooltip: 'Next',
                        onPressed: () => _navigateDate(1),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: KeyedSubtree(
                              key: ValueKey<SummaryTimeframe>(_timeframe),
                              child: switch (_timeframe) {
                                SummaryTimeframe.day => DaySummaryView(
                                    selectedDate: _selectedDate,
                                    targetCalories: targetCalories,
                                    dayLogs: _dayLogs,
                                    daySummary: _daySummary,
                                    onDateSelected: (d) {
                                      setState(() => _selectedDate = d);
                                      _loadData();
                                    },
                                    onDeleteLog: _deleteDailyLog,
                                  ),
                                SummaryTimeframe.week => WeekSummaryView(
                                    weeklySummaries: _weeklySummaries,
                                    macroSummary: _macroSummary,
                                    weightLogs: _weightLogs,
                                    targetCalories: targetCalories,
                                    workoutMinutes: _weeklyWorkoutMinutes,
                                    goal: goal,
                                    profile: profile,
                                    onLogWeightPressed: () =>
                                        _openLogWeightDialog(profile),
                                    onDeleteWeight: (id) async {
                                      await DatabaseHelper.instance
                                          .deleteWeightLog(id);
                                      _loadData();
                                    },
                                  ),
                                SummaryTimeframe.month => MonthSummaryView(
                                    selectedMonth: _selectedMonth,
                                    monthSummaries: _monthSummaries,
                                    weightLogs: _weightLogs,
                                    profile: profile,
                                    onDayTapped: (dayDate) {
                                      setState(() {
                                        _selectedDate = dayDate;
                                        _timeframe = SummaryTimeframe.day;
                                      });
                                      _loadData();
                                    },
                                    onLogWeightPressed: () =>
                                        _openLogWeightDialog(profile),
                                    onDeleteWeight: (id) async {
                                      await DatabaseHelper.instance
                                          .deleteWeightLog(id);
                                      _loadData();
                                    },
                                  ),
                              },
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
