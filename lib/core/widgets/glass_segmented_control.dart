/// Role in Architecture: Core Shared UI / Controls
/// What it does: Renders a borderless iOS-style sliding glass pill track
/// (`LiquidGlassSegmentedControl`) replacing Material SegmentedButton wireframes.
library;

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';

/// A single selectable segment option inside [LiquidGlassSegmentedControl].
@immutable
class GlassSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const GlassSegment({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// iOS Sliding Glass Pill Track (`LiquidGlassSegmentedControl`):
/// - Recessed translucent well (`BorderRadius.circular(16)`, zero outer border, zero divider lines)
/// - Floating translucent thumb capsule (`BorderRadius.circular(12)`) with specular sheen
/// - Minimum 48dp touch target height for accessibility
class LiquidGlassSegmentedControl<T> extends StatelessWidget {
  final T selectedValue;
  final List<GlassSegment<T>> segments;
  final ValueChanged<T> onValueChanged;
  final EdgeInsetsGeometry? margin;
  final double height;

  const LiquidGlassSegmentedControl({
    super.key,
    required this.selectedValue,
    required this.segments,
    required this.onValueChanged,
    this.margin,
    this.height = 48.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = theme.colorScheme.primary;

    final trackColor = isDark
        ? Colors.black.withValues(alpha: 0.26)
        : Colors.black.withValues(alpha: 0.06);

    final unselectedTextColor = AppColors.secondaryText(isDark);

    Widget control = Container(
      height: height,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        children: segments.map((segment) {
          final isSelected = segment.value == selectedValue;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: segment.label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!isSelected) {
                    onValueChanged(segment.value);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  decoration: isSelected
                      ? BoxDecoration(
                          color: accentColor.withValues(
                            alpha: isDark ? 0.22 : 0.16,
                          ),
                          borderRadius: BorderRadius.circular(12.0),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.20),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        )
                      : null,
                  child: CustomPaint(
                    foregroundPainter: isSelected
                        ? SpecularRimPainter(
                            borderRadius: BorderRadius.circular(12.0),
                            isDark: isDark,
                            strokeWidth: 1.0,
                            customColors: [
                              accentColor.withValues(alpha: 0.55),
                              accentColor.withValues(alpha: 0.15),
                              accentColor.withValues(alpha: 0.40),
                            ],
                          )
                        : null,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (segment.icon != null) ...[
                            Icon(
                              segment.icon,
                              size: 16,
                              color: isSelected
                                  ? accentColor
                                  : unselectedTextColor,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? accentColor
                                    : unselectedTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );

    if (margin != null) {
      control = Padding(padding: margin!, child: control);
    }

    return control;
  }
}
