/// Role in Architecture: Presentation UI — Unified Daily Energy & Nutrition Card
///
/// What it does: Renders today's horizontal Calorie Ring (left) alongside stacked
/// Target/Eaten/Burned counters (right), followed inline by the 3 animated
/// Carbs/Protein/Fat macro bars and "+ Log Meal" shortcut in one Layer-1 card.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../meals/meals_screen.dart';
import '../../meals/models/meal_slot.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../../settings/models/user_profile.dart';
import 'today_nutrition_card.dart';

/// Unified Dashboard energy & macro card combining the Calorie Ring, Target/
/// Eaten/Burned stack, Macro Breakdown bars, and "+ Log Meal" shortcut.
class CalorieRingCard extends ConsumerWidget {
  final double target;
  final double consumed;
  final double burned;
  final double remaining;
  final FitnessGoal goal;

  const CalorieRingCard({
    super.key,
    required this.target,
    required this.consumed,
    required this.burned,
    required this.remaining,
    this.goal = FitnessGoal.maintenance,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final currentSlot = MealSlot.fromTime(DateTime.now());
    final macroAsync = ref.watch(todayMacroSummaryProvider);

    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.5) : 0.0;
    final ringColor = remaining >= 0 ? primary : AppColors.burned(isDark);

    final int recCarbPct;
    final int recProteinPct;
    final int recFatPct;
    switch (goal) {
      case FitnessGoal.weightLoss:
        recCarbPct = 40;
        recProteinPct = 35;
        recFatPct = 25;
        break;
      case FitnessGoal.weightGain:
        recCarbPct = 45;
        recProteinPct = 30;
        recFatPct = 25;
        break;
      case FitnessGoal.maintenance:
        recCarbPct = 50;
        recProteinPct = 25;
        recFatPct = 25;
        break;
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header Row + Primary "+ Log Meal" CTA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Daily Calorie Summary',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              MattePressScale(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LogMealScreen(initialMealSlot: currentSlot),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Log Meal'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: primary.withValues(alpha: 0.14),
                    foregroundColor: primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Horizontal Energy Section: Ring on Left, Target/Eaten/Burned Stacked Right
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, animProgress, _) {
                  return SizedBox(
                    height: 116,
                    width: 116,
                    child: CustomPaint(
                      painter: RingPainter(
                        progress: animProgress,
                        backgroundColor: AppColors.well(isDark),
                        progressColor: ringColor,
                        isDark: isDark,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: remaining),
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              builder: (context, animRemaining, _) => Text(
                                animRemaining.toStringAsFixed(0),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                  fontFeatures: AppColors.tabularFigures,
                                  color: ringColor,
                                ),
                              ),
                            ),
                            Text(
                              'kcal left',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CompactEnergyRow(
                      label: 'Target',
                      value: target.toStringAsFixed(0),
                      dotColor: AppColors.target(isDark),
                    ),
                    const SizedBox(height: 10),
                    _CompactEnergyRow(
                      label: 'Eaten',
                      value: consumed.toStringAsFixed(0),
                      dotColor: AppColors.eaten(isDark),
                    ),
                    const SizedBox(height: 10),
                    _CompactEnergyRow(
                      label: 'Burned',
                      value: burned.toStringAsFixed(0),
                      dotColor: AppColors.burned(isDark),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const HairlineDivider(),
          const SizedBox(height: 14),

          // Macro Breakdown Inline
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Macro Breakdown',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Flexible(
                child: Text(
                  '$recCarbPct%C • $recProteinPct%P • $recFatPct%F',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontFeatures: AppColors.tabularFigures,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          macroAsync.when(
            data: (macro) {
              final targetCarbsG =
                  target > 0 ? (target * (recCarbPct / 100.0)) / 4.0 : 0.0;
              final targetProteinG =
                  target > 0 ? (target * (recProteinPct / 100.0)) / 4.0 : 0.0;
              final targetFatG =
                  target > 0 ? (target * (recFatPct / 100.0)) / 9.0 : 0.0;

              return Column(
                children: [
                  MacroHorizontalRow(
                    label: 'Carbs',
                    eatenGrams: macro.totalCarbsGrams,
                    targetGrams: targetCarbsG,
                    recPct: recCarbPct,
                    color: AppColors.carbs(isDark),
                  ),
                  const SizedBox(height: 8),
                  MacroHorizontalRow(
                    label: 'Protein',
                    eatenGrams: macro.totalProteinGrams,
                    targetGrams: targetProteinG,
                    recPct: recProteinPct,
                    color: AppColors.protein(isDark),
                  ),
                  const SizedBox(height: 8),
                  MacroHorizontalRow(
                    label: 'Fat',
                    eatenGrams: macro.totalFatGrams,
                    targetGrams: targetFatG,
                    recPct: recFatPct,
                    color: AppColors.fat(isDark),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _CompactEnergyRow extends StatelessWidget {
  final String label;
  final String value;
  final Color dotColor;

  const _CompactEnergyRow({
    required this.label,
    required this.value,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Text(
          '$value kcal',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            fontFeatures: AppColors.tabularFigures,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

/// Compact vertical stat indicator retained for reuse where needed.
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
                letterSpacing: -0.2,
                fontFeatures: AppColors.tabularFigures,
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

/// Custom circular progress arc painter over a clean Layer-2 well track.
class RingPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;
  final Color progressColor;
  final bool isDark;

  RingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
    this.isDark = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, bgPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0.002) return;

    final sweepAngle = 2 * math.pi * clamped;
    const startAngle = -math.pi / 2;

    final progressPaint = Paint()
      ..color = progressColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.isDark != isDark;
  }
}
