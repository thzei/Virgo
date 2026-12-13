/// Role in Architecture: Core Shared UI / Contextual Help Bubble
/// What it does: Renders a subtle `(i)` info icon that opens an anchored,
/// calm Neutral Carbon / Warm Stone speech bubble explaining an option on tap.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

/// Compact `(i)` icon button that reveals an anchored speech-bubble explanation
/// in an overlay when tapped, replacing inline descriptive paragraphs.
class InfoBubbleButton extends StatefulWidget {
  final String? title;
  final String message;
  final double iconSize;

  const InfoBubbleButton({
    super.key,
    required this.message,
    this.title,
    this.iconSize = 16.0,
  });

  @override
  State<InfoBubbleButton> createState() => _InfoBubbleButtonState();
}

class _InfoBubbleButtonState extends State<InfoBubbleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  OverlayEntry? _overlayEntry;
  bool _isAbove = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _scale = Tween<double>(begin: 0.95, end: 1.0).animate(curved);
  }

  @override
  void dispose() {
    _removeOverlayImmediate();
    _controller.dispose();
    super.dispose();
  }

  void _removeOverlayImmediate() {
    final entry = _overlayEntry;
    _overlayEntry = null;
    entry?.remove();
  }

  Future<void> _hideBubble() async {
    if (_overlayEntry == null) return;
    if (mounted) {
      try {
        await _controller.reverse();
      } catch (_) {}
    }
    _removeOverlayImmediate();
  }

  void _toggleBubble() {
    HapticFeedback.selectionClick();
    if (_overlayEntry != null) {
      _hideBubble();
      return;
    }

    final overlay = Overlay.maybeOf(context);
    final renderObj = context.findRenderObject();
    if (overlay == null || renderObj is! RenderBox || !renderObj.hasSize) {
      return;
    }

    final anchorOrigin = renderObj.localToGlobal(Offset.zero);
    final anchorRect = anchorOrigin & renderObj.size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenHeight = MediaQuery.sizeOf(context).height;

    // Prefer opening below unless anchor sits in the bottom 30% of the viewport.
    _isAbove = anchorRect.bottom > screenHeight * 0.68;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayCtx) {
        final bg = isDark ? AppColors.darkWell : Colors.white;
        final border = AppColors.hairline(isDark);
        final primaryText = AppColors.primaryText(isDark);
        final secondaryText = AppColors.secondaryText(isDark);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _hideBubble,
                onPanDown: (_) => _hideBubble(),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: CustomSingleChildLayout(
                  delegate: _BubblePositionDelegate(
                    anchorRect: anchorRect,
                    preferAbove: _isAbove,
                  ),
                  child: FadeTransition(
                    opacity: _opacity,
                    child: ScaleTransition(
                      scale: _scale,
                      alignment: _isAbove
                          ? Alignment.bottomCenter
                          : Alignment.topCenter,
                      child: Material(
                        color: Colors.transparent,
                        child: _BubbleCard(
                          anchorCenterX: anchorRect.center.dx,
                          preferAbove: _isAbove,
                          bg: bg,
                          border: border,
                          isDark: isDark,
                          title: widget.title,
                          message: widget.message,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    _overlayEntry = entry;
    overlay.insert(entry);
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        tooltip: widget.title ?? 'More info',
        icon: Icon(
          Icons.info_outline_rounded,
          size: widget.iconSize,
          color: AppColors.secondaryText(isDark),
        ),
        onPressed: _toggleBubble,
      ),
    );
  }
}

class _BubblePositionDelegate extends SingleChildLayoutDelegate {
  final Rect anchorRect;
  final bool preferAbove;

  const _BubblePositionDelegate({
    required this.anchorRect,
    required this.preferAbove,
  });

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints(
      minWidth: 0,
      maxWidth: (constraints.maxWidth - 32.0).clamp(200.0, 312.0),
      minHeight: 0,
      maxHeight: (constraints.maxHeight - 32.0).clamp(140.0, 420.0),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const horizontalMargin = 16.0;
    const gap = 4.0;

    final maxLeft = (size.width - horizontalMargin - childSize.width)
        .clamp(horizontalMargin, size.width);
    final desiredLeft = anchorRect.center.dx - (childSize.width / 2);
    final left = desiredLeft.clamp(horizontalMargin, maxLeft);

    double top;
    if (preferAbove) {
      top = anchorRect.top - gap - childSize.height;
      if (top < 12.0) {
        top = anchorRect.bottom + gap;
      }
    } else {
      top = anchorRect.bottom + gap;
      if (top + childSize.height > size.height - 16.0) {
        top = (anchorRect.top - gap - childSize.height)
            .clamp(12.0, size.height);
      }
    }
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(covariant _BubblePositionDelegate oldDelegate) {
    return oldDelegate.anchorRect != anchorRect ||
        oldDelegate.preferAbove != preferAbove;
  }
}

class _BubbleCard extends StatelessWidget {
  final double anchorCenterX;
  final bool preferAbove;
  final Color bg;
  final Color border;
  final bool isDark;
  final String? title;
  final String message;
  final Color primaryText;
  final Color secondaryText;

  const _BubbleCard({
    required this.anchorCenterX,
    required this.preferAbove,
    required this.bg,
    required this.border,
    required this.isDark,
    required this.title,
    required this.message,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: 0.75),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.09),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null && title!.isNotEmpty) ...[
              Text(
                title!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
