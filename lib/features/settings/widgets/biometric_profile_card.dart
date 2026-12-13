/// Role in Architecture: Presentation UI — Settings Section & Biometric Form Card
///
/// What it does: Provides the shared Layer-1 settings section container and the
/// auto-saving Biometric Profile editor (age, height, weight, PAL, goal, profile)
/// with contextual `(i)` info bubbles and a quiet animated "Saved" indicator.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/dietary_preferences_selector.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/glass_segmented_control.dart';
import '../../../core/widgets/info_bubble_button.dart';
import '../models/user_profile.dart';

/// Shared Layer-1 card wrapper with icon + title header for Settings blocks.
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
    final isDark = theme.brightness == Brightness.dark;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary(isDark), size: 20),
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

/// Auto-saving Biometric Profile editor used inside [SettingsScreen].
///
/// Tapping discrete options (Gender, PAL, Goal, Standard) saves immediately;
/// numeric fields save cleanly when focus leaves or on keyboard submit.
class BiometricProfileCard extends StatelessWidget {
  final TextEditingController ageController;
  final TextEditingController heightController;
  final TextEditingController weightController;
  final TextEditingController bodyFatController;
  final FocusNode? ageFocusNode;
  final FocusNode? heightFocusNode;
  final FocusNode? weightFocusNode;
  final FocusNode? bodyFatFocusNode;
  final Gender gender;
  final ActivityLevel activityLevel;
  final FitnessGoal goal;
  final CalculationProfile calculationProfile;
  final Set<String> dietaryPreferences;
  final Map<String, String> customDietaryTags;
  final ValueChanged<Gender> onGenderChanged;
  final ValueChanged<ActivityLevel> onActivityLevelChanged;
  final ValueChanged<FitnessGoal> onGoalChanged;
  final ValueChanged<String>? onDietaryTagToggled;
  final VoidCallback? onAddCustomDietaryTag;
  final ValueChanged<CalculationProfile> onCalculationProfileChanged;
  final VoidCallback? onNumericChanged;
  final VoidCallback onNumericSubmitted;
  final bool showSavedIndicator;
  final bool embedded;

  const BiometricProfileCard({
    super.key,
    required this.ageController,
    required this.heightController,
    required this.weightController,
    required this.bodyFatController,
    this.ageFocusNode,
    this.heightFocusNode,
    this.weightFocusNode,
    this.bodyFatFocusNode,
    required this.gender,
    required this.activityLevel,
    required this.goal,
    required this.calculationProfile,
    this.dietaryPreferences = const <String>{},
    this.customDietaryTags = const <String, String>{},
    required this.onGenderChanged,
    required this.onActivityLevelChanged,
    required this.onGoalChanged,
    this.onDietaryTagToggled,
    this.onAddCustomDietaryTag,
    required this.onCalculationProfileChanged,
    this.onNumericChanged,
    required this.onNumericSubmitted,
    this.showSavedIndicator = false,
    this.embedded = false,
  });

  String _shortActivityLabel(ActivityLevel level) {
    switch (level) {
      case ActivityLevel.sedentary:
        return 'Sedentary';
      case ActivityLevel.lightlyActive:
        return 'Lightly Active';
      case ActivityLevel.moderatelyActive:
        return 'Moderately Active';
      case ActivityLevel.veryActive:
        return 'Very Active';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final savedColor = AppColors.target(isDark);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (embedded) ...[
          Row(
            children: [
              Icon(Icons.person_outline, color: primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Biometric Profile',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              AnimatedOpacity(
                opacity: showSavedIndicator ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_rounded, size: 14, color: savedColor),
                    const SizedBox(width: 4),
                    Text(
                      'Saved',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: savedColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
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
          focusNode: ageFocusNode,
          decoration: const InputDecoration(
            labelText: 'Age',
            prefixIcon: Icon(Icons.cake_outlined),
          ),
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => onNumericChanged?.call(),
          onFieldSubmitted: (_) => onNumericSubmitted(),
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
                focusNode: heightFocusNode,
                decoration: const InputDecoration(
                  labelText: 'Height (cm)',
                  prefixIcon: Icon(Icons.height),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                onChanged: (_) => onNumericChanged?.call(),
                onFieldSubmitted: (_) => onNumericSubmitted(),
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
                focusNode: weightFocusNode,
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                onChanged: (_) => onNumericChanged?.call(),
                onFieldSubmitted: (_) => onNumericSubmitted(),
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

        const Row(
          children: [
            Text(
              'Activity Level',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 4),
            InfoBubbleButton(
              title: 'Activity Level (PAL)',
              message:
                  'Sets your daily calorie baseline and 30-day workout frequency:\n'
                  '• Sedentary: little or no exercise (3 days/wk)\n'
                  '• Lightly Active: light exercise 1–3 days/wk (4 days/wk)\n'
                  '• Moderately Active: moderate exercise 3–5 days/wk (5 days/wk)\n'
                  '• Very Active: hard exercise 6–7 days/wk (6 days/wk)',
            ),
          ],
        ),
        const SizedBox(height: 2),
        RadioGroup<ActivityLevel>(
          groupValue: activityLevel,
          onChanged: (ActivityLevel? v) {
            if (v != null) onActivityLevelChanged(v);
          },
          child: Column(
            children: ActivityLevel.values
                .map(
                  (level) => RadioListTile<ActivityLevel>(
                    title: Text(
                      _shortActivityLabel(level),
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    value: level,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 10),

        const Row(
          children: [
            Text(
              'Fitness Goal',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 4),
            InfoBubbleButton(
              title: 'Fitness Goal',
              message:
                  'Adjusts your daily calorie target & macro split:\n'
                  '• Muscle: High-protein calorie surplus\n'
                  '• Stamina: Endurance calorie & carbohydrate balance\n'
                  '• Balanced: 50% Carbs / 25% Protein / 25% Fat',
            ),
          ],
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
        const SizedBox(height: 16),

        const Row(
          children: [
            Text(
              'Dietary Preferences',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 4),
            InfoBubbleButton(
              title: 'Dietary Preferences',
              message:
                  'Pre-filters meal recommendations and the Meal Picker using your selected tags. Tap + Custom to create your own preference tag.',
            ),
          ],
        ),
        const SizedBox(height: 8),
        DietaryPreferencesSelector(
          selectedTags: dietaryPreferences,
          customTags: customDietaryTags,
          onToggleTag: onDietaryTagToggled ?? (_) {},
          onAddCustomTag: onAddCustomDietaryTag,
        ),
        const SizedBox(height: 16),

        const Row(
          children: [
            Text(
              'Calculation Profile',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 4),
            InfoBubbleButton(
              title: 'Calculation Profile',
              message:
                  'Selects BMI & metabolism calibration:\n'
                  '• Asian: 18.5–22.9 normal BMI cutoffs\n'
                  '• Global: 18.5–24.9 WHO normal BMI range\n'
                  '• Athlete: Lean-mass calibration with Body Fat %',
            ),
          ],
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
        if (calculationProfile == CalculationProfile.athlete) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: bodyFatController,
            focusNode: bodyFatFocusNode,
            decoration: const InputDecoration(
              labelText: 'Body Fat % (for Lean Body Mass)',
              hintText: 'e.g. 18.0 (3–60%)',
              helperText: 'Optional — enter 3%–60% for lean-mass BMR',
              prefixIcon: Icon(Icons.percent),
            ),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            textInputAction: TextInputAction.done,
            onChanged: (_) => onNumericChanged?.call(),
            onFieldSubmitted: (_) => onNumericSubmitted(),
            validator: (v) {
              if (calculationProfile != CalculationProfile.athlete) {
                return null;
              }
              final trimmed = v?.trim() ?? '';
              if (trimmed.isEmpty) {
                return null;
              }
              final bf = double.tryParse(trimmed);
              if (bf == null || bf < 3 || bf > 60) {
                return 'Enter 3% - 60%';
              }
              return null;
            },
          ),
        ],
      ],
    );

    if (embedded) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: body,
      );
    }

    return SettingsSectionCard(
      title: 'Biometric Profile',
      icon: Icons.person_outline,
      child: body,
    );
  }
}
