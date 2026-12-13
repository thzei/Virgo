/// Role in Architecture: Core Shared UI / Dietary Preferences Selector
/// What it does: Renders toggleable Neutral Carbon / Warm Stone pill chips for
/// built-in and user-created dietary preference tags with an optional + Custom button.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'matte_press_scale.dart';

/// Shared pill-chip selector for built-in (`Halal`, `Vegetarian`, `Lactose Free`)
/// and user-created custom dietary preference tags.
class DietaryPreferencesSelector extends StatelessWidget {
  static const Map<String, String> builtInTags = <String, String>{
    'halal': 'Halal',
    'vegetarian': 'Vegetarian',
    'lactose_free': 'Lactose Free',
  };

  final Set<String> selectedTags;
  final Map<String, String> customTags;
  final ValueChanged<String> onToggleTag;
  final VoidCallback? onAddCustomTag;

  const DietaryPreferencesSelector({
    super.key,
    required this.selectedTags,
    this.customTags = const <String, String>{},
    required this.onToggleTag,
    this.onAddCustomTag,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final entries = <MapEntry<String, String>>[
      ...builtInTags.entries,
      ...customTags.entries.where((e) => !builtInTags.containsKey(e.key)),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in entries)
          _DietaryPillChip(
            label: entry.value,
            isSelected: selectedTags.contains(entry.key),
            isDark: isDark,
            primary: primary,
            onTap: () => onToggleTag(entry.key),
          ),
        if (onAddCustomTag != null)
          _CustomAddChip(
            isDark: isDark,
            primary: primary,
            onTap: onAddCustomTag!,
          ),
      ],
    );
  }
}

class _DietaryPillChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final Color primary;
  final VoidCallback onTap;

  const _DietaryPillChip({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);

    return MattePressScale(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : AppColors.well(isDark),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.45)
                    : AppColors.hairline(isDark),
                width: isSelected ? 0.9 : 0.75,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  Icon(Icons.check_rounded, size: 14, color: primary),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? primary
                        : Theme.of(context).colorScheme.onSurface,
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

class _CustomAddChip extends StatelessWidget {
  final bool isDark;
  final Color primary;
  final VoidCallback onTap;

  const _CustomAddChip({
    required this.isDark,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);

    return MattePressScale(
      child: Semantics(
        button: true,
        label: 'Add custom dietary preference',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.well(isDark).withValues(alpha: 0.5),
              borderRadius: radius,
              border: Border.all(
                color: primary.withValues(alpha: 0.35),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 15, color: primary),
                const SizedBox(width: 4),
                Text(
                  'Custom',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primary,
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
