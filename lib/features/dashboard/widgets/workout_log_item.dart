/// Role in Architecture: Presentation UI — Dashboard Workout Log Row
///
/// What it does: Displays a single swipe-to-remove workout entry with clean
/// Coral Red dismiss feedback, Undo snackbar restore, and formatted subtitles.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../meals/models/daily_log.dart';
import '../../meals/providers/daily_log_provider.dart';

/// Single dismissible workout log row shown under "Today's Workouts".
///
/// Set [isGrouped] to `true` when placed inside a parent `ClipRRect`-clipped
/// grouped Layer-1 card.
class WorkoutLogItem extends ConsumerWidget {
  final DailyLog log;
  final bool isGrouped;

  const WorkoutLogItem({
    super.key,
    required this.log,
    this.isGrouped = false,
  });

  String _formatWeight(double kg) {
    return kg == kg.roundToDouble()
        ? kg.toStringAsFixed(0)
        : kg.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final burnColor = AppColors.burned(isDark);

    // Strip any legacy [Day X] prefix from title and display compact "Day X" tag.
    final dayPrefixMatch =
        RegExp(r'^\[Day\s+(\d+)\]\s*(.*)$').firstMatch(log.name);
    final cleanName =
        dayPrefixMatch != null ? dayPrefixMatch.group(2)! : log.name;
    final legacyProgramLabel =
        dayPrefixMatch != null ? 'Day ${dayPrefixMatch.group(1)}' : null;
    final slotProgramMatch = log.mealSlot != null
        ? RegExp(r'^Day\s+(\d+)').firstMatch(log.mealSlot!)
        : null;
    final programLabel = slotProgramMatch != null
        ? 'Day ${slotProgramMatch.group(1)}'
        : legacyProgramLabel;

    final parts = <String>[];
    if (programLabel != null && programLabel.isNotEmpty) {
      parts.add(programLabel);
    }
    if (log.setsCount != null && log.repsCount != null) {
      final unit = cleanName.toLowerCase().contains('plank') ? 'sec' : 'reps';
      parts.add('${log.setsCount} sets × ${log.repsCount} $unit');
      if (log.weightLiftedKg != null && log.weightLiftedKg! > 0) {
        parts.add('${_formatWeight(log.weightLiftedKg!)} kg');
      }
    }
    if (log.distanceKm != null && log.distanceKm! > 0) {
      parts.add('${log.distanceKm!.toStringAsFixed(2)} km');
    }
    if (log.skipsCount != null && log.skipsCount! > 0) {
      parts.add('${log.skipsCount} skips');
    }
    if (log.roundsCount != null && log.roundsCount! > 0) {
      parts.add('${log.roundsCount} rounds');
    }
    parts.add('${log.quantityOrDuration.toStringAsFixed(0)} mins');
    final details = parts.join(' • ');

    final tile = ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: burnColor.withValues(alpha: 0.14),
        child: Icon(
          Icons.local_fire_department_rounded,
          color: burnColor,
          size: 18,
        ),
      ),
      title: Text(
        cleanName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        details,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontSize: 11.5,
          fontFeatures: AppColors.tabularFigures,
        ),
      ),
      trailing: Text(
        '-${log.calories.toStringAsFixed(0)} kcal',
        style: TextStyle(
          color: burnColor,
          fontWeight: FontWeight.bold,
          fontFeatures: AppColors.tabularFigures,
          fontSize: 13.5,
        ),
      ),
    );

    return Dismissible(
      key: ValueKey(log.id ?? log.hashCode),
      direction: DismissDirection.endToStart,
      background: const SizedBox.shrink(),
      secondaryBackground: MatteSwipeDeleteBackground(
        margin: isGrouped
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(vertical: 4),
        borderRadius: isGrouped
            ? BorderRadius.zero
            : const BorderRadius.all(Radius.circular(18)),
      ),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        final deletedLog = log;
        final messenger = ScaffoldMessenger.of(context);
        final notifier = ref.read(dailyLogProvider.notifier);

        if (deletedLog.id != null) {
          notifier.deleteLog(deletedLog.id!);
        }

        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Removed "$cleanName"'),
              duration: const Duration(seconds: 3),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => notifier.restoreLog(deletedLog),
              ),
            ),
          );
      },
      child: isGrouped
          ? tile
          : MattePressScale(
              child: GlassCard(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: EdgeInsets.zero,
                borderRadius: BorderRadius.circular(18),
                child: tile,
              ),
            ),
    );
  }
}
