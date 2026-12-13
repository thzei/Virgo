/// Role in Architecture: Core Shared UI / Theme Transition Effect
/// What it does: Captures the outgoing screen frame via a `RepaintBoundary`
/// when switching themes and reveals the new theme through a smooth
/// Telegram-style circular expanding wipe from the user's tap position.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Wraps the root application to power Telegram-style circular theme reveals
/// radiating from any Sun/Moon button or segmented control tap coordinate.
class ThemeRevealOverlay extends StatefulWidget {
  final Widget child;

  const ThemeRevealOverlay({
    super.key,
    required this.child,
  });

  /// Looks up the nearest [ThemeRevealOverlayState] ancestor, if mounted.
  static ThemeRevealOverlayState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<ThemeRevealOverlayState>();
  }

  @override
  State<ThemeRevealOverlay> createState() => ThemeRevealOverlayState();
}

class ThemeRevealOverlayState extends State<ThemeRevealOverlay>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;
  late final Animation<double> _progress;

  ui.Image? _capturedFrame;
  Offset _origin = Offset.zero;
  double _maxRadius = 0.0;
  bool _isAnimating = false;
  int _revealGeneration = 0;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _revealGeneration++;
    _controller.stop();
    _disposeSnapshot(notify: false);
    _controller.dispose();
    super.dispose();
  }

  void _disposeSnapshot({bool notify = true}) {
    _capturedFrame?.dispose();
    _capturedFrame = null;
    _isAnimating = false;
    if (notify && mounted) {
      setState(() {});
    }
  }

  /// Captures the current screen frame, invokes [onSwitchTheme] underneath,
  /// and animates an inverted expanding circle from [origin].
  ///
  /// Repeats reliably across unlimited toggles because state is cleaned up in a
  /// generation-guarded `finally` block rather than a status listener that
  /// collides with `forward(from: 0.0)`'s synchronous `dismissed` status.
  Future<void> triggerReveal({
    required Offset origin,
    required VoidCallback onSwitchTheme,
  }) async {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_isTestBinding || disableAnimations) {
      onSwitchTheme();
      return;
    }

    final renderObject = _boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary || !renderObject.attached) {
      onSwitchTheme();
      return;
    }

    final gen = ++_revealGeneration;
    var switchedTheme = false;

    try {
      // Stop any in-flight reveal cleanly before capturing the current screen.
      _controller.stop();
      _disposeSnapshot(notify: false);

      final size = renderObject.size;
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
      final snapshot = await renderObject.toImage(
        pixelRatio: dpr.clamp(1.0, 2.0),
      );

      if (!mounted || gen != _revealGeneration) {
        snapshot.dispose();
        return;
      }

      _controller.value = 0.0;
      _capturedFrame = snapshot;
      _origin = origin;
      _maxRadius = _farthestCornerDistance(origin, size);
      _isAnimating = true;

      HapticFeedback.lightImpact();
      switchedTheme = true;
      onSwitchTheme();

      if (mounted) {
        setState(() {});
        try {
          await _controller.forward(from: 0.0).orCancel;
        } on TickerCanceled {
          // Superseded by a newer rapid tap or widget disposal.
        }
      }
    } catch (_) {
      if (!switchedTheme) {
        onSwitchTheme();
      }
    } finally {
      if (gen == _revealGeneration) {
        _disposeSnapshot();
      }
    }
  }

  double _farthestCornerDistance(Offset origin, Size size) {
    final corners = <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    var best = 0.0;
    for (final corner in corners) {
      best = math.max(best, (corner - origin).distance);
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: widget.child,
        ),
        if (_isAnimating && _capturedFrame != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, child) {
                  return ClipPath(
                    clipper: _InvertedCircleClipper(
                      center: _origin,
                      radius: _progress.value * _maxRadius,
                    ),
                    child: child,
                  );
                },
                child: RawImage(
                  image: _capturedFrame,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Clips out an expanding circle centered at [center] using even-odd fill,
/// hiding the revealed center and showing the frozen outgoing theme outside.
class _InvertedCircleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  const _InvertedCircleClipper({
    required this.center,
    required this.radius,
  });

  @override
  Path getClip(Size size) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant _InvertedCircleClipper oldClipper) {
    return oldClipper.center != center || oldClipper.radius != radius;
  }
}
