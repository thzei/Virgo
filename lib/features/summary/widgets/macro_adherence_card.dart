/// Role in Architecture: Presentation UI — Summary Macro Adherence Card
///
/// What it does: Compares actual macronutrient percentages (Carbs, Protein,
/// Fat) over the selected week against the user's fitness goal target ratios.
library;

import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../settings/models/user_profile.dart';

/// Card displaying weekly actual macro percentages vs. goal targets.
class MacroAdherenceCard extends StatelessWidget {
  final MacroSummary macroSummary;
  final FitnessGoal goal;

  const MacroAdherenceCard({
    super.key,
    required this.macroSummary,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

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
                    const Icon(
                      Icons.pie_chart_outline,
                      color: Color(0xFFFB923C),
                    ),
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
            else
              Column(
                children: [
                  MacroBarRow(
                    label: 'Carbohydrates',
                    actualGrams: macroSummary.totalCarbsGrams,
                    actualPct: macroSummary.carbsPercent,
                    targetPct: targetCarbPct,
                    color: AppColors.carbs(isDark),
                  ),
                  const SizedBox(height: 12),
                  MacroBarRow(
                    label: 'Protein',
                    actualGrams: macroSummary.totalProteinGrams,
                    actualPct: macroSummary.proteinPercent,
                    targetPct: targetProteinPct,
                    color: AppColors.protein(isDark),
                  ),
                  const SizedBox(height: 12),
                  MacroBarRow(
                    label: 'Fat',
                    actualGrams: macroSummary.totalFatGrams,
                    actualPct: macroSummary.fatPercent,
                    targetPct: targetFatPct,
                    color: AppColors.fat(isDark),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Progress bar row showing one macronutrient's gram total and percentage split.
class MacroBarRow extends StatelessWidget {
  final String label;
  final double actualGrams;
  final double actualPct;
  final int targetPct;
  final Color color;

  const MacroBarRow({
    super.key,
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
