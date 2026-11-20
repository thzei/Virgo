/// Role in Architecture: Presentation UI — Weight & BMI Tracking Card
///
/// What it does: Displays the latest weight, BMI category badge, recent weight
/// history entries, and the Log Weight dialog.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../settings/models/user_profile.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../models/weight_log.dart';

/// Opens an AlertDialog for logging a dated weight entry (25–300 kg) and
/// updating the user profile's current weight.
void showLogWeightDialog({
  required BuildContext context,
  required WidgetRef ref,
  required UserProfile? profile,
  required bool Function() isMounted,
  required VoidCallback onSaved,
}) {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController(
    text: profile != null ? profile.weightKg.toStringAsFixed(1) : '',
  );
  DateTime selectedDate = DateTime.now();

  showDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.monitor_weight_outlined, color: Colors.teal),
                SizedBox(width: 8),
                Text('Log Weight'),
              ],
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Weight (kg)',
                      hintText: 'e.g. 70.5',
                      suffixText: 'kg',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.scale),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,3}\.?\d{0,2}'),
                      ),
                    ],
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed.isNaN || parsed.isInfinite) {
                        return 'Please enter a valid weight';
                      }
                      if (parsed < 25.0 || parsed > 300.0) {
                        return 'Weight must be between 25 kg and 300 kg';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text(
                      'Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: const Text('Change'),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final weight = double.parse(controller.text.trim());
                  final scaffoldMessenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(dialogCtx);
                  final dateStr =
                      DateFormat('yyyy-MM-dd').format(selectedDate);

                  final log = WeightLog(date: dateStr, weightKg: weight);
                  await DatabaseHelper.instance.insertWeightLog(log);

                  if (profile != null) {
                    await ref
                        .read(userProfileProvider.notifier)
                        .updateProfile((p) => p.copyWith(weightKg: weight));
                  }

                  if (isMounted()) {
                    navigator.pop();
                    onSaved();
                    final bmi = profile != null
                        ? BiometricCalculator.calculateBmi(
                            weightKg: weight,
                            heightCm: profile.heightCm,
                          )
                        : 0.0;
                    final cat =
                        BiometricCalculator.getMohBmiCategory(bmi).label;
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Weight recorded: ${weight.toStringAsFixed(1)} kg • BMI: ${bmi.toStringAsFixed(1)} ($cat)',
                        ),
                        backgroundColor: Colors.teal.shade700,
                      ),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  ).then((_) => controller.dispose());
}

/// Card showing current weight, BMI status badge, and up to 5 recent logs.
class WeightTrackingCard extends StatelessWidget {
  final List<WeightLog> weightLogs;
  final UserProfile? profile;
  final VoidCallback onLogWeightPressed;
  final ValueChanged<int> onDeleteWeight;

  const WeightTrackingCard({
    super.key,
    required this.weightLogs,
    required this.profile,
    required this.onLogWeightPressed,
    required this.onDeleteWeight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final currentWeight = weightLogs.isNotEmpty
        ? weightLogs.first.weightKg
        : profile?.weightKg ?? 70.0;
    final heightCm = profile?.heightCm ?? 170.0;
    final bmi = BiometricCalculator.calculateBmi(
      weightKg: currentWeight,
      heightCm: heightCm,
    );
    final bmiCategory = BiometricCalculator.getMohBmiCategory(bmi);

    final bmiColor = switch (bmiCategory) {
      BmiCategory.normal => const Color(0xFF16A34A),
      BmiCategory.overweight => Colors.orange.shade700,
      BmiCategory.obese => Colors.red.shade700,
      BmiCategory.underweight => Colors.blue.shade600,
    };

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.monitor_weight_outlined,
                        color: Colors.teal,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Weight & BMI',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onLogWeightPressed,
                  icon: const Icon(Icons.add, size: 14),
                  label: const Text('Log Weight', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.31,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Latest Weight',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${currentWeight.toStringAsFixed(1)} kg',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bmiColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: bmiColor.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BMI Score',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              bmi.toStringAsFixed(1),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: bmiColor,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: bmiColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  bmiCategory.label,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: bmiColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (weightLogs.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(
                    'No weight logs yet. Tap "+ Log Weight" to record.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              )
            else ...[
              Text(
                'Recent Entries',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...weightLogs.take(5).map((log) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        log.date,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${log.weightKg.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (log.id != null)
                            IconButton(
                              icon: const Icon(Icons.close, size: 14),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              onPressed: () => onDeleteWeight(log.id!),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
