import 'dart:ui';
import 'package:flutter/material.dart';

/// Reusable Glassmorphic Container/Card adhering to late-2026 minimalist UI axioms:
/// - Subtle translucency with micro-opaque 1px borders
/// - True AMOLED Black (#12151E @ alpha 0.78, border #242938)
/// - Clean Light (#FFFFFF @ alpha 0.90, border #E2E8F0)
/// - Zero BackdropFilter inside high-frequency scroll lists to prevent GPU lag.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadiusGeometry? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;
  final bool useBlur;
  final double blurSigma;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.onTap,
    this.useBlur = false,
    this.blurSigma = 8.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final radius = borderRadius ?? BorderRadius.circular(20);

    final defaultBg = isDark
        ? const Color(0xFF12151E).withValues(alpha: 0.78)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.90);

    final defaultBorder = isDark
        ? const Color(0xFF242938)
        : const Color(0xFFE2E8F0);

    final effectiveBg = backgroundColor ?? defaultBg;
    final effectiveBorder = borderColor ?? defaultBorder;

    Widget content = Container(
      padding: padding ?? const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: radius,
        border: Border.all(
          color: effectiveBorder,
          width: borderWidth,
        ),
      ),
      child: child,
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
          borderRadius: radius as BorderRadius?,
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
