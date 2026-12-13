/// Role in Architecture: Presentation UI — Dashboard Macro Progress Widgets
///
/// What it does: Provides the animated Carbs/Protein/Fat horizontal progress bar
/// ([MacroHorizontalRow]) rendered inline inside the Dashboard's unified energy
/// & nutrition card.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Compact horizontal macro bar used inside the Dashboard energy & nutrition card.
class MacroHorizontalRow extends StatelessWidget {
  final String label;
  final double eatenGrams;
  final double targetGrams;
  final int recPct;
  final Color color;

  const MacroHorizontalRow({
    super.key,
    required this.label,
    required this.eatenGrams,
    required this.targetGrams,
    required this.recPct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final progress =
        targetGrams > 0 ? (eatenGrams / targetGrams).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            Text(
              '${eatenGrams.toInt()} / ${targetGrams.toInt()} g ($recPct%)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: AppColors.tabularFigures,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: progress),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, animValue, _) => ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: animValue,
              minHeight: 6,
              backgroundColor: AppColors.well(isDark),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }
}
