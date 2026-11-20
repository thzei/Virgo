/// Role in Architecture: Core Shared UI / Liquid Glass Surfaces
/// What it does: Provides `SpecularRimPainter` (0.9px diagonal rim highlight)
/// and `GlassCard` (translucent specular container with optional static blur).
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

export 'ambient_glass_background.dart';

/// Specular gradient rim CustomPainter for Apple Liquid Glass cards, pills, and docks:
/// - 0.9px stroke width
/// - Diagonal LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight)
///   - Dark: [white@0.38, white@0.04, white@0.15]
///   - Light: [white@0.95, white@0.30, #D6CFC4@0.40]
class SpecularRimPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final bool isDark;
  final double strokeWidth;
  final List<Color>? customColors;

  const SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.strokeWidth = 0.9,
    this.customColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || strokeWidth <= 0) return;

    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(strokeWidth / 2);

    final colors = customColors ??
        (isDark
            ? [
                Colors.white.withValues(alpha: 0.38),
                Colors.white.withValues(alpha: 0.04),
                Colors.white.withValues(alpha: 0.15),
              ]
            : [
                Colors.white.withValues(alpha: 0.95),
                Colors.white.withValues(alpha: 0.30),
                AppColors.lightRimMuted.withValues(alpha: 0.40),
              ]);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant SpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.customColors != customColors;
  }
}

/// Reusable Specular GlassCard adhering to Apple Liquid Glass & Sunset Tangerine axioms:
/// - Dark Mode: Translucent gradient fill (#232736 @ 0.68 to #1A1D28 @ 0.62) + 0.9px specular rim
/// - Light Mode: Translucent warm cream (#FAF8F5 @ 0.82) + 0.9px specular rim
/// - Diagonal SpecularRimPainter with inner gloss gradient (zero solid Border.all outlines)
/// - Keep `useBlur: false` (default) inside scrolling lists so Android frames stay smooth;
///   use `useBlur: true` only on static floating overlays or bottom sheets.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadiusGeometry? borderRadius;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool useBlur;
  final double blurSigma;
  final List<BoxShadow>? boxShadow;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.borderWidth = 0.9,
    this.onTap,
    this.useBlur = false,
    this.blurSigma = 16.0,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final BorderRadius radius = borderRadius is BorderRadius
        ? (borderRadius as BorderRadius)
        : BorderRadius.circular(22);

    // Default fills & gradients
    final defaultGradient = isDark && backgroundColor == null
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.darkGlassTop.withValues(alpha: 0.68),
              AppColors.darkGlassBottom.withValues(alpha: 0.62),
            ],
          )
        : null;

    final defaultBg =
        isDark ? null : AppColors.lightSurface.withValues(alpha: 0.82);

    final defaultShadow = isDark
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ];

    final effectiveGradient = gradient ?? defaultGradient;
    final effectiveBg =
        effectiveGradient != null ? null : (backgroundColor ?? defaultBg);
    final effectiveShadow = boxShadow ?? defaultShadow;

    final customRimColors = borderColor != null
        ? [
            borderColor!.withValues(alpha: 0.60),
            borderColor!.withValues(alpha: 0.15),
            borderColor!.withValues(alpha: 0.35),
          ]
        : null;

    Widget content = CustomPaint(
      foregroundPainter: SpecularRimPainter(
        borderRadius: radius,
        isDark: isDark,
        strokeWidth: borderWidth,
        customColors: customRimColors,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveBg,
          gradient: effectiveGradient,
          borderRadius: radius,
          boxShadow: effectiveShadow,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: RadialGradient(
                      center: Alignment.topLeft,
                      radius: 1.2,
                      colors: [
                        Colors.white.withValues(alpha: isDark ? 0.08 : 0.20),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding ?? const EdgeInsets.all(16.0),
              child: Material(
                color: Colors.transparent,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );

    if (useBlur) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: content,
        ),
      );
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: content,
        ),
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }

    return content;
  }
}
