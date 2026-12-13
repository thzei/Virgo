/// Role in Architecture: Core Shared UI / Background Canvas
/// What it does: Renders Virgo's solid Layer-0 neutral background canvas
/// (True Neutral Carbon #111112 in dark mode, Warm Stone #F5F4F1 in light mode).
library;

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class _AmbientScope extends InheritedWidget {
  const _AmbientScope({required super.child});

  @override
  bool updateShouldNotify(covariant _AmbientScope oldWidget) => false;
}

/// Solid neutral Layer-0 canvas background:
/// - Dark: True Neutral Carbon (#111112)
/// - Light: Warm Stone (#F5F4F1)
///
/// Zero purple casts and zero decorative background blobs so Layer-1 matte
/// cards and floating frosted overlays read with calm flagship clarity.
class AmbientGlassBackground extends StatelessWidget {
  final Widget child;

  const AmbientGlassBackground({
    super.key,
    required this.child,
  });

  /// Returns true if an ancestor [AmbientGlassBackground] is already mounted
  /// in the current widget subtree.
  static bool hasAncestor(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_AmbientScope>() != null;
  }

  /// Wraps [child] in an [AmbientGlassBackground] only when none exists above
  /// [context], preventing redundant background layers while keeping pushed routes clean.
  static Widget wrapIfNeeded(BuildContext context, {required Widget child}) {
    return hasAncestor(context) ? child : AmbientGlassBackground(child: child);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _AmbientScope(
      child: ColoredBox(
        color: AppColors.canvas(isDark),
        child: child,
      ),
    );
  }
}
