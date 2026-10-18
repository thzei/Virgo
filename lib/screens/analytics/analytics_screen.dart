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
      final macros = await db.getMacroSummaryBetweenDates(startDateStr, endDateStr);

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
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg)',
                        hintText: 'e.g. 70.5',
                        suffixText: 'kg',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.scale),
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}\.?\d{0,2}')),
                      ],
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed.isNaN || parsed.isInfinite) {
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
                    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);

                    final log = WeightLog(date: dateStr, weightKg: weight);
                    await DatabaseHelper.instance.insertWeightLog(log);

                    // Update user profile reactively if logging for today or latest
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
                      final cat = BiometricCalculator.getMohBmiCategory(bmi).label;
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLogWeightDialog(profile),
        icon: const Icon(Icons.add),
        label: const Text('Log Weight'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                children: [
                  // --- 7-Day Calorie Balance Chart ---
                  _WeeklyCalorieCard(
                    summaries: _weeklySummaries,
                    dailyTarget: targetCalories,
                  ),
                  const SizedBox(height: 16),

                  // --- Suku Suku Separuh / Macro Adherence Card ---
                  _MacroAdherenceCard(macroSummary: _macroSummary),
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
// 7-Day Calorie Balance Chart Widget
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
                      const Icon(Icons.bar_chart, color: Colors.teal),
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.teal.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Target: ${dailyTarget.toStringAsFixed(0)} kcal',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.teal.shade800,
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
            const SizedBox(height: 16),

            // Bar Chart Area
            SizedBox(
              height: 160,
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
                        return Expanded(
                          child: _BarColumn(
                            summary: s,
                            targetCalories: dailyTarget,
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
                    color: avgNet <= dailyTarget ? Colors.teal : Colors.orange,
                  ),
                ),
                Expanded(
                  child: _StatItem(
                    label: 'Total Burned',
                    value: '${totalBurned.toStringAsFixed(0)} kcal',
                    color: Colors.indigo,
                  ),
                ),
                Expanded(
                  child: _StatItem(
                    label: 'Total Eaten',
                    value: '${totalEaten.toStringAsFixed(0)} kcal',
                    color: Colors.amber.shade800,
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

class _BarColumn extends StatelessWidget {
  final DailySummary summary;
  final double targetCalories;

  const _BarColumn({
    required this.summary,
    required this.targetCalories,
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

    final net = summary.netCalories;
    final maxRef = math.max(targetCalories * 1.3, 1000.0);
    final fraction = (net / maxRef).clamp(0.0, 1.0);
    final barHeight = fraction * 110.0;

    final isOverTarget = net > targetCalories && targetCalories > 0;
    final isZero = net <= 0;

    final barColor = isZero
        ? colorScheme.outlineVariant
        : isOverTarget
            ? Colors.orange.shade700
            : Colors.teal.shade600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            net > 0 ? net.toStringAsFixed(0) : '-',
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            height: math.max(barHeight, 4.0),
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            dayLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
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
// Macro Adherence Card (Suku Suku Separuh)
// ─────────────────────────────────────────────────

class _MacroAdherenceCard extends StatelessWidget {
  final MacroSummary macroSummary;

  const _MacroAdherenceCard({required this.macroSummary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final totalGrams = macroSummary.totalCarbsGrams +
        macroSummary.totalProteinGrams +
        macroSummary.totalFatGrams;

    final hasData = totalGrams > 0;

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
                      const Icon(Icons.pie_chart_outline, color: Colors.orange),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Macro Adherence (7-Day)',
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Balanced Plate Split',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Balanced Plate Split (25% Protein, 25% Carbs, 50% Greens)',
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
                    'No food logged in the last 7 days.\nLog meals to view your macro distribution.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else ...[
              // Segmented Macro Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 18,
                  child: Row(
                    children: [
                      if (macroSummary.carbsPercent > 0)
                        Expanded(
                          flex: (macroSummary.carbsPercent * 10).toInt(),
                          child: Container(color: Colors.amber.shade700),
                        ),
                      if (macroSummary.proteinPercent > 0)
                        Expanded(
                          flex: (macroSummary.proteinPercent * 10).toInt(),
                          child: Container(color: Colors.red.shade400),
                        ),
                      if (macroSummary.fatPercent > 0)
                        Expanded(
                          flex: (macroSummary.fatPercent * 10).toInt(),
                          child: Container(color: Colors.teal.shade500),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Macro Metric Badges
              Row(
                children: [
                  Expanded(
                    child: _MacroPill(
                      label: 'Carbs',
                      grams: macroSummary.totalCarbsGrams,
                      percentage: macroSummary.carbsPercent,
                      targetDesc: 'Target: ~50%',
                      color: Colors.amber.shade800,
                    ),
                  ),
                  Expanded(
                    child: _MacroPill(
                      label: 'Protein',
                      grams: macroSummary.totalProteinGrams,
                      percentage: macroSummary.proteinPercent,
                      targetDesc: 'Target: ~25%',
                      color: Colors.red.shade600,
                    ),
                  ),
                  Expanded(
                    child: _MacroPill(
                      label: 'Fat',
                      grams: macroSummary.totalFatGrams,
                      percentage: macroSummary.fatPercent,
                      targetDesc: 'Target: ~25%',
                      color: Colors.teal.shade700,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  final String label;
  final double grams;
  final double percentage;
  final String targetDesc;
  final Color color;

  const _MacroPill({
    required this.label,
    required this.grams,
    required this.percentage,
    required this.targetDesc,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${percentage.toStringAsFixed(1)}%',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          '${grams.toStringAsFixed(1)}g',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          targetDesc,
          style: const TextStyle(fontSize: 9, color: Colors.grey),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────
// Weight Tracking Card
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
      BmiCategory.normal => Colors.green.shade600,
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
                      const Icon(Icons.monitor_weight_outlined, color: Colors.teal),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Weight & BMI Tracking',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onLogWeightPressed,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Check-in'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Asian Biometric Standard (Healthy Weight Range)',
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
                          'Asian Standard',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                    'No weight check-ins recorded yet.\nTap "Check-in" to log your weight.',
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
