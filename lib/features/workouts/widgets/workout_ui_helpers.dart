/// Role in Architecture: Presentation UI — Workout Shared UI Widgets & Helpers
///
/// What it does: Provides category icons, glass highlight cards, filter chips,
/// scrolling activity tiles, and numeric +/- counters reused across Workout modals.
library;

import 'package:flutter/material.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../models/activity.dart';
import '../models/activity_item.dart';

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

/// Interactive translucent preset pill framed with a specular glass rim.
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

    final selectedBg = colorScheme.primary.withValues(alpha: 0.18);
    final unselectedBg = isDark
        ? const Color(0xFF151821).withValues(alpha: 0.55)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          foregroundPainter: SpecularRimPainter(
            borderRadius: BorderRadius.circular(12),
            isDark: isDark,
            strokeWidth: isSelected ? 1.2 : 0.9,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? selectedBg : unselectedBg,
              borderRadius: BorderRadius.circular(12),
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
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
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
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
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

/// Horizontal category filter chip for filtering exercises by category.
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
    return FilterChip(
      showCheckmark: false,
      avatar: icon != null ? Icon(icon, size: 16) : null,
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
    );
  }
}

/// Scrolling list card displaying an exercise's name, mode, and 30-min burn.
///
/// Uses Material `Card` without `BackdropFilter` so scrolling remains smooth.
class ActivityTile extends StatelessWidget {
  final Activity activity;
  final double userWeightKg;
  final bool isRecommended;
  final VoidCallback onTap;

  const ActivityTile({
    super.key,
    required this.activity,
    required this.userWeightKg,
    required this.isRecommended,
    required this.onTap,
  });

  String _formatCategory(String cat) {
    if (cat.isEmpty) return cat;
    return cat[0].toUpperCase() + cat.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final detectedMode = activity.defaultMode != null
        ? ExerciseMode.fromKey(activity.defaultMode)
        : WorkoutCalculator.detectMode(
            name: activity.name,
            category: activity.category,
          );

    final estBurn30Min = BiometricCalculator.calculateActivityBurn(
      metValue: activity.metValue,
      weightKg: userWeightKg,
      durationMinutes: 30,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: isRecommended ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isRecommended
            ? BorderSide(
                color: colorScheme.primary.withValues(alpha: 0.47),
                width: 1.5,
              )
            : BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.16),
              ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: isRecommended
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          child: Icon(
            iconForWorkoutCategory(activity.category),
            color: isRecommended
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 20,
          ),
        ),
        title: Text(
          activity.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${_formatCategory(activity.category)} • ${detectedMode.label} • ~${estBurn30Min.toStringAsFixed(0)} kcal/30m',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right, size: 18),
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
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
