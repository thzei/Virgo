/// Role in Architecture: Presentation UI — Food Serving Multiplier Sheet
///
/// What it does: Lets users adjust serving count (0.5x–2.0x presets or stepper)
/// and target MealSlot while previewing live scaled calories and macros.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../models/food_item.dart';
import '../models/meal_slot.dart';
import '../providers/daily_log_provider.dart';

/// Idiomatic alias for [PortionMultiplierDialog].
typedef ServingPickerSheet = PortionMultiplierDialog;

/// Frosted Liquid Glass modal sheet for choosing serving multiplier & slot.
///
/// Uses `ConsumerStatefulWidget` so `_servings` and `_slot` stay local while
/// saving calls `ref.read(dailyLogProvider.notifier).addFoodLog(...)`.
class PortionMultiplierDialog extends ConsumerStatefulWidget {
  final FoodItem food;
  final MealSlot mealSlot;

  const PortionMultiplierDialog({
    super.key,
    required this.food,
    required this.mealSlot,
  });

  @override
  ConsumerState<PortionMultiplierDialog> createState() =>
      _PortionMultiplierDialogState();
}

class _PortionMultiplierDialogState
    extends ConsumerState<PortionMultiplierDialog> {
  double _servings = 1.0;
  late MealSlot _slot;

  @override
  void initState() {
    super.initState();
    _slot = widget.mealSlot;
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final totalCalories = food.calories * _servings;
    final totalProtein = food.protein * _servings;
    final totalCarbs = food.carbs * _servings;
    final totalFat = food.fat * _servings;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    final calColor = AppColors.eaten(isDark);
    final proteinColor = AppColors.protein(isDark);
    final carbsColor = AppColors.carbs(isDark);
    final fatColor = AppColors.fat(isDark);

    const servingPresets = [0.5, 1.0, 1.5, 2.0];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
          child: CustomPaint(
            foregroundPainter: SpecularRimPainter(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              isDark: isDark,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E2230).withValues(alpha: 0.94)
                    : const Color(0xFFFAF8F5).withValues(alpha: 0.96),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Header: Food Name + Base Portion + Meal Slot dropdown pill
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food.name,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Base Portion: ${food.portionSize}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CustomPaint(
                            foregroundPainter: SpecularRimPainter(
                              borderRadius: BorderRadius.circular(14),
                              isDark: isDark,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<MealSlot>(
                                  value: _slot,
                                  isDense: true,
                                  icon: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                  items: MealSlot.values.map((s) {
                                    return DropdownMenuItem(
                                      value: s,
                                      child: Text(s.label),
                                    );
                                  }).toList(),
                                  onChanged: (newSlot) {
                                    if (newSlot != null) {
                                      setState(() => _slot = newSlot);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Live 4-Column Macro Summary Card
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Row(
                          children: [
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Calories',
                                value: '${totalCalories.toStringAsFixed(0)} kcal',
                                color: calColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Protein',
                                value: '${totalProtein.toStringAsFixed(1)} g',
                                color: proteinColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Carbs',
                                value: '${totalCarbs.toStringAsFixed(1)} g',
                                color: carbsColor,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.35),
                            ),
                            Expanded(
                              child: _LiveMacroColumn(
                                label: 'Fat',
                                value: '${totalFat.toStringAsFixed(1)} g',
                                color: fatColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Servings Quick Selection Chips
                      const Text(
                        'Select Servings:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (int i = 0; i < servingPresets.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final s = servingPresets[i];
                                  final isSelected =
                                      (_servings - s).abs() < 0.05;
                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () =>
                                          setState(() => _servings = s),
                                      child: CustomPaint(
                                        foregroundPainter: SpecularRimPainter(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          isDark: isDark,
                                          strokeWidth: isSelected ? 1.2 : 0.9,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? colorScheme.primary
                                                    .withValues(alpha: 0.18)
                                                : colorScheme
                                                    .surfaceContainerHighest
                                                    .withValues(alpha: 0.50),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${s}x',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? colorScheme.primary
                                                  : colorScheme
                                                      .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Stepper: [-] 1.0x [+]
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            icon: const Icon(Icons.remove),
                            onPressed: _servings > 0.25
                                ? () => setState(
                                      () => _servings = double.parse(
                                        (_servings - 0.25).toStringAsFixed(2),
                                      ),
                                    )
                                : null,
                          ),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20.0),
                            child: Text(
                              '${_servings}x',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            icon: const Icon(Icons.add),
                            onPressed: _servings < 10.0
                                ? () => setState(
                                      () => _servings = double.parse(
                                        (_servings + 0.25).toStringAsFixed(2),
                                      ),
                                    )
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Cancel | Log Meal buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('Log Meal'),
                              onPressed: () async {
                                await ref
                                    .read(dailyLogProvider.notifier)
                                    .addFoodLog(
                                      itemId: food.id,
                                      name: food.name,
                                      quantity: _servings,
                                      calories: double.parse(
                                        totalCalories.toStringAsFixed(1),
                                      ),
                                      mealSlot: _slot,
                                    );
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Logged ${_servings}x ${food.name} for ${_slot.label} (${totalCalories.toStringAsFixed(0)} kcal)',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveMacroColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _LiveMacroColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
