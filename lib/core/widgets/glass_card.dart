/// Role in Architecture: Core Shared UI / Matte & Frosted Surfaces
/// What it does: Provides Layer-1 flat matte `GlassCard`s with 0.75px hairline
/// borders for scrollable content, Apple Matte Frosted Glass overlays
/// (`MatteFrostedSheet`, `showMatteDialog`), `SpecularRimPainter`,
/// `HairlineDivider`, and `SectionHeaderLabel`.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'matte_noise_texture.dart';

export 'ambient_glass_background.dart';

/// Overhead subtle satin rim CustomPainter used on static floating frosted overlays
/// (`MetaballNavBar`, `MatteFrostedSheet`, dialogs, scrolled pills).
class SpecularRimPainter extends CustomPainter {
  final BorderRadius borderRadius;
  final bool isDark;
  final double strokeWidth;
  final List<Color>? customColors;

  const SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.strokeWidth = 0.75,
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
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.05),
                Colors.white.withValues(alpha: 0.03),
              ]
            : [
                Colors.white.withValues(alpha: 0.88),
                Colors.black.withValues(alpha: 0.04),
                Colors.black.withValues(alpha: 0.06),
              ]);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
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

/// Reusable Layer-1 surface container (`GlassCard`):
/// - When `useBlur: false` (default for scrollable content cards): renders a clean,
///   flat matte Layer-1 card (`#1A1A1C` Dark / `#FFFFFF` Light) with a subtle
///   0.75px hairline border (`alpha: 0.07`) and zero drop-shadow or rim bloom.
/// - When `useBlur: true` (floating overlays, dialogs, pills): renders Apple Matte
///   Frosted Glass (`BackdropFilter(sigmaX: 22, sigmaY: 22)` + subtle satin grain
///   + `SpecularRimPainter`).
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
    this.borderWidth = 0.75,
    this.onTap,
    this.useBlur = false,
    this.blurSigma = 22.0,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final BorderRadius radius = borderRadius is BorderRadius
        ? (borderRadius as BorderRadius)
        : BorderRadius.circular(18);

    final effectiveBg = gradient != null
        ? null
        : (backgroundColor ??
            (useBlur
                ? (isDark
                    ? AppColors.darkSurface.withValues(alpha: 0.86)
                    : AppColors.lightSurface.withValues(alpha: 0.90))
                : AppColors.surface(isDark)));

    final effectiveHairline = borderColor != null
        ? borderColor!.withValues(alpha: 0.30)
        : AppColors.hairline(isDark);

    Widget inner = Padding(
      padding: padding ?? const EdgeInsets.all(16.0),
      child: Material(
        color: Colors.transparent,
        child: child,
      ),
    );

    if (useBlur) {
      inner = CustomPaint(
        painter: MatteNoisePainter(isDark: isDark, borderRadius: radius),
        foregroundPainter: SpecularRimPainter(
          borderRadius: radius,
          isDark: isDark,
          strokeWidth: borderWidth,
          customColors: borderColor != null
              ? [
                  borderColor!.withValues(alpha: 0.32),
                  borderColor!.withValues(alpha: 0.12),
                  borderColor!.withValues(alpha: 0.16),
                ]
              : null,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: effectiveBg,
            gradient: gradient,
            borderRadius: radius,
            boxShadow: boxShadow,
          ),
          child: inner,
        ),
      );

      inner = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: inner,
        ),
      );
    } else {
      inner = DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveBg,
          gradient: gradient,
          borderRadius: radius,
          border: borderWidth > 0
              ? Border.all(color: effectiveHairline, width: borderWidth)
              : null,
          boxShadow: boxShadow ?? const <BoxShadow>[],
        ),
        child: inner,
      );
    }

    if (onTap != null) {
      inner = Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: inner,
        ),
      );
    }

    if (margin != null) {
      inner = Padding(padding: margin!, child: inner);
    }

    return inner;
  }
}

/// Crisp `0.75px` hairline separator used between rows inside grouped Layer-1 cards.
class HairlineDivider extends StatelessWidget {
  final double indent;
  final double endIndent;

  const HairlineDivider({
    super.key,
    this.indent = 0,
    this.endIndent = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: SizedBox(
        height: 0.75,
        width: double.infinity,
        child: ColoredBox(color: AppColors.hairline(isDark)),
      ),
    );
  }
}

/// Quiet iOS-style uppercase section header above grouped Layer-1 surfaces.
class SectionHeaderLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionHeaderLabel(
    this.text, {
    super.key,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 8),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: padding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.secondaryText(isDark),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Floating Apple Matte Frosted bottom sheet shell with static 22-sigma
/// BackdropFilter, subtle satin grain, 0.75px specular rim, and top drag handle.
class MatteFrostedSheet extends StatelessWidget {
  final Widget child;
  final double maxHeightFraction;
  final EdgeInsetsGeometry? padding;
  final bool showDragHandle;
  final BorderRadius? borderRadius;

  const MatteFrostedSheet({
    super.key,
    required this.child,
    this.maxHeightFraction = 0.85,
    this.padding,
    this.showDragHandle = true,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius =
        borderRadius ?? const BorderRadius.vertical(top: Radius.circular(28));
    final maxHeight = MediaQuery.of(context).size.height * maxHeightFraction;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22.0, sigmaY: 22.0),
          child: CustomPaint(
            painter: MatteNoisePainter(isDark: isDark, borderRadius: radius),
            foregroundPainter: SpecularRimPainter(
              borderRadius: radius,
              isDark: isDark,
              strokeWidth: 0.75,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface.withValues(alpha: 0.88)
                    : AppColors.lightSurface.withValues(alpha: 0.92),
                borderRadius: radius,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding:
                        padding ?? const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showDragHandle) ...[
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                        Flexible(fit: FlexFit.loose, child: child),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Displays a dialog wrapped in a floating Apple Matte Frosted Glass panel with
/// a crisp 220ms scale + fade entrance.
Future<T?> showMatteDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  EdgeInsets? insetPadding,
  BorderRadius? borderRadius,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final radius = borderRadius ?? BorderRadius.circular(24);
      final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
      return Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: insetPadding ??
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: GlassCard(
          useBlur: true,
          blurSigma: 22.0,
          borderRadius: radius,
          padding: EdgeInsets.zero,
          backgroundColor: isDark
              ? AppColors.darkSurface.withValues(alpha: 0.90)
              : AppColors.lightSurface.withValues(alpha: 0.94),
          child: builder(dialogContext),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
