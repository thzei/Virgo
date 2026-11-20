import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/daily_log.dart';
import '../../models/user_profile.dart';
import '../../models/weight_log.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../../core/widgets/glass_segmented_control.dart';

enum SummaryTimeframe { day, week, month }

/// Multi-timeframe Summary Tab providing Day, Week, and Month perspectives
/// with responsive, anti-truncating cards inspired by Samsung Health and Mi Fitness.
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

      // 2. Week view data - Ensure default week range always includes DateTime.now()
      final now = DateTime.now();
      DateTime queryEnd = _selectedWeekEnd;
      final isCurrentWeek = (now.difference(_selectedWeekEnd).inDays.abs() < 7) &&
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
          _selectedWeekEnd =
              _selectedWeekEnd.add(Duration(days: delta * 7));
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Log Entry?'),
        content: Text('Remove "${log.name}" (${log.calories.toStringAsFixed(0)} kcal) from today\'s record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && log.id != null) {
      await DatabaseHelper.instance.deleteDailyLog(log.id!);
      await ref.read(dailyLogProvider.notifier).loadTodayLogs();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "${log.name}"')),
        );
      }
    }
  }

  void _showLogWeightDialog(UserProfile? profile) {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(
      text: profile != null ? profile.weightKg.toStringAsFixed(1) : '',
    );
    DateTime selectedDate = DateTime.now();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final theme = Theme.of(context);
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.monitor_weight_outlined, color: Colors.teal),
                  SizedBox(width: 8),
                  Text('Log Weight'),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: controller,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                        hintText: 'e.g. 70.5',
                        suffixText: 'kg',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.scale),
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}\.?\d{0,2}')),
                      ],
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null ||
                            parsed.isNaN ||
                            parsed.isInfinite) {
                          return 'Please enter a valid weight';
                        }
                        if (parsed < 25.0 || parsed > 300.0) {
                          return 'Weight must be between 25 kg and 300 kg';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(
                        'Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDate = picked);
                          }
                        },
                        child: const Text('Change'),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final weight = double.parse(controller.text.trim());
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(dialogCtx);
                    final dateStr =
                        DateFormat('yyyy-MM-dd').format(selectedDate);

                    final log = WeightLog(date: dateStr, weightKg: weight);
                    await DatabaseHelper.instance.insertWeightLog(log);

                    if (profile != null) {
                      await ref
                          .read(userProfileProvider.notifier)
                          .updateProfile((p) => p.copyWith(weightKg: weight));
                    }

                    if (mounted) {
                      navigator.pop();
                      _loadData();
                      final bmi = profile != null
                          ? BiometricCalculator.calculateBmi(
                              weightKg: weight,
                              heightCm: profile.heightCm,
                            )
                          : 0.0;
                      final cat =
                          BiometricCalculator.getMohBmiCategory(bmi).label;
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Weight recorded: ${weight.toStringAsFixed(1)} kg • BMI: ${bmi.toStringAsFixed(1)} ($cat)',
                          ),
                          backgroundColor: Colors.teal.shade700,
                        ),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialSummaries == null) {
      ref.listen(dailyLogProvider, (prev, next) {
        _loadData();
      });
    }

    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.value;
    final targetCalories = ref.watch(targetCaloriesProvider);
    final goal = profile?.goal ?? FitnessGoal.maintenance;

    return Scaffold(
      appBar: AppBar(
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
      body: Column(
        children: [
          // ─── TOP TIMEFRAME SELECTOR: Day | Week | Month (Liquid Glass Segmented Control) ───
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: LiquidGlassSegmentedControl<SummaryTimeframe>(
              selectedValue: _timeframe,
              segments: const [
                GlassSegment(
                  value: SummaryTimeframe.day,
                  label: 'Day',
                ),
                GlassSegment(
                  value: SummaryTimeframe.week,
                  label: 'Week',
                ),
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

          // ─── DATE NAVIGATION ROW: < Previous | Date Range | Next > ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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

          // ─── TIMEFRAME BODY CONTENT ───
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: switch (_timeframe) {
                      SummaryTimeframe.day => _buildDayView(targetCalories),
                      SummaryTimeframe.week =>
                        _buildWeekView(targetCalories, goal, profile),
                      SummaryTimeframe.month =>
                        _buildMonthView(targetCalories, profile),
                    },
                  ),
          ),
        ],
      ),
    );
  }



  // ─────────────────────────────────────────────────
  // DAY VIEW: Horizontal 7-Day Strip + Logs with Delete
  // ─────────────────────────────────────────────────

  Widget _buildDayView(double targetCalories) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final targetColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final eatenColor =
        isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
    final burnedColor =
        isDark ? const Color(0xFFFF5A5F) : const Color(0xFFE11D48);

    final foodLogs = _dayLogs.where((l) => l.isFood).toList();
    final actLogs = _dayLogs.where((l) => l.isActivity).toList();

    final eaten = _daySummary?.caloriesEaten ?? 0.0;
    final burned = _daySummary?.caloriesBurned ?? 0.0;
    final net = eaten - burned;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        // Horizontal 7-Day Strip centered on selectedDate
        _HorizontalDateStrip(
          selectedDate: _selectedDate,
          onDateSelected: (d) {
            setState(() => _selectedDate = d);
            _loadData();
          },
        ),
        const SizedBox(height: 16),

        // Day Calorie Summary Card
        Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Daily Balance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: targetColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Target: ${targetCalories.toStringAsFixed(0)} kcal',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: targetColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatItem(
                        label: 'Eaten',
                        value: '${eaten.toStringAsFixed(0)} kcal',
                        color: eatenColor,
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        label: 'Burned',
                        value: '${burned.toStringAsFixed(0)} kcal',
                        color: burnedColor,
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        label: 'Net Total',
                        value: '${net.toStringAsFixed(0)} kcal',
                        color: net <= targetCalories ? targetColor : eatenColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ─── Meals Logged (with Swipe/Tap-to-Delete) ───
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Meals Logged (${foodLogs.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (foodLogs.isEmpty)
          Card(
            elevation: 0.5,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'No food logged for this date.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            ),
          )
        else
          ...foodLogs.map((log) {
            final slotLabel = log.slot?.label ?? 'Meal';

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 1,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: eatenColor.withValues(alpha: 0.16),
                  child: Icon(Icons.restaurant_rounded,
                      color: eatenColor, size: 18),
                ),
                title: Text(
                  log.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '$slotLabel • ${log.quantityOrDuration > 1 ? '${log.quantityOrDuration.toStringAsFixed(1)}x • ' : ''}${log.calories.toStringAsFixed(0)} kcal',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.redAccent, size: 20),
                  tooltip: 'Delete Log',
                  onPressed: () => _deleteDailyLog(log),
                ),
              ),
            );
          }),
        const SizedBox(height: 16),

        // ─── Workouts Logged (with Swipe/Tap-to-Delete) ───
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Workouts Logged (${actLogs.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (actLogs.isEmpty)
          Card(
            elevation: 0.5,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'No workouts logged for this date.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            ),
          )
        else
          ...actLogs.map((log) {
            final cleanName = log.name.replaceFirst(
              RegExp(r'^\[Day\s+\d+\]\s*'),
              '',
            );
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 1,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: burnedColor.withValues(alpha: 0.16),
                  child: Icon(Icons.local_fire_department_rounded,
                      color: burnedColor, size: 18),
                ),
                title: Text(
                  cleanName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${log.quantityOrDuration.toStringAsFixed(0)} mins • ~${log.calories.toStringAsFixed(0)} kcal burned',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.redAccent, size: 20),
                  tooltip: 'Delete Log',
                  onPressed: () => _deleteDailyLog(log),
                ),
              ),
            );
          }),
      ],
    );
  }

  // ─────────────────────────────────────────────────
  // WEEK VIEW: 7-Day Chart + Macros + Weight
  // ─────────────────────────────────────────────────

  Widget _buildWeekView(
    double targetCalories,
    FitnessGoal goal,
    UserProfile? profile,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        // 7-Day Calorie Balance Chart (Samsung Health & Mi Fitness polish)
        _WeeklyCalorieCard(
          summaries: _weeklySummaries,
          dailyTarget: targetCalories,
          workoutMinutes: _weeklyWorkoutMinutes,
        ),
        const SizedBox(height: 16),

        // Macro Balance Card
        _MacroAdherenceCard(
          macroSummary: _macroSummary,
          goal: goal,
        ),
        const SizedBox(height: 16),

        // Weight Progress & Classification
        _WeightTrackingCard(
          weightLogs: _weightLogs,
          profile: profile,
          onLogWeightPressed: () => _showLogWeightDialog(profile),
          onDeleteWeight: (id) async {
            await DatabaseHelper.instance.deleteWeightLog(id);
            _loadData();
          },
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────
  // MONTH VIEW: Calendar Grid + Monthly Stats + Weight
  // ─────────────────────────────────────────────────

  Widget _buildMonthView(double targetCalories, UserProfile? profile) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Monthly summary stats
    double monthEaten = 0.0;
    double monthBurned = 0.0;
    int activeDays = 0;
    int workoutDays = 0;

    final summaryMap = <int, DailySummary>{};
    for (final s in _monthSummaries) {
      try {
        final d = DateTime.parse(s.date).day;
        summaryMap[d] = s;
        monthEaten += s.caloriesEaten;
        monthBurned += s.caloriesBurned;
        if (s.caloriesEaten > 0) activeDays++;
        if (s.caloriesBurned > 0) workoutDays++;
      } catch (_) {}
    }

    final daysInMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday; // 1=Mon, 7=Sun

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      children: [
        // Monthly Calendar Grid Card
        Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Monthly Activity Grid',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedMonth),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap any day to inspect or edit records.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),

                // Weekday headers
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    _WeekdayHeader(label: 'M'),
                    _WeekdayHeader(label: 'T'),
                    _WeekdayHeader(label: 'W'),
                    _WeekdayHeader(label: 'T'),
                    _WeekdayHeader(label: 'F'),
                    _WeekdayHeader(label: 'S'),
                    _WeekdayHeader(label: 'S'),
                  ],
                ),
                const SizedBox(height: 8),

                // Calendar days grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.0,
                    crossAxisSpacing: 4,
                    mainAxisSpacing: 4,
                  ),
                  itemCount: (firstWeekday - 1) + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < firstWeekday - 1) {
                      return const SizedBox();
                    }
                    final dayNum = index - (firstWeekday - 1) + 1;
                    final dayDate = DateTime(
                        _selectedMonth.year, _selectedMonth.month, dayNum);
                    final now = DateTime.now();
                    final isToday = now.year == dayDate.year &&
                        now.month == dayDate.month &&
                        now.day == dayDate.day;

                    final summary = summaryMap[dayNum];
                    final hasFood = (summary?.caloriesEaten ?? 0) > 0;
                    final hasWorkout = (summary?.caloriesBurned ?? 0) > 0;

                    return InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() {
                          _selectedDate = dayDate;
                          _timeframe = SummaryTimeframe.day;
                        });
                        _loadData();
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isToday
                              ? colorScheme.primary.withAlpha(30)
                              : colorScheme.surfaceContainerHighest.withAlpha(40),
                          borderRadius: BorderRadius.circular(8),
                          border: isToday
                              ? Border.all(color: colorScheme.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isToday
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasFood)
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF4ADE80),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasFood && hasWorkout)
                                  const SizedBox(width: 2),
                                if (hasWorkout)
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFB923C),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    _ChartLegend(
                      color: Color(0xFFF59E0B),
                      label: 'Nutrition Logged',
                    ),
                    SizedBox(width: 16),
                    _ChartLegend(
                      color: Color(0xFFFF5A5F),
                      label: 'Workout Burned',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Monthly Summary Stats Card
        Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Totals',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatItem(
                        label: 'Consumed',
                        value: '${monthEaten.toStringAsFixed(0)} kcal',
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        label: 'Burned',
                        value: '${monthBurned.toStringAsFixed(0)} kcal',
                        color: const Color(0xFFFF5A5F),
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        label: 'Active Days',
                        value: '$activeDays days',
                        color: const Color(0xFF34D399),
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        label: 'Workouts',
                        value: '$workoutDays days',
                        color: const Color(0xFFFF5A5F),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Weight Progress
        _WeightTrackingCard(
          weightLogs: _weightLogs,
          profile: profile,
          onLogWeightPressed: () => _showLogWeightDialog(profile),
          onDeleteWeight: (id) async {
            await DatabaseHelper.instance.deleteWeightLog(id);
            _loadData();
          },
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────
// Horizontal 7-Day Date Strip for Day View
// ─────────────────────────────────────────────────

class _HorizontalDateStrip extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  const _HorizontalDateStrip({
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Show 7 days centered or ending on selectedDate: 3 days before, selected, 3 days after
    final days = List.generate(7, (i) => selectedDate.add(Duration(days: i - 3)));

    return Row(
      children: days.map((d) {
        final isSelected = d.year == selectedDate.year &&
            d.month == selectedDate.month &&
            d.day == selectedDate.day;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onDateSelected(d),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest.withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('E').format(d).substring(0, 3),
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        fontSize: 14,
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  final String label;
  const _WeekdayHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// 7-Day Calorie Balance Chart (Anti-Truncation Polish)
// ─────────────────────────────────────────────────

class _WeeklyCalorieCard extends StatelessWidget {
  final List<DailySummary> summaries;
  final double dailyTarget;
  final double workoutMinutes;

  const _WeeklyCalorieCard({
    required this.summaries,
    required this.dailyTarget,
    this.workoutMinutes = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    double totalEaten = 0.0;
    double totalBurned = 0.0;
    for (final s in summaries) {
      totalEaten += s.caloriesEaten;
      totalBurned += s.caloriesBurned;
    }
    final avgNet = summaries.isNotEmpty
        ? (totalEaten - totalBurned) / summaries.length
        : 0.0;

    double maxCalorie = dailyTarget > 0 ? dailyTarget : 1500.0;
    for (final s in summaries) {
      if (s.caloriesEaten > maxCalorie) maxCalorie = s.caloriesEaten;
      if (s.caloriesBurned > maxCalorie) maxCalorie = s.caloriesBurned;
    }
    maxCalorie = maxCalorie * 1.15;

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Anti-truncation Wrap Header
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bar_chart, color: Color(0xFF4ADE80)),
                    const SizedBox(width: 8),
                    Text(
                      '7-Day Calorie Balance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4ADE80).withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Target: ${dailyTarget.toStringAsFixed(0)} kcal',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF16A34A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Net intake (Consumed − Burned) vs Target',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),

            // Legend indicators
            Row(
              children: const [
                _ChartLegend(
                  color: Color(0xFF34D399),
                  label: 'Eaten (Target)',
                ),
                SizedBox(width: 12),
                _ChartLegend(
                  color: Color(0xFFF59E0B),
                  label: 'Eaten (Surplus)',
                ),
                SizedBox(width: 12),
                _ChartLegend(
                  color: Color(0xFFFF5A5F),
                  label: 'Burned',
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Vertical Rounded Pill Bars Area
            SizedBox(
              height: 170,
              child: summaries.isEmpty
                  ? Center(
                      child: Text(
                        'No activity logged in the last 7 days',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: summaries.map((s) {
                        final isToday = s.date == todayStr;
                        return Expanded(
                          child: _SamsungHealthBarColumn(
                            summary: s,
                            targetCalories: dailyTarget,
                            maxCalorie: maxCalorie,
                            isToday: isToday,
                          ),
                        );
                      }).toList(growable: false),
                    ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // 7-day stats row
            Row(
              children: [
                Expanded(
                  child: _StatItem(
                    label: 'Avg Net Intake',
                    value: '${avgNet.toStringAsFixed(0)} kcal',
                    color: avgNet <= dailyTarget
                        ? const Color(0xFF34D399)
                        : const Color(0xFFF59E0B),
                  ),
                ),
                Expanded(
                  child: _StatItem(
                    label: 'Workout Burn',
                    value: '${totalBurned.toStringAsFixed(0)} kcal',
                    color: const Color(0xFFFF5A5F),
                  ),
                ),
                if (workoutMinutes > 0)
                  Expanded(
                    child: _StatItem(
                      label: 'Active Mins',
                      value: '${workoutMinutes.toStringAsFixed(0)}m',
                      color: const Color(0xFFFBBF24),
                    ),
                  )
                else
                  Expanded(
                    child: _StatItem(
                      label: 'Total Eaten',
                      value: '${totalEaten.toStringAsFixed(0)} kcal',
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _SamsungHealthBarColumn extends StatelessWidget {
  final DailySummary summary;
  final double targetCalories;
  final double maxCalorie;
  final bool isToday;

  const _SamsungHealthBarColumn({
    required this.summary,
    required this.targetCalories,
    required this.maxCalorie,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    DateTime date;
    try {
      date = DateTime.parse(summary.date);
    } catch (_) {
      date = DateTime.now();
    }
    final dayLabel = DateFormat('E').format(date);

    const barMaxHeight = 100.0;

    final eaten = summary.caloriesEaten;
    final eatenFraction =
        maxCalorie > 0 ? (eaten / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final eatenBarHeight =
        math.max(eatenFraction * barMaxHeight, eaten > 0 ? 8.0 : 4.0);
    final isSurplus = targetCalories > 0 && eaten > targetCalories;
    final eatenColor = eaten <= 0
        ? colorScheme.surfaceContainerHighest
        : (isSurplus ? const Color(0xFFFB923C) : const Color(0xFF4ADE80));

    final burned = summary.caloriesBurned;
    final burnedFraction =
        maxCalorie > 0 ? (burned / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final burnedBarHeight =
        math.max(burnedFraction * barMaxHeight, burned > 0 ? 8.0 : 4.0);
    final burnedColor = burned <= 0
        ? colorScheme.surfaceContainerHighest
        : const Color(0xFFFF5A5F);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: isToday
          ? BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colorScheme.primary.withAlpha(80),
                width: 1.0,
              ),
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            summary.netCalories > 0
                ? summary.netCalories.toStringAsFixed(0)
                : (eaten > 0 ? eaten.toStringAsFixed(0) : '-'),
            style: TextStyle(
              fontSize: 9,
              fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
              color: isToday ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: barMaxHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 7,
                  height: eatenBarHeight,
                  decoration: BoxDecoration(
                    color: eatenColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 3),
                Container(
                  width: 7,
                  height: burnedBarHeight,
                  decoration: BoxDecoration(
                    color: burnedColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            dayLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
              color: isToday
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          if (isToday)
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────
// Macro Balance Card (Samsung Health Style Actual vs Target)
// ─────────────────────────────────────────────────

class _MacroAdherenceCard extends StatelessWidget {
  final MacroSummary macroSummary;
  final FitnessGoal goal;

  const _MacroAdherenceCard({
    required this.macroSummary,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final totalGrams = macroSummary.totalCarbsGrams +
        macroSummary.totalProteinGrams +
        macroSummary.totalFatGrams;

    final hasData = totalGrams > 0;

    final int targetCarbPct;
    final int targetProteinPct;
    final int targetFatPct;
    final String goalBadgeText;

    switch (goal) {
      case FitnessGoal.weightLoss:
        targetCarbPct = 40;
        targetProteinPct = 35;
        targetFatPct = 25;
        goalBadgeText = 'High Protein';
        break;
      case FitnessGoal.weightGain:
        targetCarbPct = 45;
        targetProteinPct = 30;
        targetFatPct = 25;
        goalBadgeText = 'High Protein';
        break;
      case FitnessGoal.maintenance:
        targetCarbPct = 50;
        targetProteinPct = 25;
        targetFatPct = 25;
        goalBadgeText = 'Balanced Plate';
        break;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pie_chart_outline,
                        color: Color(0xFFFB923C)),
                    const SizedBox(width: 8),
                    Text(
                      'Macro Balance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    goalBadgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Actual Distribution vs Recommended Target',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),

            if (!hasData)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(
                    'No food logs found for this period.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else ...[
              Builder(
                builder: (context) {
                  final isDark = theme.brightness == Brightness.dark;
                  final carbsColor = isDark
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFFD97706);
                  final proteinColor = isDark
                      ? const Color(0xFFFF7E33)
                      : const Color(0xFFEA580C);
                  final fatColor = isDark
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF0284C7);

                  return Column(
                    children: [
                      _MacroBarRow(
                        label: 'Carbohydrates',
                        actualGrams: macroSummary.totalCarbsGrams,
                        actualPct: macroSummary.carbsPercent,
                        targetPct: targetCarbPct,
                        color: carbsColor,
                      ),
                      const SizedBox(height: 12),
                      _MacroBarRow(
                        label: 'Protein',
                        actualGrams: macroSummary.totalProteinGrams,
                        actualPct: macroSummary.proteinPercent,
                        targetPct: targetProteinPct,
                        color: proteinColor,
                      ),
                      const SizedBox(height: 12),
                      _MacroBarRow(
                        label: 'Fat',
                        actualGrams: macroSummary.totalFatGrams,
                        actualPct: macroSummary.fatPercent,
                        targetPct: targetFatPct,
                        color: fatColor,
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MacroBarRow extends StatelessWidget {
  final String label;
  final double actualGrams;
  final double actualPct;
  final int targetPct;
  final Color color;

  const _MacroBarRow({
    required this.label,
    required this.actualGrams,
    required this.actualPct,
    required this.targetPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = (actualPct / 100.0).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$label (${actualGrams.toStringAsFixed(0)}g)',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            Text(
              '${actualPct.toStringAsFixed(1)}% / $targetPct%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────
// Weight & BMI Card (No Truncation & Inline + Log Weight Button)
// ─────────────────────────────────────────────────

class _WeightTrackingCard extends StatelessWidget {
  final List<WeightLog> weightLogs;
  final UserProfile? profile;
  final VoidCallback onLogWeightPressed;
  final ValueChanged<int> onDeleteWeight;

  const _WeightTrackingCard({
    required this.weightLogs,
    required this.profile,
    required this.onLogWeightPressed,
    required this.onDeleteWeight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final currentWeight = weightLogs.isNotEmpty
        ? weightLogs.first.weightKg
        : profile?.weightKg ?? 70.0;
    final heightCm = profile?.heightCm ?? 170.0;
    final bmi = BiometricCalculator.calculateBmi(
      weightKg: currentWeight,
      heightCm: heightCm,
    );
    final bmiCategory = BiometricCalculator.getMohBmiCategory(bmi);

    final bmiColor = switch (bmiCategory) {
      BmiCategory.normal => const Color(0xFF16A34A),
      BmiCategory.overweight => Colors.orange.shade700,
      BmiCategory.obese => Colors.red.shade700,
      BmiCategory.underweight => Colors.blue.shade600,
    };

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.monitor_weight_outlined,
                          color: Colors.teal),
                      const SizedBox(width: 8),
                      Text(
                        'Weight & BMI',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onLogWeightPressed,
                  icon: const Icon(Icons.add, size: 14),
                  label: const Text('Log Weight', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withAlpha(80),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Latest Weight',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${currentWeight.toStringAsFixed(1)} kg',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bmiColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: bmiColor.withAlpha(60)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BMI Score',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              bmi.toStringAsFixed(1),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: bmiColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: bmiColor.withAlpha(40),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  bmiCategory.label,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: bmiColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (weightLogs.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'No weight logs yet. Tap "+ Log Weight" to record.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else ...[
              Text(
                'Recent Entries',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...weightLogs.take(5).map((log) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        log.date,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${log.weightKg.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (log.id != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 14),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () => onDeleteWeight(log.id!),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
