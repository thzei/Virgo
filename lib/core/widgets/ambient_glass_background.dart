/// Role in Architecture: Core Shared UI / Background Canvas
/// What it does: Renders Virgo's static ambient Liquid Glass canvas (Obsidian Dark
/// or Warm Light) with soft Sunset Tangerine and Warm Amber radial glows.
library;

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Ambient canvas background for Apple Liquid Glass architecture:
/// - Dark: Obsidian Charcoal (#12141C) with top-right Sunset Tangerine & bottom-left Warm Amber glows
/// - Light: Warm Off-White (#F3EFEA) with soft warm glows
///
/// Keeping this background static behind scrollable lists avoids GPU blur lag on Android.
class AmbientGlassBackground extends StatelessWidget {
  final Widget child;

  const AmbientGlassBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseCanvas = isDark ? AppColors.darkCanvas : AppColors.lightCanvas;

    return Stack(
      children: [
        // Layer 0: Base Canvas Color
        Positioned.fill(
          child: ColoredBox(color: baseCanvas),
        ),

        // Radial Light Glow 1: Top-Right Sunset Tangerine
        Positioned(
          top: -90,
          right: -90,
          width: 340,
          height: 340,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.focusBorderDark.withValues(
                      alpha: isDark ? 0.14 : 0.10,
                    ),
                    AppColors.focusBorderDark.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Radial Light Glow 2: Bottom-Left Warm Amber
        Positioned(
          bottom: 50,
          left: -70,
          width: 300,
          height: 300,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.eatenDark.withValues(
                      alpha: isDark ? 0.10 : 0.08,
                    ),
                    AppColors.eatenDark.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Content Layer
        Positioned.fill(child: child),
      ],
    );
  }
}
