/// Role in Architecture: Core Shared UI / Navigation Dock
/// What it does: Renders the floating Apple Matte Frosted Glass navigation pill
/// with a wide stadium-capsule dual-spring liquid drop indicator supporting
/// instant tap switching and slide-to-preview commit-on-release.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';
import 'matte_noise_texture.dart';

/// Descriptor for one tab inside [MetaballNavBar].
@immutable
class MetaballNavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const MetaballNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

/// Slidable frosted taskbar with a unified dual-spring liquid drop stadium pill.
///
/// Behavior guarantees:
/// - **Tap (`onTapUp`)**: Springs the droplet directly to the tapped tab and
///   calls `onTabSelected` immediately.
/// - **Slide / Drag**: Moves the leading edge under the user's finger while a
///   coupled trailing spring creates an elastic liquid-drop stretch. Page index
///   updates ONLY upon release (`onHorizontalDragEnd`), never mid-drag.
/// - **Cancel**: Springs cleanly back to `activeIndex` without switching pages.
class MetaballNavBar extends StatefulWidget {
  final int activeIndex;
  final List<MetaballNavItem> items;
  final ValueChanged<int> onTabSelected;
  final double height;

  const MetaballNavBar({
    super.key,
    required this.activeIndex,
    required this.items,
    required this.onTabSelected,
    this.height = 68.0,
  });

  @override
  State<MetaballNavBar> createState() => _MetaballNavBarState();
}

class _MetaballNavBarState extends State<MetaballNavBar>
    with TickerProviderStateMixin {
  late final AnimationController _leadController;
  late final AnimationController _trailController;

  double _leadPos = 0.0;
  double _trailPos = 0.0;
  int _hoveredIndex = 0;
  bool _isDragging = false;
  bool _pointerCancelled = false;
  double _trackWidth = 1.0;

  static const SpringDescription _leadSpring = SpringDescription(
    mass: 1.0,
    stiffness: 360.0,
    damping: 26.0,
  );

  static const SpringDescription _trailSpring = SpringDescription(
    mass: 1.0,
    stiffness: 170.0,
    damping: 20.0,
  );

  @override
  void initState() {
    super.initState();
    _leadPos = widget.activeIndex.toDouble();
    _trailPos = _leadPos;
    _hoveredIndex = widget.activeIndex;

    _leadController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() => _leadPos = _leadController.value);
      });
    _trailController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() => _trailPos = _trailController.value);
      });
  }

  @override
  void didUpdateWidget(covariant MetaballNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex && !_isDragging) {
      _hoveredIndex = widget.activeIndex;
      _springBothTo(widget.activeIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _leadController.dispose();
    _trailController.dispose();
    super.dispose();
  }

  void _springBothTo(double target) {
    if ((target - _leadPos).abs() < 0.001) {
      _leadController.stop();
      _leadPos = target;
    } else {
      _leadController.animateWith(
        SpringSimulation(_leadSpring, _leadPos, target, 0.0),
      );
    }

    if ((target - _trailPos).abs() < 0.001) {
      _trailController.stop();
      _trailPos = target;
    } else {
      _trailController.animateWith(
        SpringSimulation(_trailSpring, _trailPos, target, 0.0),
      );
    }
  }

  void _springTrailToward(double target) {
    if ((target - _trailPos).abs() < 0.002) {
      _trailController.stop();
      _trailPos = target;
      return;
    }
    _trailController.animateWith(
      SpringSimulation(_trailSpring, _trailPos, target, 0.0),
    );
  }

  double _slotWidth(double totalWidth) {
    if (widget.items.isEmpty) return 1.0;
    return totalWidth / widget.items.length;
  }

  int _indexForX(double localX) {
    final slotW = _slotWidth(_trackWidth);
    final raw = (localX / slotW).floor();
    return raw.clamp(0, widget.items.length - 1);
  }

  double _posForX(double localX) {
    final slotW = _slotWidth(_trackWidth);
    final raw = (localX / slotW) - 0.5;
    return raw.clamp(0.0, (widget.items.length - 1).toDouble());
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.items.isEmpty) return;
    final tapped = _indexForX(details.localPosition.dx);
    if (tapped != widget.activeIndex) {
      HapticFeedback.selectionClick();
      _hoveredIndex = tapped;
      _springBothTo(tapped.toDouble());
      widget.onTabSelected(tapped);
    }
  }

  void _handleDragStart(DragStartDetails details) {
    _leadController.stop();
    final pos = _posForX(details.localPosition.dx);
    final hovered = _indexForX(details.localPosition.dx);
    setState(() {
      _isDragging = true;
      _leadPos = pos;
      _hoveredIndex = hovered;
    });
    _springTrailToward(pos);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;
    final pos = _posForX(details.localPosition.dx);
    final hovered = _indexForX(details.localPosition.dx);
    if (hovered != _hoveredIndex) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _leadPos = pos;
      _hoveredIndex = hovered;
    });
    _springTrailToward(pos);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    if (_pointerCancelled) {
      _handleDragCancel();
      return;
    }
    final commitIndex = _hoveredIndex;
    setState(() => _isDragging = false);
    _springBothTo(commitIndex.toDouble());
    if (commitIndex != widget.activeIndex) {
      HapticFeedback.lightImpact();
      widget.onTabSelected(commitIndex);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    setState(() {
      _isDragging = false;
      _hoveredIndex = widget.activeIndex;
    });
    _springBothTo(widget.activeIndex.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final secondary = AppColors.secondaryText(isDark);
    final radius = BorderRadius.circular(34.0);
    final highlightedIndex = _isDragging ? _hoveredIndex : widget.activeIndex;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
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
            child: Container(
              height: widget.height,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface.withValues(alpha: 0.86)
                    : AppColors.lightSurface.withValues(alpha: 0.88),
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _trackWidth = math.max(1.0, constraints.maxWidth);
                  return Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => _pointerCancelled = false,
                    onPointerCancel: (_) {
                      _pointerCancelled = true;
                      _handleDragCancel();
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _handleTapUp,
                      onHorizontalDragStart: _handleDragStart,
                      onHorizontalDragUpdate: _handleDragUpdate,
                      onHorizontalDragEnd: _handleDragEnd,
                      onHorizontalDragCancel: _handleDragCancel,
                      child: Stack(
                        children: [
                          // Single Unified Closed Liquid Drop Stadium Pill
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _LiquidDropIndicatorPainter(
                                  itemCount: widget.items.length,
                                  leadPos: _leadPos,
                                  trailPos: _trailPos,
                                  primaryColor: primary,
                                  isDark: isDark,
                                ),
                              ),
                            ),
                          ),
                          // Tab Icons & Crisp 1-Word Labels
                          Row(
                            children: List.generate(widget.items.length, (i) {
                              final item = widget.items[i];
                              final isHighlighted = i == highlightedIndex;
                              return Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: i == widget.activeIndex,
                                  label: item.label,
                                  child: AnimatedOpacity(
                                    duration:
                                        const Duration(milliseconds: 140),
                                    opacity: isHighlighted ? 1.0 : 0.74,
                                    child: AnimatedScale(
                                      scale: (_isDragging && isHighlighted)
                                          ? 1.05
                                          : 1.0,
                                      duration:
                                          const Duration(milliseconds: 140),
                                      curve: Curves.easeOutCubic,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            AnimatedSwitcher(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
                                              child: Icon(
                                                isHighlighted
                                                    ? item.selectedIcon
                                                    : item.icon,
                                                key: ValueKey(
                                                  '${item.label}_$isHighlighted',
                                                ),
                                                size: 21,
                                                color: isHighlighted
                                                    ? primary
                                                    : secondary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.label,
                                              maxLines: 1,
                                              softWrap: false,
                                              overflow: TextOverflow.fade,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: isHighlighted
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isHighlighted
                                                    ? primary
                                                    : secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints ONE closed continuous wide stadium liquid-drop pill driven by coupled
/// leading and trailing springs, with zero harsh outline stroke or over-bloom.
class _LiquidDropIndicatorPainter extends CustomPainter {
  final int itemCount;
  final double leadPos;
  final double trailPos;
  final Color primaryColor;
  final bool isDark;

  const _LiquidDropIndicatorPainter({
    required this.itemCount,
    required this.leadPos,
    required this.trailPos,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (itemCount <= 0 || size.isEmpty) return;

    final slotWidth = size.width / itemCount;
    final centerY = size.height / 2;
    final leadCenterX = (leadPos + 0.5) * slotWidth;
    final trailCenterX = (trailPos + 0.5) * slotWidth;

    final capsuleWidth = math.max(48.0, slotWidth - 6.0);
    final capsuleHeight = math.min(54.0, size.height);
    final halfH = capsuleHeight / 2.0; // 27.0 when height == 54
    final halfW = capsuleWidth / 2.0;

    final leftCenter = math.min(leadCenterX, trailCenterX);
    final rightCenter = math.max(leadCenterX, trailCenterX);
    final spanPx = rightCenter - leftCenter;

    final fillPaint = Paint()
      ..color = primaryColor.withValues(alpha: isDark ? 0.16 : 0.14)
      ..isAntiAlias = true;

    // At rest: wide stadium pill with clean matte tint and zero harsh outline.
    if (spanPx < 1.5) {
      final restRect = Rect.fromCenter(
        center: Offset(leadCenterX, centerY),
        width: capsuleWidth,
        height: capsuleHeight,
      );
      final restRRect = RRect.fromRectAndRadius(
        restRect,
        Radius.circular(halfH),
      );
      canvas.drawRRect(restRRect, fillPaint);
      return;
    }

    // In motion: single smooth closed G1 cubic-Bezier wide-stadium liquid silhouette.
    final gapSlots = (leadPos - trailPos).abs();
    final stretchNorm = (gapSlots / 1.5).clamp(0.0, 1.0);
    final leftIsLead = leadCenterX <= trailCenterX;

    final rLeft = leftIsLead ? halfH : halfH * (1.0 - 0.12 * stretchNorm);
    final rRight = !leftIsLead ? halfH : halfH * (1.0 - 0.12 * stretchNorm);
    final leftCapHalfW =
        math.max(rLeft, halfW * (leftIsLead ? 1.0 : (1.0 - 0.12 * stretchNorm)));
    final rightCapHalfW = math.max(
      rRight,
      halfW * (!leftIsLead ? 1.0 : (1.0 - 0.12 * stretchNorm)),
    );

    // Semicircle centers inside the left & right stadium ends never cross over.
    final leftArcCenter = (leftCenter - leftCapHalfW) + rLeft;
    final rightArcCenter = (rightCenter + rightCapHalfW) - rRight;

    final waistHalfH = halfH * (1.0 - 0.28 * stretchNorm);
    final midX = (leftArcCenter + rightArcCenter) / 2.0;
    final bridgeHandle = (midX - leftArcCenter) * 0.55;
    const k = 0.55228475;

    final dropPath = Path()
      ..moveTo(leftArcCenter, centerY - rLeft)
      // Top pinched bridge leftArc -> mid -> rightArc
      ..cubicTo(
        leftArcCenter + bridgeHandle,
        centerY - rLeft,
        midX - bridgeHandle,
        centerY - waistHalfH,
        midX,
        centerY - waistHalfH,
      )
      ..cubicTo(
        midX + bridgeHandle,
        centerY - waistHalfH,
        rightArcCenter - bridgeHandle,
        centerY - rRight,
        rightArcCenter,
        centerY - rRight,
      )
      // Right semicircular endcap
      ..cubicTo(
        rightArcCenter + rRight * k,
        centerY - rRight,
        rightArcCenter + rRight,
        centerY - rRight * k,
        rightArcCenter + rRight,
        centerY,
      )
      ..cubicTo(
        rightArcCenter + rRight,
        centerY + rRight * k,
        rightArcCenter + rRight * k,
        centerY + rRight,
        rightArcCenter,
        centerY + rRight,
      )
      // Bottom pinched bridge rightArc -> mid -> leftArc
      ..cubicTo(
        rightArcCenter - bridgeHandle,
        centerY + rRight,
        midX + bridgeHandle,
        centerY + waistHalfH,
        midX,
        centerY + waistHalfH,
      )
      ..cubicTo(
        midX - bridgeHandle,
        centerY + waistHalfH,
        leftArcCenter + bridgeHandle,
        centerY + rLeft,
        leftArcCenter,
        centerY + rLeft,
      )
      // Left semicircular endcap
      ..cubicTo(
        leftArcCenter - rLeft * k,
        centerY + rLeft,
        leftArcCenter - rLeft,
        centerY + rLeft * k,
        leftArcCenter - rLeft,
        centerY,
      )
      ..cubicTo(
        leftArcCenter - rLeft,
        centerY - rLeft * k,
        leftArcCenter - rLeft * k,
        centerY - rLeft,
        leftArcCenter,
        centerY - rLeft,
      )
      ..close();

    canvas.drawPath(dropPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidDropIndicatorPainter oldDelegate) {
    return oldDelegate.itemCount != itemCount ||
        oldDelegate.leadPos != leadPos ||
        oldDelegate.trailPos != trailPos ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.isDark != isDark;
  }
}
