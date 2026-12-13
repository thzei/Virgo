/// Role in Architecture: Presentation UI — Dashboard Biometrics Strip
///
/// What it does: Displays BMI, BMR, and TDEE side-by-side in a sleek single-row
/// 3-column stat bar with vertical hairlines and an info link to HealthGuide.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../settings/health_guide_screen.dart';

/// Compact 3-column Layer-1 stat bar summarizing BMI, BMR, and TDEE.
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
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bmiColor = _getBmiColor(bmiCategory, isDark);
    final intFmt = NumberFormat('#,##0');

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Biometrics',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.info_outline,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                tooltip: 'Health & Calculation Guide',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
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
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BMI',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            bmi.toStringAsFixed(1),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontFeatures: AppColors.tabularFigures,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: bmiColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              bmiCategory.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: bmiColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _VerticalHairline(isDark: isDark),
              Expanded(
                flex: 3,
                child: _CompactMetricColumn(
                  label: 'BMR',
                  value: intFmt.format(bmr.round()),
                  unit: 'kcal',
                ),
              ),
              _VerticalHairline(isDark: isDark),
              Expanded(
                flex: 3,
                child: _CompactMetricColumn(
                  label: 'TDEE',
                  value: intFmt.format(tdee.round()),
                  unit: 'kcal',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  final bool isDark;

  const _VerticalHairline({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 0.75,
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: AppColors.hairline(isDark),
    );
  }
}

class _CompactMetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _CompactMetricColumn({
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                unit,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
