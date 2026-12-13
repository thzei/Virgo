/// Role in Architecture: Presentation UI — 30-Day Routine Checklist Modal
///
/// What it does: Displays today's PAL-scaled exercise checklist (unchecked by
/// default), an optional Gentle (-25%) intensity toggle, same-day lock, and pause/rest actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../models/workout_program.dart';
import '../providers/program_provider.dart';

/// Opens the modal checklist sheet for [routine].
void showProgramRoutineChecklistSheet(
  BuildContext context,
  WorkoutProgramDay routine,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ProgramRoutineChecklistSheet(routine: routine),
  );
}

/// Interactive checklist sheet for logging, scaling down, or pausing today's workout.
class ProgramRoutineChecklistSheet extends ConsumerStatefulWidget {
  final WorkoutProgramDay routine;

  const ProgramRoutineChecklistSheet({super.key, required this.routine});

  @override
  ConsumerState<ProgramRoutineChecklistSheet> createState() =>
      _ProgramRoutineChecklistSheetState();
}

class _ProgramRoutineChecklistSheetState
    extends ConsumerState<ProgramRoutineChecklistSheet> {
  late List<bool> _checked;
  bool _showEmptySelectionPrompt = false;
  bool _isGentlePace = false;

  @override
  void initState() {
    super.initState();
    // Exercises always start unchecked so users deliberately confirm completion.
    _checked = List<bool>.filled(widget.routine.exercises.length, false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final programState = ref.watch(workoutProgramProvider);
    final routine = widget.routine;
    final isCompletedToday = programState.isCompletedToday;

    // 1. Lock progression when user already completed a program day today.
    if (isCompletedToday) {
      return MatteFrostedSheet(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF34D399),
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                "Today's Routine Already Completed!",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Only 1 program day can be completed per calendar date. Progression unlocks tomorrow.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: MattePressScale(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await ref
                              .read(workoutProgramProvider.notifier)
                              .undoToday();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Reset today's program routine status"),
                              ),
                            );
                          }
                        },
                        child: const Text('Reset / Undo Today'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MattePressScale(
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // 2. Scheduled recovery rest day -> check in with 0 extra kcal.
    if (routine.isRestDay) {
      return MatteFrostedSheet(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'DAY ${routine.dayNumber}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Day ${routine.dayNumber} • Scheduled Recovery & Mobility (0 kcal)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                routine.tips,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 24),
              MattePressScale(
                child: FilledButton.icon(
                  icon: const Icon(Icons.self_improvement_rounded, size: 18),
                  label: const Text('✓ Check In Rest Day'),
                  onPressed: () async {
                    await ref
                        .read(workoutProgramProvider.notifier)
                        .checkInScheduledRestDay();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Checked in Day ${routine.dayNumber} Scheduled Rest Day (0 kcal)!',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 3. Active workout day checklist with optional -25% Gentle toggle.
    final displayExercises = _isGentlePace
        ? routine.exercises.map((e) => e.scaleVolume(0.75)).toList()
        : routine.exercises;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: MatteFrostedSheet(
        maxHeightFraction: 0.85,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'DAY ${routine.dayNumber} ROUTINE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      routine.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ChecklistPacePill(
                    label: 'Pace: Standard (PAL)',
                    isSelected: !_isGentlePace,
                    isDark: isDark,
                    accent: colorScheme.primary,
                    onTap: () => setState(() => _isGentlePace = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChecklistPacePill(
                    label: 'Gentle (-25%)',
                    isSelected: _isGentlePace,
                    isDark: isDark,
                    accent: colorScheme.primary,
                    onTap: () => setState(() => _isGentlePace = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Check off exercises and tap Complete to record your routine:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: displayExercises.length,
                itemBuilder: (context, idx) {
                  final ex = displayExercises[idx];
                  final isChecked = _checked[idx];
                  return CheckboxListTile(
                    value: isChecked,
                    contentPadding: EdgeInsets.zero,
                    fillColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0xFFFF7E33);
                      }
                      // Warm Light checkbox tint + subtle border stays visible on cream bg.
                      return isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.09);
                    }),
                    checkColor: Colors.white,
                    side: WidgetStateBorderSide.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return BorderSide.none;
                      }
                      return isDark
                          ? BorderSide(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 1.0,
                            )
                          : BorderSide(
                              color: Colors.black.withValues(alpha: 0.22),
                              width: 1.0,
                            );
                    }),
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    title: Text(
                      ex.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isChecked
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                        decoration: isChecked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    subtitle: Text(
                      '${ex.summaryLabel} • ~${ex.estimatedCalories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _checked[idx] = val ?? false;
                        if (_checked[idx]) {
                          _showEmptySelectionPrompt = false;
                        }
                      });
                    },
                  );
                },
              ),
            ),
            if (_showEmptySelectionPrompt) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF47B38).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Color(0xFFF47B38),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Please check at least one completed exercise first.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF47B38),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text("Complete Today's Routine"),
              onPressed: () async {
                final selected = <ProgramExercise>[];
                for (int i = 0; i < displayExercises.length; i++) {
                  if (_checked[i]) {
                    selected.add(displayExercises[i]);
                  }
                }
                if (selected.isEmpty) {
                  setState(() => _showEmptySelectionPrompt = true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please check at least one completed exercise first.',
                      ),
                    ),
                  );
                  return;
                }
                final success = await ref
                    .read(workoutProgramProvider.notifier)
                    .logAndCompleteRoutine(exercises: selected);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Day ${routine.dayNumber} routine logged! Locked until tomorrow.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              icon: const Icon(Icons.self_improvement_rounded, size: 16),
              label: const Text('Take a Rest Day Today'),
              onPressed: () async {
                final ok = await ref
                    .read(workoutProgramProvider.notifier)
                    .takeRestDayToday();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  if (ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Day ${routine.dayNumber} paused for recovery (0 kcal) — ready tomorrow!',
                        ),
                      ),
                    );
                  }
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

/// Toggle pill switching between Standard (PAL) volume and Gentle (-25%) volume.
class ChecklistPacePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  const ChecklistPacePill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MattePressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: CustomPaint(
            foregroundPainter: SpecularRimPainter(
              borderRadius: BorderRadius.circular(12),
              isDark: isDark,
              strokeWidth: isSelected ? 0.9 : 0.75,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? accent.withValues(alpha: 0.16)
                    : (isDark
                        ? AppColors.darkMatteTop.withValues(alpha: 0.62)
                        : AppColors.lightMatteSurface.withValues(alpha: 0.78)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? accent
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
