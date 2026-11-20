/// Role in Architecture: Presentation UI — Onboarding Screen
///
/// What it does: Guides new users through the intro carousel and collects their
/// initial biometrics, activity level (PAL), goal, and calculation profile.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../main.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import '../summary/models/weight_log.dart';
import 'widgets/onboarding_form_widgets.dart';
import 'widgets/onboarding_intro_carousel.dart';

/// First-launch onboarding screen combining the 3-slide intro tour and the
/// biometric setup form.
///
/// Uses `ConsumerStatefulWidget` because it manages local form controllers via
/// Flutter `State` while writing the final profile to Riverpod via `ref.read`.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Pass `startAtForm: true` (for tests or "re-onboard") to skip the intro.
  final bool startAtForm;

  const OnboardingScreen({super.key, this.startAtForm = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  late bool _showIntro;

  // Text controllers store user-typed numbers inside Flutter's widget tree.
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _bodyFatController = TextEditingController();

  Gender _gender = Gender.male;
  ActivityLevel _activityLevel = ActivityLevel.sedentary;
  FitnessGoal _goal = FitnessGoal.maintenance;
  CalculationProfile _calculationProfile = CalculationProfile.asianStandard;
  bool _isAthlete = false;
  final Set<String> _dietaryPreferences = {};

  @override
  void initState() {
    super.initState();
    _showIntro = !widget.startAtForm;
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim());
    final heightCm = double.tryParse(_heightController.text.trim());
    final weightKg = double.tryParse(_weightController.text.trim());
    final bodyFat = _bodyFatController.text.trim().isNotEmpty
        ? double.tryParse(_bodyFatController.text.trim())
        : null;

    if (age == null || heightCm == null || weightKg == null) return;

    // Create an immutable UserProfile object with validated inputs.
    final profile = UserProfile(
      gender: _gender,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: _activityLevel,
      goal: _goal,
      bodyFatPercentage: bodyFat,
      dietaryPreferences: _dietaryPreferences.toList(growable: false),
      calculationProfile: _calculationProfile,
      isAthlete: _isAthlete,
    );

    // Use `ref.read` inside button handlers (one-time write action, not UI watch).
    await ref.read(userProfileProvider.notifier).saveProfile(profile);

    // Seed an initial weight log so the Summary weight trend chart starts cleanly.
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      await DatabaseHelper.instance.insertWeightLog(
        WeightLog(date: dateStr, weightKg: weightKg),
      );
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MainNavigationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showIntro) {
      return OnboardingIntroCarousel(
        onComplete: () => setState(() => _showIntro = false),
      );
    }
    return _buildBiometricForm(context);
  }

  Widget _buildBiometricForm(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Revisit Intro Guide',
          onPressed: () => setState(() => _showIntro = true),
        ),
        title: const Text('Biometric Setup'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.fitness_center,
                  size: 48,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Welcome to Virgo:\nFitness & Diet Tracker',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Set up your profile to get personalized recommendations.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // --- Gender ---
                const OnboardingSectionLabel(label: 'Gender'),
                const SizedBox(height: 8),
                LiquidGlassSegmentedControl<Gender>(
                  selectedValue: _gender,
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
                  onValueChanged: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 16),

                // --- Age ---
                TextFormField(
                  controller: _ageController,
                  decoration: const InputDecoration(
                    labelText: 'Age',
                    hintText: 'Enter your age (12-100)',
                    prefixIcon: Icon(Icons.cake_outlined),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final age = int.tryParse(v?.trim() ?? '');
                    if (!BiometricCalculator.isValidAge(age)) {
                      return 'Age must be between ${BiometricCalculator.minAge} and ${BiometricCalculator.maxAge}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // --- Height & Weight Row ---
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _heightController,
                        decoration: const InputDecoration(
                          labelText: 'Height (cm)',
                          hintText: '80-250',
                          prefixIcon: Icon(Icons.height),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}\.?\d{0,1}'),
                          ),
                        ],
                        validator: (v) {
                          final h = double.tryParse(v?.trim() ?? '');
                          if (!BiometricCalculator.isValidHeight(h)) {
                            return '${BiometricCalculator.minHeightCm.toInt()}-${BiometricCalculator.maxHeightCm.toInt()} cm';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          hintText: '25-300',
                          prefixIcon: Icon(Icons.monitor_weight_outlined),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}\.?\d{0,1}'),
                          ),
                        ],
                        validator: (v) {
                          final w = double.tryParse(v?.trim() ?? '');
                          if (!BiometricCalculator.isValidWeight(w)) {
                            return '${BiometricCalculator.minWeightKg.toInt()}-${BiometricCalculator.maxWeightKg.toInt()} kg';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // --- Physical Activity Level ---
                const OnboardingSectionLabel(
                  label: 'Physical Activity Level (PAL)',
                ),
                const SizedBox(height: 8),
                RadioGroup<ActivityLevel>(
                  groupValue: _activityLevel,
                  onChanged: (ActivityLevel? v) {
                    if (v != null) setState(() => _activityLevel = v);
                  },
                  child: Column(
                    children: [
                      for (final level in ActivityLevel.values)
                        RadioListTile<ActivityLevel>(
                          title: Text(level.description),
                          value: level,
                          dense: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // --- Fitness Goal ---
                const OnboardingSectionLabel(label: 'Goal'),
                const SizedBox(height: 8),
                LiquidGlassSegmentedControl<FitnessGoal>(
                  selectedValue: _goal,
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
                  onValueChanged: (v) => setState(() => _goal = v),
                ),
                const SizedBox(height: 6),
                Text(
                  _getGoalDescription(_goal),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                // --- Dietary Preferences ---
                const OnboardingSectionLabel(label: 'Dietary Preferences'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OnboardingDietChip(
                      label: 'Halal',
                      value: 'halal',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                    OnboardingDietChip(
                      label: 'Vegetarian',
                      value: 'vegetarian',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                    OnboardingDietChip(
                      label: 'Lactose Free',
                      value: 'lactose_free',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // --- User Type (Calculation Standard) ---
                const OnboardingSectionLabel(label: 'User Type'),
                const SizedBox(height: 8),
                LiquidGlassSegmentedControl<CalculationProfile>(
                  selectedValue: _calculationProfile,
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
                      icon: Icons.sports_gymnastics,
                    ),
                  ],
                  onValueChanged: (v) => setState(() {
                    _calculationProfile = v;
                    _isAthlete = v == CalculationProfile.athlete;
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  _getProfileDescription(_calculationProfile),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_calculationProfile == CalculationProfile.athlete) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bodyFatController,
                    decoration: const InputDecoration(
                      labelText: 'Body Fat %',
                      hintText: 'e.g. 18.0',
                      prefixIcon: Icon(Icons.percent),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,2}\.?\d{0,1}'),
                      ),
                    ],
                    validator: (v) {
                      if (_calculationProfile != CalculationProfile.athlete) {
                        return null;
                      }
                      final bf = double.tryParse(v?.trim() ?? '');
                      if (bf == null || bf < 3 || bf > 60) {
                        return 'Body fat must be between 3% and 60%';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 24),

                // --- Submit ---
                FilledButton.icon(
                  onPressed: _onSubmit,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Get Started'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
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
