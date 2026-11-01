import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/user_profile.dart';
import '../../models/weight_log.dart';
import '../../providers/user_profile_provider.dart';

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
  bool _isLoading = true;
  List<DailySummary> _weeklySummaries = [];
  MacroSummary _macroSummary = const MacroSummary.zero();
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
      final now = DateTime.now();
      final summaries = await db.getSummariesForLastDays(7, now);

      final startD = now.subtract(const Duration(days: 6));
      final startDateStr = DateFormat('yyyy-MM-dd').format(startD);
      final endDateStr = DateFormat('yyyy-MM-dd').format(now);
      final macros =
          await db.getMacroSummaryBetweenDates(startDateStr, endDateStr);

      final weights = await db.getWeightLogs(limit: 30);

      if (mounted) {
        setState(() {
          _weeklySummaries = summaries;
          _macroSummary = macros;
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
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.value;
    final targetCalories = ref.watch(targetCaloriesProvider);
    final goal = profile?.goal ?? FitnessGoal.maintenance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & History'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Analytics',
            onPressed: _loadData,
          ),
        ],
      ),
      // FAB removed to prevent overlapping card content
      floatingActionButton: null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  // --- 7-Day Calorie Balance Chart ---
                  _WeeklyCalorieCard(
                    summaries: _weeklySummaries,
                    dailyTarget: targetCalories,
                  ),
                  const SizedBox(height: 16),

                  // --- Macro Balance Card (Samsung Health Style) ---
                  _MacroAdherenceCard(
                    macroSummary: _macroSummary,
                    goal: goal,
                  ),
                  const SizedBox(height: 16),

                  // --- Weight Progress & MOH Classification ---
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
              ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────
// 7-Day Calorie Balance Chart (Samsung Health & Mi Fitness Polish)
// ─────────────────────────────────────────────────

class _WeeklyCalorieCard extends StatelessWidget {
  final List<DailySummary> summaries;
  final double dailyTarget;

  const _WeeklyCalorieCard({
    required this.summaries,
    required this.dailyTarget,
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

    // Calculate dynamic scaling ceiling across both Consumed and Burned
    double maxCalorie = dailyTarget > 0 ? dailyTarget : 1500.0;
    for (final s in summaries) {
      if (s.caloriesEaten > maxCalorie) maxCalorie = s.caloriesEaten;
      if (s.caloriesBurned > maxCalorie) maxCalorie = s.caloriesBurned;
    }
    maxCalorie = maxCalorie * 1.15; // 15% headroom

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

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
                      const Icon(Icons.bar_chart, color: Color(0xFF4ADE80)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '7-Day Calorie Balance',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
              children: [
                _ChartLegend(
                  color: const Color(0xFF4ADE80),
                  label: 'Eaten (Target)',
                ),
                const SizedBox(width: 12),
                _ChartLegend(
                  color: const Color(0xFFFB923C),
                  label: 'Eaten (Surplus)',
                ),
                const SizedBox(width: 12),
                _ChartLegend(
                  color: const Color(0xFF38BDF8),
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
                    label: '7-Day Avg Net',
                    value: '${avgNet.toStringAsFixed(0)} kcal',
                    color: avgNet <= dailyTarget
                        ? const Color(0xFF16A34A)
                        : Colors.orange.shade800,
                  ),
                ),
                Expanded(
                  child: _StatItem(
                    label: 'Total Burned',
                    value: '${totalBurned.toStringAsFixed(0)} kcal',
                    color: const Color(0xFF0284C7),
                  ),
                ),
                Expanded(
                  child: _StatItem(
                    label: 'Total Eaten',
                    value: '${totalEaten.toStringAsFixed(0)} kcal',
                    color: Colors.orange.shade800,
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
    final dayLabel = DateFormat('E').format(date); // Mon, Tue...

    const barMaxHeight = 100.0;

    // Consumed bar calculation
    final eaten = summary.caloriesEaten;
    final eatenFraction = maxCalorie > 0 ? (eaten / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final eatenBarHeight = math.max(eatenFraction * barMaxHeight, eaten > 0 ? 8.0 : 4.0);
    final isSurplus = targetCalories > 0 && eaten > targetCalories;
    final eatenColor = eaten <= 0
        ? colorScheme.surfaceContainerHighest
        : (isSurplus ? const Color(0xFFFB923C) : const Color(0xFF4ADE80));

    // Burned bar calculation
    final burned = summary.caloriesBurned;
    final burnedFraction = maxCalorie > 0 ? (burned / maxCalorie).clamp(0.0, 1.0) : 0.0;
    final burnedBarHeight = math.max(burnedFraction * barMaxHeight, burned > 0 ? 8.0 : 4.0);
    final burnedColor = burned <= 0
        ? colorScheme.surfaceContainerHighest
        : const Color(0xFF38BDF8);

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
          // Consumed / Net text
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

          // Dual rounded vertical pill bars
          SizedBox(
            height: barMaxHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Consumed Pill Bar
                Container(
                  width: 7,
                  height: eatenBarHeight,
                  decoration: BoxDecoration(
                    color: eatenColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 3),
                // Burned Pill Bar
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

          // Day label with today indicator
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.pie_chart_outline,
                          color: Color(0xFFFB923C)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Macro Balance',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    goalBadgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Actual 7-day distribution vs recommended target',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            if (!hasData)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(
                    'No food logged in the last 7 days.\nLog meals to view your macro balance.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else ...[
              // Samsung Health Actual vs Target Progress Bars
              _MacroTargetRow(
                label: 'Carbohydrates',
                grams: macroSummary.totalCarbsGrams,
                actualPct: macroSummary.carbsPercent,
                targetPct: targetCarbPct,
                color: const Color(0xFFFB923C),
              ),
              const SizedBox(height: 12),
              _MacroTargetRow(
                label: 'Protein',
                grams: macroSummary.totalProteinGrams,
                actualPct: macroSummary.proteinPercent,
                targetPct: targetProteinPct,
                color: const Color(0xFF4ADE80),
              ),
              const SizedBox(height: 12),
              _MacroTargetRow(
                label: 'Fat',
                grams: macroSummary.totalFatGrams,
                actualPct: macroSummary.fatPercent,
                targetPct: targetFatPct,
                color: const Color(0xFF38BDF8),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MacroTargetRow extends StatelessWidget {
  final String label;
  final double grams;
  final double actualPct;
  final int targetPct;
  final Color color;

  const _MacroTargetRow({
    required this.label,
    required this.grams,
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
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '(${grams.toStringAsFixed(1)}g)',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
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
            // Clean uncrowded header: "Weight & BMI" + Inline "+ Log Weight" button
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
            const SizedBox(height: 4),
            Text(
              'Healthy Weight & BMI Progress',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),

            // Current metrics banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Current Weight',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${currentWeight.toStringAsFixed(1)} kg',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Current BMI',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          bmi.toStringAsFixed(1),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: bmiColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Status',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: bmiColor.withAlpha(25),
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Weight History List
            Text(
              'Recent Check-ins',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            if (weightLogs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Center(
                  child: Text(
                    'No weight check-ins recorded yet.\nTap "Log Weight" above to add your first check-in.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else
              ...List.generate(
                math.min(weightLogs.length, 5),
                (index) {
                  final item = weightLogs[index];
                  double? delta;
                  if (index + 1 < weightLogs.length) {
                    delta = item.weightKg - weightLogs[index + 1].weightKg;
                  }

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.teal,
                      child: Icon(Icons.scale, size: 14, color: Colors.white),
                    ),
                    title: Text(
                      '${item.weightKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(item.date),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (delta != null) ...[
                          Icon(
                            delta > 0
                                ? Icons.arrow_upward
                                : delta < 0
                                    ? Icons.arrow_downward
                                    : Icons.remove,
                            size: 14,
                            color: delta > 0
                                ? Colors.orange
                                : delta < 0
                                    ? Colors.green
                                    : Colors.grey,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${delta.abs().toStringAsFixed(1)} kg',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: delta > 0
                                  ? Colors.orange
                                  : delta < 0
                                      ? Colors.green
                                      : Colors.grey,
                            ),
                          ),
                        ],
                        if (item.id != null)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            color: colorScheme.error,
                            onPressed: () => onDeleteWeight(item.id!),
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
