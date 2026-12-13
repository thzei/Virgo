/// Role in Architecture: Core Shared UI / Kinetic Micro-Interactions
/// What it does: Provides `MattePressScale` (tactile 0.97 press bounce),
/// `MatteEntrance` (test-safe micro-staggered card reveal), and
/// `MatteSwipeDeleteBackground` (clean flat Coral Red swipe-to-remove strip).
library;

import 'package:flutter/material.dart';

/// Scales [child] gently down to [scale] (`0.97` by default) while touched
/// and springs back smoothly over 130ms on release.
///
/// Uses a raw [Listener] rather than a [GestureDetector] so it never steals
/// taps or competes in the gesture arena with inner [InkWell]s or [ListView]s.
class MattePressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final bool enabled;

  const MattePressScale({
    super.key,
    required this.child,
    this.scale = 0.97,
    this.enabled = true,
  });

  @override
  State<MattePressScale> createState() => _MattePressScaleState();
}

class _MattePressScaleState extends State<MattePressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: Duration(milliseconds: _pressed ? 75 : 130),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Subtle staggered fade + 8px vertical entrance for hero cards and feed tiles.
///
/// Automatically renders immediately (zero delay) under widget tests or when
/// system reduce-motion is enabled.
class MatteEntrance extends StatefulWidget {
  final Widget child;
  final int index;

  const MatteEntrance({
    super.key,
    required this.child,
    this.index = 0,
  });

  @override
  State<MatteEntrance> createState() => _MatteEntranceState();
}

class _MatteEntranceState extends State<MatteEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool _started = false;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_isTestBinding || disableAnimations) {
      _controller.value = 1.0;
      return;
    }

    final delayMs = (widget.index.clamp(0, 6)) * 35;
    if (delayMs == 0) {
      _controller.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isTestBinding) return widget.child;

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

/// Clean flat Coral Red swipe-to-remove background strip shown behind
/// `Dismissible` rows on right-to-left swipe.
class MatteSwipeDeleteBackground extends StatelessWidget {
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry margin;

  const MatteSwipeDeleteBackground({
    super.key,
    this.borderRadius = BorderRadius.zero,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    const coralRed = Color(0xFFEF4444);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: coralRed,
        borderRadius: borderRadius,
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.delete_outline_rounded,
            color: Colors.white,
            size: 20,
          ),
          SizedBox(width: 6),
          Text(
            'Remove',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
