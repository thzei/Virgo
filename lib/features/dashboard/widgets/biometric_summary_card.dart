/// Role in Architecture: Presentation UI — Dashboard Biometrics Card
///
/// What it does: Displays the user's BMI badge (Asian MOH or WHO range), BMR
/// resting burn, TDEE baseline, and an info shortcut to the Health Guide.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../settings/health_guide_screen.dart';

/// Card summarizing BMI status, resting burn (BMR), and daily baseline (TDEE).
class BiometricSummaryCard extends StatelessWidget {
  final double bmi;
  final BmiCategory bmiCategory;
  final double bmr;
  final double tdee;
  final bool isAthlete;

  const BiometricSummaryCard({
    super.key,
    required this.bmi,
    required this.bmiCategory,
    required this.bmr,
    required this.tdee,
    required this.isAthlete,
  });

  Color _getBmiColor(BmiCategory cat, bool isDark) {
    switch (cat) {
      case BmiCategory.underweight:
        return AppColors.fat(isDark);
      case BmiCategory.normal:
        return AppColors.target(isDark);
      case BmiCategory.overweight:
        return AppColors.eaten(isDark);
      case BmiCategory.obese:
        return AppColors.burned(isDark);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bmiColor = _getBmiColor(bmiCategory, isDark);

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Biometrics',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.info_outline, size: 18),
                      tooltip: 'Health & Calculation Guide',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HealthGuideScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: bmiColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'BMI ${bmi.toStringAsFixed(1)} • ${bmiCategory.label}',
                      style: TextStyle(
                        color: bmiColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: 'BMR',
                    value: '${bmr.toStringAsFixed(0)} kcal',
                    subtitle: 'Resting Burn',
                    icon: Icons.favorite_rounded,
                    color: const Color(0xFFFB7185),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    label: 'TDEE',
                    value: '${tdee.toStringAsFixed(0)} kcal',
                    subtitle: 'Daily Baseline',
                    icon: Icons.bolt_rounded,
                    color: const Color(0xFFFBBF24),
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

/// Highlight tile showing one biometric metric (BMR or TDEE) with icon.
class MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.39),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
