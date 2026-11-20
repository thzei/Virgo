/// Role in Architecture: Presentation UI — Dashboard Workout Log Row
///
/// What it does: Displays a single logged workout entry with swipe-to-delete
/// and formatted program day, sets/reps/distance/skips, and calories burned.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../meals/models/daily_log.dart';
import '../../meals/providers/daily_log_provider.dart';

/// Single dismissible workout log card shown under "Today's Workouts".
class WorkoutLogItem extends ConsumerWidget {
  final DailyLog log;

  const WorkoutLogItem({super.key, required this.log});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final burnColor = AppColors.burned(isDark);

    // Strip any legacy [Day X] prefix from title so exercise name fits cleanly.
    final dayPrefixMatch =
        RegExp(r'^\[Day\s+(\d+)\]\s*(.*)$').firstMatch(log.name);
    final cleanName =
        dayPrefixMatch != null ? dayPrefixMatch.group(2)! : log.name;
    final legacyProgramLabel = dayPrefixMatch != null
        ? 'Day ${dayPrefixMatch.group(1)} Routine'
        : null;
    final programLabel =
        (log.mealSlot != null && log.mealSlot!.startsWith('Day '))
            ? log.mealSlot!
            : legacyProgramLabel;

    final parts = <String>[];
    if (programLabel != null && programLabel.isNotEmpty) {
      parts.add(programLabel);
    }
    if (log.setsCount != null && log.repsCount != null) {
      final unit = cleanName.toLowerCase().contains('plank') ? 'sec' : 'reps';
      var setPart = '${log.setsCount} sets × ${log.repsCount} $unit';
      if (log.weightLiftedKg != null && log.weightLiftedKg! > 0) {
        setPart += ' @ ${log.weightLiftedKg} kg';
      }
      parts.add(setPart);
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

    return Dismissible(
      key: ValueKey(log.id ?? log.hashCode),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        if (log.id != null) {
          ref.read(dailyLogProvider.notifier).deleteLog(log.id!);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Removed "$cleanName"'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: burnColor.withValues(alpha: 0.14),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: burnColor,
            ),
          ),
          title: Text(
            cleanName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '-${log.calories.toStringAsFixed(0)} kcal',
                style: TextStyle(
                  color: burnColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                color: colorScheme.outline,
                tooltip: 'Delete Workout Log',
                onPressed: () {
                  if (log.id != null) {
                    ref.read(dailyLogProvider.notifier).deleteLog(log.id!);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
