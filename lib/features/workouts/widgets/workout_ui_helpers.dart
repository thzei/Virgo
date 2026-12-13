/// Role in Architecture: Presentation UI — Workout Shared UI Widgets & Helpers
///
/// What it does: Provides category icons, matte highlight cards, filter chips,
/// grouped activity tiles, and numeric +/- counters reused across Workouts.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../models/activity.dart';

/// Formats a workout category title so multi-word names like `"yoga & mobility"`
/// always render with clean title capitalization (`"Yoga & Mobility"`).
String formatWorkoutCategoryLabel(String cat) {
  if (cat.trim().isEmpty) return cat;
  return cat.trim().split(RegExp(r'\s+')).map((word) {
    if (word.isEmpty || word == '&') return word;
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }).join(' ');
}

/// Maps a workout category name (including custom ones) to an intuitive icon.
IconData iconForWorkoutCategory(String category) {
  final lower = category.trim().toLowerCase();
  if (lower.contains('yoga') ||
      lower.contains('mobility') ||
      lower.contains('pilates') ||
      lower.contains('stretch') ||
      lower.contains('flexibility')) {
    return Icons.self_improvement_rounded;
  }
  switch (lower) {
    case 'gym':
      return Icons.fitness_center_rounded;
    case 'calisthenics':
      return Icons.accessibility_new_rounded;
    case 'cardio':
    case 'running':
      return Icons.directions_run_rounded;
    case 'walking':
      return Icons.directions_walk_rounded;
    case 'cycling':
      return Icons.directions_bike_rounded;
    case 'swimming':
      return Icons.pool_rounded;
    case 'sports':
      return Icons.sports_tennis_rounded;
    case 'martial arts':
    case 'boxing':
      return Icons.sports_mma_rounded;
    default:
      return Icons.bolt_rounded;
  }
}

/// Interactive matte preset pill with clean hairline border.
class GlassHighlightCard extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const GlassHighlightCard({
    super.key,
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    return MattePressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: 0.16)
                  : AppColors.well(isDark),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.42)
                    : AppColors.hairline(isDark),
                width: 0.75,
              ),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected ? primary : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color:
                          isSelected ? primary : colorScheme.onSurfaceVariant,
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

/// Horizontal matte category filter pill for filtering exercises by category.
class CategoryFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onSelected;

  const CategoryFilterChip({
    super.key,
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final radius = BorderRadius.circular(14);
    final textColor =
        isSelected ? primary : Theme.of(context).colorScheme.onSurface;

    return MattePressScale(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelected();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : AppColors.surface(isDark),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.42)
                    : AppColors.hairline(isDark),
                width: 0.75,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: textColor),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: textColor,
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

/// Activity row showing exercise name, category, and 30-min calorie burn.
///
/// Set [isGrouped] to `true` when placed inside a parent grouped Layer-1 card.
class ActivityTile extends StatelessWidget {
  final Activity activity;
  final double userWeightKg;
  final bool isRecommended;
  final VoidCallback onTap;
  final bool isGrouped;

  const ActivityTile({
    super.key,
    required this.activity,
    required this.userWeightKg,
    required this.isRecommended,
    required this.onTap,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final estBurn30Min = BiometricCalculator.calculateActivityBurn(
      metValue: activity.metValue,
      weightKg: userWeightKg,
      durationMinutes: 30,
    );

    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    final tile = ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: isRecommended
            ? primary.withValues(alpha: 0.14)
            : AppColors.well(isDark),
        child: Icon(
          iconForWorkoutCategory(activity.category),
          color: isRecommended ? primary : colorScheme.onSurfaceVariant,
          size: 18,
        ),
      ),
      title: Text(
        activity.name,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${formatWorkoutCategoryLabel(activity.category)} • ~${estBurn30Min.toStringAsFixed(0)} kcal',
        style: theme.textTheme.bodySmall?.copyWith(
          fontFeatures: AppColors.tabularFigures,
          color: colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: colorScheme.onSurfaceVariant,
      ),
    );

    if (isGrouped) {
      return Material(
        color: Colors.transparent,
        child: tile,
      );
    }

    return MattePressScale(
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(18),
        child: tile,
      ),
    );
  }
}

/// Compact `[-]` / `[+]` numeric stepper box for Sets, Reps, and Rounds.
class NumericCounter extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const NumericCounter({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.well(isDark),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove, size: 18),
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: AppColors.tabularFigures,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 18),
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
