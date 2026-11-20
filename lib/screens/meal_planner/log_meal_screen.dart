import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/daily_log.dart';
import '../../models/meal_slot.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import 'food_search_screen.dart';

export 'food_search_screen.dart' show PortionMultiplierDialog;

/// Redesigned Meals tab matching Samsung Health's Food screen architecture.
/// 1. Top Card: Today's Nutrition Summary (calories eaten vs target + 3 horizontal macro bars)
/// 2. Below: 5 Meal Slot Cards (Breakfast, Lunch, Afternoon Snack, Dinner, Late Snack)
/// 3. Prominent '+ Add' buttons open the Food Search & Selection screen pre-locked to that slot.
class LogMealScreen extends ConsumerStatefulWidget {
  final MealSlot? initialMealSlot;

  const LogMealScreen({
    super.key,
    this.initialMealSlot,
  });

  @override
  ConsumerState<LogMealScreen> createState() => _LogMealScreenState();
}

class _LogMealScreenState extends ConsumerState<LogMealScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialMealSlot != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openSearchForSlot(widget.initialMealSlot!);
      });
    }
  }

  void _openSearchForSlot(MealSlot slot) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodSearchScreen(mealSlot: slot),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final logState = ref.watch(dailyLogProvider);
    final targetCalories = ref.watch(targetCaloriesProvider);
    final profile = ref.watch(userProfileProvider).value;
    final macroAsync = ref.watch(todayMacroSummaryProvider);
    final currentSlot = MealSlot.fromTime(DateTime.now());

    final goal = profile?.goal ?? FitnessGoal.maintenance;
    final int recCarbPct;
    final int recProteinPct;
    final int recFatPct;

    switch (goal) {
      case FitnessGoal.weightLoss:
        recCarbPct = 40;
        recProteinPct = 35;
        recFatPct = 25;
        break;
      case FitnessGoal.weightGain:
        recCarbPct = 45;
        recProteinPct = 30;
        recFatPct = 25;
        break;
      case FitnessGoal.maintenance:
        recCarbPct = 50;
        recProteinPct = 25;
        recFatPct = 25;
        break;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meals & Nutrition'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(dailyLogProvider.notifier).loadTodayLogs();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
          children: [
            // ─── SEARCH BAR TRIGGER ───
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openSearchForSlot(currentSlot),
              child: IgnorePointer(
                child: TextField(
                  readOnly: true,
                  decoration: InputDecoration(
                    hintText: 'Search Verified Food Library...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ─── TOP CARD: TODAY'S NUTRITION SUMMARY (Samsung Health) ───
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Today's Nutrition Summary",
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(25),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${logState.totalCaloriesConsumed.toStringAsFixed(0)} / ${targetCalories.toStringAsFixed(0)} kcal',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: targetCalories > 0
                            ? (logState.totalCaloriesConsumed / targetCalories)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 8,
                        backgroundColor:
                            colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          logState.totalCaloriesConsumed > targetCalories
                              ? Colors.orange.shade800
                              : const Color(0xFF4ADE80),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3 Clean Horizontal Progress Bars for Carbs, Protein, Fat
                    macroAsync.when(
                      data: (macro) {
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

                        final targetCarbsG = targetCalories > 0
                            ? (targetCalories * (recCarbPct / 100.0)) / 4.0
                            : 0.0;
                        final targetProteinG = targetCalories > 0
                            ? (targetCalories * (recProteinPct / 100.0)) / 4.0
                            : 0.0;
                        final targetFatG = targetCalories > 0
                            ? (targetCalories * (recFatPct / 100.0)) / 9.0
                            : 0.0;

                        return Column(
                          children: [
                            _MacroHorizontalBar(
                              label: 'Carbs',
                              eatenGrams: macro.totalCarbsGrams,
                              targetGrams: targetCarbsG,
                              recPct: recCarbPct,
                              color: carbsColor,
                            ),
                            const SizedBox(height: 10),
                            _MacroHorizontalBar(
                              label: 'Protein',
                              eatenGrams: macro.totalProteinGrams,
                              targetGrams: targetProteinG,
                              recPct: recProteinPct,
                              color: proteinColor,
                            ),
                            const SizedBox(height: 10),
                            _MacroHorizontalBar(
                              label: 'Fat',
                              eatenGrams: macro.totalFatGrams,
                              targetGrams: targetFatG,
                              recPct: recFatPct,
                              color: fatColor,
                            ),
                          ],
                        );
                      },
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12.0),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ─── 5 MEAL SLOT CARDS ───
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daily Meal Slots',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${logState.foodCount} foods logged',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            ...MealSlot.values.map((slot) {
              final slotLogs = logState.logsForSlot(slot);
              final slotCalories = logState.caloriesForSlot(slot);
              final isCurrent = slot == currentSlot;

              return _MealSlotSectionCard(
                slot: slot,
                logs: slotLogs,
                slotCalories: slotCalories,
                targetCalories: targetCalories,
                isCurrentSlot: isCurrent,
                onAddPressed: () => _openSearchForSlot(slot),
                onDeleteLog: (id) {
                  ref.read(dailyLogProvider.notifier).deleteLog(id);
                },
              );
            }),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _MacroHorizontalBar extends StatelessWidget {
  final String label;
  final double eatenGrams;
  final double targetGrams;
  final int recPct;
  final Color color;

  const _MacroHorizontalBar({
    required this.label,
    required this.eatenGrams,
    required this.targetGrams,
    required this.recPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction =
        targetGrams > 0 ? (eatenGrams / targetGrams).clamp(0.0, 1.0) : 0.0;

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
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${eatenGrams.toInt()} / ${targetGrams.toInt()} g ($recPct%)',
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
            minHeight: 6,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _MealSlotSectionCard extends StatelessWidget {
  final MealSlot slot;
  final List<DailyLog> logs;
  final double slotCalories;
  final double targetCalories;
  final bool isCurrentSlot;
  final VoidCallback onAddPressed;
  final ValueChanged<int> onDeleteLog;

  const _MealSlotSectionCard({
    required this.slot,
    required this.logs,
    required this.slotCalories,
    required this.targetCalories,
    required this.isCurrentSlot,
    required this.onAddPressed,
    required this.onDeleteLog,
  });

  String _getRecommendedRange() {
    final target = targetCalories > 0 ? targetCalories : 2000.0;
    switch (slot) {
      case MealSlot.breakfast:
        final min = (target * 0.20).round();
        final max = (target * 0.25).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.lunch:
        final min = (target * 0.30).round();
        final max = (target * 0.35).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.afternoonSnack:
        final min = (target * 0.08).round();
        final max = (target * 0.12).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.dinner:
        final min = (target * 0.25).round();
        final max = (target * 0.30).round();
        return 'Rec: $min – $max kcal';
      case MealSlot.lateSnack:
        final min = (target * 0.04).round();
        final max = (target * 0.08).round();
        return 'Rec: $min – $max kcal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasLogs = logs.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: hasLogs || isCurrentSlot ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isCurrentSlot
            ? BorderSide(color: colorScheme.primary.withAlpha(120), width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Icon, Slot Name, Recommended range, Subtotal, and + Add Button
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: isCurrentSlot
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  child: Icon(
                    slot.icon,
                    size: 18,
                    color: isCurrentSlot
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            slot.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (isCurrentSlot) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withAlpha(25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'NOW',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${slot.timeRange} • ${_getRecommendedRange()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${slotCalories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: hasLogs
                            ? Colors.orange.shade800
                            : colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                      onPressed: onAddPressed,
                      icon: const Icon(Icons.add, size: 14),
                      label: const Text('Add', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),

            // Logged food items
            if (hasLogs) ...[
              const Divider(height: 18),
              ...logs.map((log) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${log.name} (${log.quantityOrDuration} serving)',
                          style: const TextStyle(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '+${log.calories.toStringAsFixed(0)} kcal',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade800,
                            ),
                          ),
                          if (log.id != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 14),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => onDeleteLog(log.id!),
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
