/// Role in Architecture: Core Shared UI / Scroll-Aware AppBar
/// What it does: Provides `MatteFrostedAppBar` (a static blurred AppBar whose
/// neutral carbon / warm stone frost intensifies subtly when scrolled) and
/// `MatteScrollHost` to listen to scroll offset without boilerplate.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Transparent-by-default Apple Matte Frosted AppBar.
///
/// Sits cleanly above content with a static `BackdropFilter(sigmaX: 22)`.
/// When [isScrolled] is true, its neutral frosted tint and 0.75px hairline
/// fade smoothly in over 180ms so scrolling text never turns muddy.
class MatteFrostedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool? centerTitle;
  final bool isScrolled;

  const MatteFrostedAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.centerTitle,
    this.isScrolled = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;
    final baseColor = AppColors.canvas(isDark);

    return SizedBox(
      height: kToolbarHeight + topPadding,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: isScrolled ? 22.0 : 0.0,
            sigmaY: isScrolled ? 22.0 : 0.0,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: baseColor.withValues(
                alpha: isScrolled ? (isDark ? 0.84 : 0.88) : 0.0,
              ),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.hairline(isDark).withValues(
                    alpha: isScrolled ? 0.07 : 0.0,
                  ),
                  width: 0.75,
                ),
              ),
            ),
            child: AppBar(
              title: title,
              leading: leading,
              actions: actions,
              centerTitle: centerTitle,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }
}

/// Convenience wrapper that tracks scroll depth of any descendant scrollable
/// and passes `isScrolled` to [builder] without turning screens stateful.
class MatteScrollHost extends StatefulWidget {
  final Widget Function(BuildContext context, bool isScrolled) builder;

  const MatteScrollHost({
    super.key,
    required this.builder,
  });

  @override
  State<MatteScrollHost> createState() => _MatteScrollHostState();
}

class _MatteScrollHostState extends State<MatteScrollHost> {
  bool _isScrolled = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final nextScrolled = notification.metrics.pixels > 6.0;
    if (nextScrolled != _isScrolled) {
      setState(() => _isScrolled = nextScrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.builder(context, _isScrolled),
    );
  }
}
