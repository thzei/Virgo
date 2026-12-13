/// Role in Architecture: Presentation UI — Food Library Row & Filter Chips
///
/// What it does: Renders grouped flat Layer-1 food list rows (with 0.75px
/// hairline dividers and zero BackdropFilter for 60fps ListView scrolling) plus
/// toggleable dietary filter chips used inside the filter sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../models/food_item.dart';

/// Toggleable matte dietary preference chip (`Halal`, `Vegetarian`, custom tags).
class DietaryFilterChip extends StatelessWidget {
  final String label;
  final String tag;
  final Set<String> selected;
  final VoidCallback onToggled;

  const DietaryFilterChip({
    super.key,
    required this.label,
    required this.tag,
    required this.selected,
    required this.onToggled,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected.contains(tag);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final radius = BorderRadius.circular(14);

    return MattePressScale(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            if (isSelected) {
              selected.remove(tag);
            } else {
              selected.add(tag);
            }
            onToggled();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : AppColors.well(isDark),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.45)
                    : AppColors.hairline(isDark),
                width: 0.75,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color:
                    isSelected ? primary : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolling food row designed for grouped hairline Layer-1 lists.
///
/// Keeps `BackdropFilter` off so scrolling `ListView.builder` stays 60fps.
class FoodListTile extends StatelessWidget {
  final FoodItem food;
  final VoidCallback onTap;
  final VoidCallback? onQuickAdd;
  final bool isFirst;
  final bool isLast;
  final bool isGrouped;

  const FoodListTile({
    super.key,
    required this.food,
    required this.onTap,
    this.onQuickAdd,
    this.isFirst = true,
    this.isLast = true,
    this.isGrouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final hairline = AppColors.hairline(isDark);

    final radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(18) : Radius.zero,
      bottom: isLast ? const Radius.circular(18) : Radius.zero,
    );

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        food.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (food.isCustom) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.well(isDark),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Custom',
                          style: TextStyle(
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  food.portionSize,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      '${food.calories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        fontFeatures: AppColors.tabularFigures,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'P: ${food.protein}g • C: ${food.carbs}g • F: ${food.fat}g',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: AppColors.tabularFigures,
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Minimum 48x48dp touch target for Android accessibility.
          SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: IconButton(
                iconSize: 26,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                icon: Icon(
                  Icons.add_circle,
                  color: primary,
                ),
                tooltip: 'Add ${food.name}',
                onPressed: onQuickAdd ?? onTap,
              ),
            ),
          ),
        ],
      ),
    );

    if (!isGrouped) {
      return MattePressScale(
        child: GlassCard(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: rowContent,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: radius,
          border: Border(
            top: isFirst
                ? BorderSide(color: hairline, width: 0.75)
                : BorderSide.none,
            bottom: isLast
                ? BorderSide(color: hairline, width: 0.75)
                : BorderSide.none,
            left: BorderSide(color: hairline, width: 0.75),
            right: BorderSide(color: hairline, width: 0.75),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: rowContent,
              ),
            ),
            if (!isLast) const HairlineDivider(indent: 16, endIndent: 16),
          ],
        ),
      ),
    );
  }
}
