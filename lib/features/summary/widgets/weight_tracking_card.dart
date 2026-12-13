/// Role in Architecture: Presentation UI — Weight & BMI Tracking Card
///
/// What it does: Displays the latest weight, calculation-profile-consistent BMI
/// category badge, recent weight history entries, and the Log Weight dialog
/// inside one flat Layer-1 card.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import '../../settings/models/user_profile.dart';
import '../../settings/providers/user_profile_provider.dart';
import '../models/weight_log.dart';

/// Opens a matte frosted dialog for logging a dated weight entry (25–300 kg) and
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

  showMatteDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          final theme = Theme.of(ctx);
          final isDark = theme.brightness == Brightness.dark;
          final primary = AppColors.primary(isDark);
          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.monitor_weight_outlined, color: primary),
                    const SizedBox(width: 8),
                    const Text(
                      'Log Weight',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: controller,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: 'e.g. 70.5',
                          suffixText: 'kg',
                          prefixIcon: Icon(Icons.scale),
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}\.?\d{0,2}'),
                          ),
                        ],
                        validator: (value) {
                          final parsed = double.tryParse(value?.trim() ?? '');
                          if (parsed == null ||
                              parsed.isNaN ||
                              parsed.isInfinite) {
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                      ),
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
                          final calcProfile = profile?.calculationProfile ??
                              CalculationProfile.asianStandard;
                          final cat =
                              BiometricCalculator.getBmiCategoryForProfile(
                            bmi,
                            calcProfile,
                          ).label;
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Weight recorded: ${weight.toStringAsFixed(1)} kg • BMI: ${bmi.toStringAsFixed(1)} ($cat)',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  ).then((_) => controller.dispose());
}

/// Flat single-layer card showing current weight, BMI status, and recent entries.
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
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);

    final currentWeight = weightLogs.isNotEmpty
        ? weightLogs.first.weightKg
        : profile?.weightKg ?? 70.0;
    final heightCm = profile?.heightCm ?? 170.0;
    final bmi = BiometricCalculator.calculateBmi(
      weightKg: currentWeight,
      heightCm: heightCm,
    );
    final calcProfile =
        profile?.calculationProfile ?? CalculationProfile.asianStandard;
    final bmiCategory = BiometricCalculator.getBmiCategoryForProfile(
      bmi,
      calcProfile,
    );

    final bmiColor = switch (bmiCategory) {
      BmiCategory.normal => AppColors.target(isDark),
      BmiCategory.overweight => AppColors.eaten(isDark),
      BmiCategory.obese => AppColors.burned(isDark),
      BmiCategory.underweight => AppColors.fat(isDark),
    };

    final entries = weightLogs.take(5).toList(growable: false);

    return GlassCard(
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
                    Icon(
                      Icons.monitor_weight_outlined,
                      color: primary,
                      size: 20,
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
              MattePressScale(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: primary.withValues(alpha: 0.14),
                    foregroundColor: primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onLogWeightPressed,
                  icon: const Icon(Icons.add, size: 14),
                  label:
                      const Text('Log Weight', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Side-by-side Latest Weight & BMI Score directly on Layer-1 surface
          Row(
            children: [
              Expanded(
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
                        fontFeatures: AppColors.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 0.75,
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: AppColors.hairline(isDark),
              ),
              Expanded(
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
                            fontFeatures: AppColors.tabularFigures,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: bmiColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              bmiCategory.label,
                              style: TextStyle(
                                fontSize: 11,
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
            ],
          ),

          const SizedBox(height: 14),
          const HairlineDivider(),
          const SizedBox(height: 12),

          if (entries.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Text(
                  'No weight logs yet. Tap "+ Log Weight" to record.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            Text(
              'Recent Entries',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < entries.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entries[i].date,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontFeatures: AppColors.tabularFigures,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${entries[i].weightKg.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontFeatures: AppColors.tabularFigures,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (entries[i].id != null) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.close, size: 15),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            color: colorScheme.onSurfaceVariant,
                            onPressed: () => onDeleteWeight(entries[i].id!),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (i < entries.length - 1) const HairlineDivider(),
            ],
          ],
        ],
      ),
    );
  }
}
