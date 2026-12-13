/// Role in Architecture: Core Shared UI / Controls
/// What it does: Renders a borderless iOS-style sliding matte pill track
/// (`LiquidGlassSegmentedControl`) over Layer-2 well surfaces with haptics.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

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

/// iOS Sliding Matte Pill Track (`LiquidGlassSegmentedControl`):
/// - Layer-2 recessed well (`#242427` Dark / `#ECEAE4` Light), zero divider lines
/// - Sliding elevated matte thumb (`BorderRadius.circular(12)`) with 0.75px hairline
/// - Fires subtle haptic feedback on selection and supports global tap offset reporting
/// - Minimum 48dp touch target height for accessibility
class LiquidGlassSegmentedControl<T> extends StatelessWidget {
  final T selectedValue;
  final List<GlassSegment<T>> segments;
  final ValueChanged<T> onValueChanged;
  final void Function(T value, Offset globalTapOffset)? onValueChangedWithOffset;
  final EdgeInsetsGeometry? margin;
  final double height;

  const LiquidGlassSegmentedControl({
    super.key,
    required this.selectedValue,
    required this.segments,
    required this.onValueChanged,
    this.onValueChangedWithOffset,
    this.margin,
    this.height = 48.0,
  });

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = AppColors.primary(isDark);
    final unselectedTextColor = AppColors.secondaryText(isDark);
    final selectedIndex = segments
        .indexWhere((segment) => segment.value == selectedValue)
        .clamp(0, segments.length - 1);

    Widget control = Container(
      height: height,
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: AppColors.well(isDark),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / segments.length;
          final thumbLeft = selectedIndex * segmentWidth;

          return Stack(
            children: [
              // Sliding Matte Pill Thumb
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: thumbLeft,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkElevatedThumb
                        : AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(
                      color: AppColors.hairline(isDark),
                      width: 0.75,
                    ),
                    boxShadow: isDark
                        ? const <BoxShadow>[]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                  ),
                ),
              ),

              // Interactive labels layered cleanly above the sliding pill
              Row(
                children: segments.map((segment) {
                  final isSelected = segment.value == selectedValue;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: segment.label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          if (!isSelected) {
                            HapticFeedback.selectionClick();
                            if (onValueChangedWithOffset != null) {
                              onValueChangedWithOffset!(
                                segment.value,
                                details.globalPosition,
                              );
                            } else {
                              onValueChanged(segment.value);
                            }
                          }
                        },
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (segment.icon != null) ...[
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Icon(
                                    segment.icon,
                                    key: ValueKey('${segment.label}_$isSelected'),
                                    size: 16,
                                    color: isSelected
                                        ? accentColor
                                        : unselectedTextColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 180),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? accentColor
                                        : unselectedTextColor,
                                  ),
                                  child: Text(
                                    segment.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );

    if (margin != null) {
      control = Padding(padding: margin!, child: control);
    }

    return control;
  }
}
