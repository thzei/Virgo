/// Role in Architecture: Core Shared UI / Navigation Dock
/// What it does: Renders the floating Apple Matte Frosted Glass navigation pill
/// using an authentic 2-blob gooey Liquid Drop transition (stretch, neck pinch,
/// midpoint snap, dual retracting tails, damped bounce landing, and smart
/// middle-tab collapse on multi-tab jumps) plus drag-to-preview commit-on-release.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/app_haptics.dart';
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

/// Slidable frosted taskbar with authentic `liquid_drop_nav_bar` metaball physics.
///
/// Behavior guarantees:
/// - **Tap**: Stretches a gooey neck from the active capsule, snaps cleanly at
///   `t = 0.5` into dual retracting rounded tails, shrinks skipped intermediate
///   tabs while pulling source and destination adjacent, and lands with a
///   damped squash/stretch & lateral slosh bounce (`550ms`).
/// - **Slide / Drag**: Stretches a live liquid bridge from `activeIndex` to the
///   user's finger and previews hovered tabs with haptic ticks; switches pages
///   ONLY upon release (`onHorizontalDragEnd`).
/// - **Cancel**: Snaps cleanly back to `activeIndex` without changing pages.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _dropController;

  late int _fromIndex;
  late int _toIndex;
  int _hoveredIndex = 0;

  bool _isDragging = false;
  bool _pointerCancelled = false;
  double _dragX = 0.0;
  double _trackWidth = 1.0;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.activeIndex;
    _toIndex = widget.activeIndex;
    _hoveredIndex = widget.activeIndex;
    _dropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didUpdateWidget(covariant MetaballNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) return;

    final maxIdx = widget.items.length - 1;
    _fromIndex = _fromIndex.clamp(0, maxIdx);
    _toIndex = _toIndex.clamp(0, maxIdx);
    _hoveredIndex = _hoveredIndex.clamp(0, maxIdx);

    if (widget.activeIndex != oldWidget.activeIndex &&
        !_isDragging &&
        _toIndex != widget.activeIndex) {
      _fromIndex = oldWidget.activeIndex.clamp(0, maxIdx);
      _toIndex = widget.activeIndex.clamp(0, maxIdx);
      _hoveredIndex = _toIndex;
      _dropController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _dropController.dispose();
    super.dispose();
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

  double _clampDragCenterX(double localX) {
    final slotW = _slotWidth(_trackWidth);
    final minX = slotW * 0.5;
    final maxX = math.max(minX, _trackWidth - minX);
    return localX.clamp(minX, maxX);
  }

  void _handleTabTap(int index) {
    if (widget.items.isEmpty) return;
    if (index != widget.activeIndex) {
      AppHaptics.selection();
      setState(() {
        _fromIndex = widget.activeIndex;
        _toIndex = index;
        _hoveredIndex = index;
      });
      _dropController
        ..reset()
        ..forward();
      widget.onTabSelected(index);
    }
  }

  void _handleDragStart(DragStartDetails details) {
    if (widget.items.isEmpty) return;
    _dropController.stop();
    final clampedX = _clampDragCenterX(details.localPosition.dx);
    final hovered = _indexForX(details.localPosition.dx);
    setState(() {
      _isDragging = true;
      _dragX = clampedX;
      _hoveredIndex = hovered;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_isDragging || widget.items.isEmpty) return;
    final clampedX = _clampDragCenterX(details.localPosition.dx);
    final hovered = _indexForX(details.localPosition.dx);
    if (hovered != _hoveredIndex) {
      AppHaptics.selection();
    }
    setState(() {
      _dragX = clampedX;
      _hoveredIndex = hovered;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_isDragging) return;
    if (_pointerCancelled) {
      _handleDragCancel();
      return;
    }

    final commitIndex = _hoveredIndex;
    final currentSlotW = _slotWidth(_trackWidth);
    final releasedSlot =
        ((_dragX / currentSlotW) - 0.5).round().clamp(0, widget.items.length - 1);

    setState(() {
      _isDragging = false;
      _fromIndex = releasedSlot;
      _toIndex = commitIndex;
    });

    if (commitIndex != widget.activeIndex) {
      AppHaptics.light();
      _dropController.forward(from: 0.5);
      widget.onTabSelected(commitIndex);
    } else {
      _dropController.forward(from: 0.65);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    setState(() {
      _isDragging = false;
      _hoveredIndex = widget.activeIndex;
      _fromIndex = widget.activeIndex;
      _toIndex = widget.activeIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final secondary = AppColors.secondaryText(isDark);
    final radius = BorderRadius.circular(34.0);
    final itemCount = widget.items.length;

    if (itemCount == 0) return const SizedBox.shrink();

    final dropletColor = primary.withValues(alpha: isDark ? 0.24 : 0.18);

    return AnimatedBuilder(
      animation: _dropController,
      builder: (context, _) {
        final isTraveling = _dropController.isAnimating && !_isDragging;
        final maxIdx = itemCount - 1;
        final safeFromIndex = _fromIndex.clamp(0, maxIdx);
        final safeToIndex = _toIndex.clamp(0, maxIdx);
        final hasHiddenItems = (safeToIndex - safeFromIndex).abs() > 1;
        final highlightedIndex =
            _isDragging ? _hoveredIndex : widget.activeIndex;

        // Calculate collapse progress (0 -> 1 -> 0) and contracted bar margins.
        double collapseProgress = 0.0;
        if (isTraveling && hasHiddenItems) {
          final tVal = _dropController.value;
          if (tVal < 0.3) {
            collapseProgress = tVal / 0.3;
          } else if (tVal < 0.7) {
            collapseProgress = 1.0;
          } else {
            collapseProgress = 1.0 - (tVal - 0.7) / 0.3;
          }
        }

        double horizontalMargin = 12.0;
        if (isTraveling && hasHiddenItems) {
          final minIdx = math.min(safeFromIndex, safeToIndex);
          final maxHiddenIdx = math.max(safeFromIndex, safeToIndex);
          final hiddenCount = math.max(0, maxHiddenIdx - minIdx - 1);
          final activeCount = math.max(2, itemCount - hiddenCount);

          final desiredTargetMargin = switch (activeCount) {
            <= 2 => 76.0,
            3 => 52.0,
            4 => 32.0,
            _ => 12.0,
          };
          final screenWidth = MediaQuery.sizeOf(context).width;
          final maxSafeMargin = math.max(
            12.0,
            (screenWidth - (activeCount * 68.0)) / 2.0,
          );
          final targetMargin = desiredTargetMargin.clamp(12.0, maxSafeMargin);
          horizontalMargin =
              12.0 + (targetMargin - 12.0) * collapseProgress;
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalMargin,
            0,
            horizontalMargin,
            16,
          ),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurface.withValues(alpha: 0.86)
                        : AppColors.lightSurface.withValues(alpha: 0.88),
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availableWidth =
                          math.max(1.0, constraints.maxWidth);
                      final innerHeight = math.max(1.0, constraints.maxHeight);
                      _trackWidth = availableWidth;

                      final capsuleHeight = math.min(54.0, innerHeight);
                      final wFactors = List<double>.filled(itemCount, 1.0);

                      if (isTraveling && hasHiddenItems) {
                        final minIdx = math.min(safeFromIndex, safeToIndex);
                        final maxHiddenIdx = math.max(safeFromIndex, safeToIndex);
                        final currentWF =
                            (1.0 - collapseProgress).clamp(0.0, 1.0);
                        for (int i = minIdx + 1; i < maxHiddenIdx; i++) {
                          wFactors[i] = currentWF;
                        }
                      }

                      final totalWF = wFactors.fold<double>(
                        0.0,
                        (sum, wf) => sum + wf,
                      );
                      final itemWidths = <double>[];
                      final centers = <double>[];
                      double currentX = 0.0;
                      for (int i = 0; i < itemCount; i++) {
                        final w = availableWidth * (wFactors[i] / totalWF);
                        itemWidths.add(w);
                        centers.add(currentX + w / 2.0);
                        currentX += w;
                      }

                      return Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: (_) => _pointerCancelled = false,
                        onPointerCancel: (_) {
                          _pointerCancelled = true;
                          _handleDragCancel();
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragStart: _handleDragStart,
                          onHorizontalDragUpdate: _handleDragUpdate,
                          onHorizontalDragEnd: _handleDragEnd,
                          onHorizontalDragCancel: _handleDragCancel,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Indicator layer: dragging gooey bridge, traveling drop, or settled stadium pill
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _isDragging
                                        ? _DragLiquidPainter(
                                            anchorCenterX: centers[
                                                widget.activeIndex
                                                    .clamp(0, maxIdx)],
                                            dragCenterX: _dragX,
                                            slotWidth: _slotWidth(availableWidth),
                                            capsuleWidth: math.max(
                                              capsuleHeight,
                                              _slotWidth(availableWidth) - 6.0,
                                            ),
                                            capsuleHeight: capsuleHeight,
                                            color: dropletColor,
                                          )
                                        : (isTraveling
                                            ? _LiquidCapsulePainter(
                                                fromX: centers[safeFromIndex],
                                                toX: centers[safeToIndex],
                                                fromWidth: math.max(
                                                  capsuleHeight,
                                                  itemWidths[safeFromIndex] -
                                                      6.0,
                                                ),
                                                toWidth: math.max(
                                                  capsuleHeight,
                                                  itemWidths[safeToIndex] - 6.0,
                                                ),
                                                capsuleHeight: capsuleHeight,
                                                barHeight: innerHeight,
                                                t: _dropController.value,
                                                color: dropletColor,
                                              )
                                            : _SettledCapsulePainter(
                                                centerX: centers[widget
                                                    .activeIndex
                                                    .clamp(0, maxIdx)],
                                                width: math.max(
                                                  capsuleHeight,
                                                  itemWidths[widget.activeIndex
                                                          .clamp(0, maxIdx)] -
                                                      6.0,
                                                ),
                                                height: capsuleHeight,
                                                color: dropletColor,
                                              )),
                                  ),
                                ),
                              ),

                              // Tab Icons & Crisp 1-Word Labels
                              Row(
                                children: List.generate(itemCount, (i) {
                                  final item = widget.items[i];
                                  final isHighlighted = i == highlightedIndex;

                                  double activeProgress;
                                  if (isTraveling) {
                                    if (i == safeToIndex) {
                                      activeProgress = _dropController.value;
                                    } else if (i == safeFromIndex) {
                                      activeProgress =
                                          1.0 - _dropController.value;
                                    } else {
                                      activeProgress = 0.0;
                                    }
                                  } else {
                                    activeProgress = isHighlighted ? 1.0 : 0.0;
                                  }

                                  final Color contentColor = Color.lerp(
                                    secondary.withValues(alpha: 0.78),
                                    primary,
                                    activeProgress.clamp(0.0, 1.0),
                                  )!;

                                  double currentWF = 1.0;
                                  double currentOpacity = 1.0;
                                  if (isTraveling && hasHiddenItems) {
                                    final minIdx =
                                        math.min(safeFromIndex, safeToIndex);
                                    final maxHiddenIdx =
                                        math.max(safeFromIndex, safeToIndex);
                                    if (i > minIdx && i < maxHiddenIdx) {
                                      currentWF = (1.0 - collapseProgress)
                                          .clamp(0.0, 1.0);
                                      currentOpacity = currentWF;
                                    }
                                  }

                                  return Expanded(
                                    flex: (currentWF * 100)
                                        .toInt()
                                        .clamp(1, 100),
                                    child: Opacity(
                                      opacity: currentOpacity,
                                      child: ClipRect(
                                        child: Align(
                                          alignment: Alignment.center,
                                          widthFactor:
                                              currentWF.clamp(0.01, 1.0),
                                          child: Semantics(
                                            button: true,
                                            selected: i == widget.activeIndex,
                                            label: item.label,
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () => _handleTabTap(i),
                                              child: Center(
                                                child: AnimatedScale(
                                                  scale: (_isDragging &&
                                                          isHighlighted)
                                                      ? 1.05
                                                      : 1.0,
                                                  duration: const Duration(
                                                    milliseconds: 140,
                                                  ),
                                                  curve: Curves.easeOutCubic,
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 6,
                                                      ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          Icon(
                                                            isHighlighted
                                                                ? item
                                                                    .selectedIcon
                                                                : item.icon,
                                                            size: 21,
                                                            color: contentColor,
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            item.label,
                                                            maxLines: 1,
                                                            softWrap: false,
                                                            overflow:
                                                                TextOverflow
                                                                    .clip,
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  isHighlighted
                                                                      ? FontWeight
                                                                          .w700
                                                                      : FontWeight
                                                                          .w500,
                                                              color:
                                                                  contentColor,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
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
      },
    );
  }
}

/// Paints the static settled stadium capsule pill cleanly at rest.
class _SettledCapsulePainter extends CustomPainter {
  final double centerX;
  final double width;
  final double height;
  final Color color;

  const _SettledCapsulePainter({
    required this.centerX,
    required this.width,
    required this.height,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final rect = Rect.fromCenter(
      center: Offset(centerX, size.height / 2.0),
      width: width,
      height: height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(height / 2.0)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SettledCapsulePainter oldDelegate) {
    return oldDelegate.centerX != centerX ||
        oldDelegate.width != width ||
        oldDelegate.height != height ||
        oldDelegate.color != color;
  }
}

/// Direct port of `liquid_drop_nav_bar`'s `LiquidCapsulePainter` with seam-free
/// translucent `saveLayer` compositing for matte glass tinting.
class _LiquidCapsulePainter extends CustomPainter {
  final double fromX;
  final double toX;
  final double fromWidth;
  final double toWidth;
  final double capsuleHeight;
  final double barHeight;
  final double t;
  final Color color;

  const _LiquidCapsulePainter({
    required this.fromX,
    required this.toX,
    required this.fromWidth,
    required this.toWidth,
    required this.capsuleHeight,
    required this.barHeight,
    required this.t,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final needsLayer = color.a < 0.999;
    if (needsLayer) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(255, 255, 255, color.a),
      );
    }

    final paint = Paint()
      ..color = needsLayer ? color.withValues(alpha: 1.0) : color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final double centerY = barHeight / 2.0;
    const double tSnap = 0.5;
    final bool isMovingRight = fromX < toX;
    final double pullX = (toX - fromX) * 0.06;
    final double h = capsuleHeight;
    final double r = h / 2.0;

    if (t < tSnap) {
      // 1. STRETCH & BRIDGE PHASE (0.0 -> 0.5)
      final double linearProgress = t / tSnap;
      final double progress = Curves.easeInQuad.transform(linearProgress);

      final double wSrcCurrent = fromWidth * (1.0 - 0.3 * progress);
      final double wDstCurrent = toWidth * (0.3 + 0.45 * progress);

      final double finalSrcWidth = math.max(wSrcCurrent, h);
      final double finalDstWidth = math.max(wDstCurrent, h);

      final double xSrcCurrent = fromX + pullX * progress;
      final double xDstCurrent = toX - pullX * (1.0 - progress);

      final srcRect = Rect.fromCenter(
        center: Offset(xSrcCurrent, centerY),
        width: finalSrcWidth,
        height: h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(srcRect, Radius.circular(r)),
        paint,
      );

      final dstRect = Rect.fromCenter(
        center: Offset(xDstCurrent, centerY),
        width: finalDstWidth,
        height: h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(dstRect, Radius.circular(r)),
        paint,
      );

      final double x1 = isMovingRight
          ? (xSrcCurrent + finalSrcWidth / 2.0 - r)
          : (xDstCurrent + finalDstWidth / 2.0 - r);
      final double x2 = isMovingRight
          ? (xDstCurrent - finalDstWidth / 2.0 + r)
          : (xSrcCurrent - finalSrcWidth / 2.0 + r);

      final double distance = (x2 - x1).abs();

      if (distance > 0.01 && distance < r * 8.0) {
        final double xMid = (x1 + x2) / 2.0;
        final double neckRadius =
            r * math.max(0.2, math.pow(1.0 - progress, 1.5).toDouble());
        final double dx = distance * 0.3;

        final bridgePath = Path()
          ..moveTo(x1, centerY - r)
          ..cubicTo(
            x1 + dx,
            centerY - r,
            xMid - dx,
            centerY - neckRadius,
            xMid,
            centerY - neckRadius,
          )
          ..cubicTo(
            xMid + dx,
            centerY - neckRadius,
            x2 - dx,
            centerY - r,
            x2,
            centerY - r,
          )
          ..lineTo(x2, centerY + r)
          ..cubicTo(
            x2 - dx,
            centerY + r,
            xMid + dx,
            centerY + neckRadius,
            xMid,
            centerY + neckRadius,
          )
          ..cubicTo(
            xMid - dx,
            centerY + neckRadius,
            x1 + dx,
            centerY + r,
            x1,
            centerY + r,
          )
          ..close();

        canvas.drawPath(bridgePath, paint);
      }
    } else {
      // 2. SNAP, RETRACT & BOUNCE PHASE (0.5 -> 1.0)
      final double tRetract = (t - tSnap) / (1.0 - tSnap);

      final double bounce =
          math.sin(tRetract * math.pi * 3.5) * math.exp(-tRetract * 4.0);
      final double wobbleX = (toX - fromX) *
          0.05 *
          math.sin(tRetract * math.pi * 2.5) *
          math.exp(-tRetract * 4.0);

      final double wSrcSnap = fromWidth * 0.7;
      final double wDstSnap = toWidth * 0.75;
      final double xSrcSnap = fromX + pullX;
      final double xDstSnap = toX;
      final double c1SnapX =
          xSrcSnap + (isMovingRight ? wSrcSnap / 2.0 - r : -wSrcSnap / 2.0 + r);
      final double c2SnapX =
          xDstSnap + (isMovingRight ? -wDstSnap / 2.0 + r : wDstSnap / 2.0 - r);
      final double dSnap = (c2SnapX - c1SnapX).abs();

      final double tailLengthSrc =
          (dSnap / 2.0) * (1.0 - Curves.easeOutQuad.transform(tRetract));
      final double tailLengthDst = (dSnap / 2.0) * (1.0 - tRetract);

      final double xDstCurrent = toX + wobbleX;
      final double wDstBase = toWidth * (0.525 + 0.475 * t);
      final double wDst = wDstBase * (1.0 + 0.16 * bounce);
      final double hDst = capsuleHeight * (1.0 - 0.12 * bounce);
      final double rDst = hDst / 2.0;

      final double finalDstWidth = math.max(wDst, hDst);
      final dstRect = Rect.fromCenter(
        center: Offset(xDstCurrent, centerY),
        width: finalDstWidth,
        height: hDst,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(dstRect, Radius.circular(rDst)),
        paint,
      );

      if (tailLengthDst > 0.01) {
        final double dirDst = isMovingRight ? -1.0 : 1.0;
        final double cDstX = xDstCurrent +
            (isMovingRight
                ? -finalDstWidth / 2.0 + rDst
                : finalDstWidth / 2.0 - rDst);
        canvas.drawPath(
          _getTailPath(cDstX, centerY, rDst, tailLengthDst, dirDst),
          paint,
        );
      }

      final double tSrcRetract = Curves.easeOutQuad.transform(tRetract);
      if (tSrcRetract < 1.0) {
        final double wSrcBase = fromWidth * 0.85;
        final double wSrc = wSrcBase * (1.0 - tSrcRetract);
        final double hSrc = capsuleHeight * (1.0 - tSrcRetract);
        final double rSrc = hSrc / 2.0;
        final double xSrcCurrent =
            fromX + (toX - fromX) * (0.06 + 0.14 * tSrcRetract);
        final double finalSrcWidth = math.max(wSrc, hSrc);

        if (finalSrcWidth > 0.1 && hSrc > 0.1) {
          final srcRect = Rect.fromCenter(
            center: Offset(xSrcCurrent, centerY),
            width: finalSrcWidth,
            height: hSrc,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(srcRect, Radius.circular(rSrc)),
            paint,
          );

          if (tailLengthSrc > 0.01) {
            final double dirSrc = isMovingRight ? 1.0 : -1.0;
            final double cSrcX = xSrcCurrent +
                (isMovingRight
                    ? finalSrcWidth / 2.0 - rSrc
                    : -finalSrcWidth / 2.0 + rSrc);
            canvas.drawPath(
              _getTailPath(cSrcX, centerY, rSrc, tailLengthSrc, dirSrc),
              paint,
            );
          }
        }
      }
    }

    if (needsLayer) {
      canvas.restore();
    }
  }

  Path _getTailPath(
    double centerX,
    double centerY,
    double r,
    double tailLength,
    double dir,
  ) {
    final path = Path();
    double rTip = r * 0.25;
    if (rTip > tailLength * 0.5) {
      rTip = tailLength * 0.5;
    }
    if (tailLength < 0.1 || rTip < 0.05) {
      return path;
    }

    final double xTip = centerX + dir * tailLength;
    final double tipCenter = xTip - dir * rTip;
    final double pTipTopY = centerY - rTip;
    final double pTipBottomY = centerY + rTip;

    path.moveTo(centerX, centerY - r);
    path.cubicTo(
      centerX + dir * tailLength * 0.35,
      centerY - r,
      tipCenter - dir * tailLength * 0.15,
      pTipTopY,
      tipCenter,
      pTipTopY,
    );
    path.arcToPoint(
      Offset(tipCenter, pTipBottomY),
      radius: Radius.circular(rTip),
      clockwise: dir > 0,
    );
    path.cubicTo(
      tipCenter - dir * tailLength * 0.15,
      pTipBottomY,
      centerX + dir * tailLength * 0.35,
      centerY + r,
      centerX,
      centerY + r,
    );
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _LiquidCapsulePainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.fromX != fromX ||
        oldDelegate.toX != toX ||
        oldDelegate.fromWidth != fromWidth ||
        oldDelegate.toWidth != toWidth ||
        oldDelegate.capsuleHeight != capsuleHeight ||
        oldDelegate.barHeight != barHeight ||
        oldDelegate.color != color;
  }
}

/// Paints a live gooey metaball neck while dragging horizontally before snapping
/// cleanly into a traveling capsule, using seam-free `saveLayer` compositing.
class _DragLiquidPainter extends CustomPainter {
  final double anchorCenterX;
  final double dragCenterX;
  final double slotWidth;
  final double capsuleWidth;
  final double capsuleHeight;
  final Color color;

  const _DragLiquidPainter({
    required this.anchorCenterX,
    required this.dragCenterX,
    required this.slotWidth,
    required this.capsuleWidth,
    required this.capsuleHeight,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final needsLayer = color.a < 0.999;
    if (needsLayer) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(255, 255, 255, color.a),
      );
    }

    final paint = Paint()
      ..color = needsLayer ? color.withValues(alpha: 1.0) : color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final centerY = size.height / 2.0;
    final h = capsuleHeight;
    final r = h / 2.0;

    final distPx = (dragCenterX - anchorCenterX).abs();
    final snapDistPx = slotWidth * 1.25;

    if (distPx <= snapDistPx && distPx > 1.5) {
      final t = (distPx / snapDistPx).clamp(0.0, 1.0);
      final anchorW = math.max(h, capsuleWidth * (1.0 - 0.35 * t));
      final dragW = math.max(h, capsuleWidth * (0.72 + 0.28 * t));

      final bool movingRight = dragCenterX >= anchorCenterX;
      final leftX = movingRight ? anchorCenterX : dragCenterX;
      final rightX = movingRight ? dragCenterX : anchorCenterX;
      final leftW = movingRight ? anchorW : dragW;
      final rightW = movingRight ? dragW : anchorW;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(leftX, centerY),
            width: leftW,
            height: h,
          ),
          Radius.circular(r),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(rightX, centerY),
            width: rightW,
            height: h,
          ),
          Radius.circular(r),
        ),
        paint,
      );

      final x1 = leftX + leftW / 2.0 - r;
      final x2 = rightX - rightW / 2.0 + r;
      final gap = x2 - x1;
      if (gap > 0.5) {
        final xMid = (x1 + x2) / 2.0;
        final neckR = r * math.max(0.22, math.pow(1.0 - t, 1.35).toDouble());
        final dx = gap * 0.32;
        final bridge = Path()
          ..moveTo(x1, centerY - r)
          ..cubicTo(x1 + dx, centerY - r, xMid - dx, centerY - neckR, xMid, centerY - neckR)
          ..cubicTo(xMid + dx, centerY - neckR, x2 - dx, centerY - r, x2, centerY - r)
          ..lineTo(x2, centerY + r)
          ..cubicTo(x2 - dx, centerY + r, xMid + dx, centerY + neckR, xMid, centerY + neckR)
          ..cubicTo(xMid - dx, centerY + neckR, x1 + dx, centerY + r, x1, centerY + r)
          ..close();
        canvas.drawPath(bridge, paint);
      }
    } else {
      final dragRect = Rect.fromCenter(
        center: Offset(dragCenterX, centerY),
        width: math.max(h, capsuleWidth),
        height: h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(dragRect, Radius.circular(r)),
        paint,
      );
    }

    if (needsLayer) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DragLiquidPainter oldDelegate) {
    return oldDelegate.anchorCenterX != anchorCenterX ||
        oldDelegate.dragCenterX != dragCenterX ||
        oldDelegate.slotWidth != slotWidth ||
        oldDelegate.capsuleWidth != capsuleWidth ||
        oldDelegate.capsuleHeight != capsuleHeight ||
        oldDelegate.color != color;
  }
}
