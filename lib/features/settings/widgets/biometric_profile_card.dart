/// Role in Architecture: Presentation UI — Settings Section & Biometric Form Card
///
/// What it does: Provides the shared Liquid Glass settings section container
/// and the interactive Biometric Profile editor card (age, PAL, goal, standard).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/glass_segmented_control.dart';
import '../models/user_profile.dart';

/// Shared Liquid Glass card wrapper with icon + title header for Settings blocks.
class SettingsSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const SettingsSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colorScheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Interactive Biometric Profile editor card inside SettingsScreen.
class BiometricProfileCard extends StatelessWidget {
  final TextEditingController ageController;
  final TextEditingController heightController;
  final TextEditingController weightController;
  final TextEditingController bodyFatController;
  final Gender gender;
  final ActivityLevel activityLevel;
  final FitnessGoal goal;
  final CalculationProfile calculationProfile;
  final ValueChanged<Gender> onGenderChanged;
  final ValueChanged<ActivityLevel> onActivityLevelChanged;
  final ValueChanged<FitnessGoal> onGoalChanged;
  final ValueChanged<CalculationProfile> onCalculationProfileChanged;
  final VoidCallback onSave;

  const BiometricProfileCard({
    super.key,
    required this.ageController,
    required this.heightController,
    required this.weightController,
    required this.bodyFatController,
    required this.gender,
    required this.activityLevel,
    required this.goal,
    required this.calculationProfile,
    required this.onGenderChanged,
    required this.onActivityLevelChanged,
    required this.onGoalChanged,
    required this.onCalculationProfileChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SettingsSectionCard(
      title: 'Biometric Profile',
      icon: Icons.person_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LiquidGlassSegmentedControl<Gender>(
            selectedValue: gender,
            segments: const [
              GlassSegment(
                value: Gender.male,
                label: 'Male',
                icon: Icons.male,
              ),
              GlassSegment(
                value: Gender.female,
                label: 'Female',
                icon: Icons.female,
              ),
            ],
            onValueChanged: onGenderChanged,
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: ageController,
            decoration: const InputDecoration(
              labelText: 'Age',
              prefixIcon: Icon(Icons.cake_outlined),
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) {
              final age = int.tryParse(v?.trim() ?? '');
              if (!BiometricCalculator.isValidAge(age)) {
                return '${BiometricCalculator.minAge} - ${BiometricCalculator.maxAge}';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: heightController,
                  decoration: const InputDecoration(
                    labelText: 'Height (cm)',
                    prefixIcon: Icon(Icons.height),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  validator: (v) {
                    final h = double.tryParse(v?.trim() ?? '');
                    if (!BiometricCalculator.isValidHeight(h)) {
                      return '${BiometricCalculator.minHeightCm.toInt()} - ${BiometricCalculator.maxHeightCm.toInt()}';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: weightController,
                  decoration: const InputDecoration(
                    labelText: 'Weight (kg)',
                    prefixIcon: Icon(Icons.monitor_weight_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  validator: (v) {
                    final w = double.tryParse(v?.trim() ?? '');
                    if (!BiometricCalculator.isValidWeight(w)) {
                      return '${BiometricCalculator.minWeightKg.toInt()} - ${BiometricCalculator.maxWeightKg.toInt()}';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Physical Activity Level (PAL):',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          RadioGroup<ActivityLevel>(
            groupValue: activityLevel,
            onChanged: (ActivityLevel? v) {
              if (v != null) onActivityLevelChanged(v);
            },
            child: Column(
              children: ActivityLevel.values
                  .map(
                    (level) => RadioListTile<ActivityLevel>(
                      title: Text(level.description),
                      value: level,
                      dense: true,
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),

          const Text(
            'Fitness Goal:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          LiquidGlassSegmentedControl<FitnessGoal>(
            selectedValue: goal,
            segments: const [
              GlassSegment(
                value: FitnessGoal.weightGain,
                label: 'Muscle',
              ),
              GlassSegment(
                value: FitnessGoal.weightLoss,
                label: 'Stamina',
              ),
              GlassSegment(
                value: FitnessGoal.maintenance,
                label: 'Balanced',
              ),
            ],
            onValueChanged: onGoalChanged,
          ),
          const SizedBox(height: 6),
          Text(
            _getGoalDescription(goal),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Calculation Profile:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          LiquidGlassSegmentedControl<CalculationProfile>(
            selectedValue: calculationProfile,
            segments: const [
              GlassSegment(
                value: CalculationProfile.asianStandard,
                label: 'Asian',
                icon: Icons.location_on_outlined,
              ),
              GlassSegment(
                value: CalculationProfile.globalWho,
                label: 'Global',
                icon: Icons.public_outlined,
              ),
              GlassSegment(
                value: CalculationProfile.athlete,
                label: 'Athlete',
                icon: Icons.fitness_center,
              ),
            ],
            onValueChanged: onCalculationProfileChanged,
          ),
          const SizedBox(height: 6),
          Text(
            _getProfileDescription(calculationProfile),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (calculationProfile == CalculationProfile.athlete) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: bodyFatController,
              decoration: const InputDecoration(
                labelText: 'Body Fat % (for Lean Body Mass)',
                prefixIcon: Icon(Icons.percent),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                if (calculationProfile != CalculationProfile.athlete) {
                  return null;
                }
                final bf = double.tryParse(v?.trim() ?? '');
                if (bf == null || bf < 3 || bf > 60) {
                  return 'Enter 3% - 60%';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: onSave,
            icon: const Icon(Icons.save),
            label: const Text('Save Biometrics'),
          ),
        ],
      ),
    );
  }

  String _getGoalDescription(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.weightGain:
        return 'High-protein calorie surplus for hypertrophy';
      case FitnessGoal.weightLoss:
        return 'Endurance-focused calorie & carbohydrate balance';
      case FitnessGoal.maintenance:
        return 'Balanced 50/25/25 macro split for daily health';
    }
  }

  String _getProfileDescription(CalculationProfile profile) {
    switch (profile) {
      case CalculationProfile.asianStandard:
        return 'Asian MOH standard (Henry Oxford BMR & 18.5–22.9 BMI cutoffs)';
      case CalculationProfile.globalWho:
        return 'Global WHO standard (Mifflin-St Jeor BMR & 18.5–24.9 BMI cutoffs)';
      case CalculationProfile.athlete:
        return 'Athlete Lean Mass standard (Katch-McArdle BMR with Body Fat %)';
    }
  }
}
