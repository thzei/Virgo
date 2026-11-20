/// Role in Architecture: Presentation UI — Daily Calorie Ring Card
///
/// What it does: Renders the circular calorie progress ring ("kcal remaining")
/// alongside Target, Eaten, and Burned summary counters on the Dashboard.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Card displaying today's calorie ring and Target / Eaten / Burned breakdown.
class CalorieRingCard extends StatelessWidget {
  final double target;
  final double consumed;
  final double burned;
  final double remaining;

  const CalorieRingCard({
    super.key,
    required this.target,
    required this.consumed,
    required this.burned,
    required this.remaining,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.5) : 0.0;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Daily Calorie Summary',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              width: 160,
              child: CustomPaint(
                painter: RingPainter(
                  progress: progress,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  progressColor: remaining >= 0
                      ? colorScheme.primary
                      : colorScheme.error,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        remaining.toStringAsFixed(0),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: remaining >= 0
                              ? colorScheme.primary
                              : colorScheme.error,
                        ),
                      ),
                      Text(
                        'kcal remaining',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                CalorieStat(
                  label: 'Target',
                  value: target.toStringAsFixed(0),
                  icon: Icons.flag_rounded,
                  color: AppColors.target(isDark),
                ),
                CalorieStat(
                  label: 'Eaten',
                  value: consumed.toStringAsFixed(0),
                  icon: Icons.restaurant_rounded,
                  color: AppColors.eaten(isDark),
                ),
                CalorieStat(
                  label: 'Burned',
                  value: burned.toStringAsFixed(0),
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.burned(isDark),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact vertical stat indicator for Target, Eaten, or Burned calories.
class CalorieStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const CalorieStat({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
              ),
        ),
      ],
    );
  }
}

/// Custom circular progress arc painter starting at 12 o'clock (`-pi / 2`).
class RingPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;
  final Color progressColor;

  RingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, bgPaint);

    final progressPaint = Paint()
      ..color = progressColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
