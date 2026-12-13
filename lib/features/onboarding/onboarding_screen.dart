/// Role in Architecture: Presentation UI — Onboarding Screen
///
/// What it does: Guides new users through the intro carousel and collects their
/// initial biometrics, activity level (PAL), goal, dietary tags, and profile.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../core/widgets/dietary_preferences_selector.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../core/widgets/info_bubble_button.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
import '../../main.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import '../summary/models/weight_log.dart';
import 'widgets/onboarding_form_widgets.dart';
import 'widgets/onboarding_intro_carousel.dart';

/// First-launch onboarding screen combining the 3-slide intro tour and a
/// unified biometric setup card aligned with the Neutral Carbon / Warm Stone UI.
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

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim());
    final heightCm = double.tryParse(_heightController.text.trim());
    final weightKg = double.tryParse(_weightController.text.trim());
    final bodyFat = _bodyFatController.text.trim().isNotEmpty
        ? double.tryParse(_bodyFatController.text.trim())
        : null;

    if (age == null || heightCm == null || weightKg == null) return;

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
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final secondaryText = AppColors.secondaryText(isDark);

    return MatteScrollHost(
      builder: (context, isScrolled) => Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: MatteFrostedAppBar(
          isScrolled: isScrolled,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Revisit Intro Guide',
            onPressed: () => setState(() => _showIntro = true),
          ),
          title: const Text('Biometric Setup'),
        ),
        body: AmbientGlassBackground(
          child: Builder(
            builder: (bodyContext) {
              final topInset = MediaQuery.paddingOf(bodyContext).top + 12.0;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, topInset, 16, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: VirgoLogoMark(size: 56, borderRadius: 16),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Welcome to Virgo',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Set up your profile for personalized daily targets.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondaryText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),

                      // Single flat Layer-1 card matching Settings -> Biometric Profile
                      GlassCard(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                              onValueChanged: (v) =>
                                  setState(() => _gender = v),
                            ),
                            const SizedBox(height: 12),

                            TextFormField(
                              controller: _ageController,
                              decoration: const InputDecoration(
                                labelText: 'Age',
                                hintText: 'Enter your age (12-100)',
                                prefixIcon: Icon(Icons.cake_outlined),
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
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
                                    controller: _heightController,
                                    decoration: const InputDecoration(
                                      labelText: 'Height (cm)',
                                      hintText: '80-250',
                                      prefixIcon: Icon(Icons.height),
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d{0,3}\.?\d{0,1}'),
                                      ),
                                    ],
                                    validator: (v) {
                                      final h =
                                          double.tryParse(v?.trim() ?? '');
                                      if (!BiometricCalculator.isValidHeight(
                                          h)) {
                                        return '${BiometricCalculator.minHeightCm.toInt()} - ${BiometricCalculator.maxHeightCm.toInt()}';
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
                                      prefixIcon: Icon(
                                        Icons.monitor_weight_outlined,
                                      ),
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d{0,3}\.?\d{0,1}'),
                                      ),
                                    ],
                                    validator: (v) {
                                      final w =
                                          double.tryParse(v?.trim() ?? '');
                                      if (!BiometricCalculator.isValidWeight(
                                          w)) {
                                        return '${BiometricCalculator.minWeightKg.toInt()} - ${BiometricCalculator.maxWeightKg.toInt()}';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),
                            const HairlineDivider(),
                            const SizedBox(height: 16),

                            const Row(
                              children: [
                                OnboardingSectionLabel(label: 'Activity Level'),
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
                              groupValue: _activityLevel,
                              onChanged: (ActivityLevel? v) {
                                if (v != null) {
                                  setState(() => _activityLevel = v);
                                }
                              },
                              child: Column(
                                children: [
                                  for (final level in ActivityLevel.values)
                                    RadioListTile<ActivityLevel>(
                                      title: Text(
                                        _shortActivityLabel(level),
                                        style: const TextStyle(fontSize: 13.5),
                                      ),
                                      value: level,
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            const Row(
                              children: [
                                OnboardingSectionLabel(label: 'Fitness Goal'),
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
                            const SizedBox(height: 16),

                            const Row(
                              children: [
                                OnboardingSectionLabel(
                                  label: 'Dietary Preferences',
                                ),
                                SizedBox(width: 4),
                                InfoBubbleButton(
                                  title: 'Dietary Preferences',
                                  message:
                                      'Pre-filters meal recommendations and the Meal Picker using your selected dietary tags. You can update these anytime in Settings.',
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DietaryPreferencesSelector(
                              selectedTags: _dietaryPreferences,
                              onToggleTag: (tagKey) {
                                setState(() {
                                  if (_dietaryPreferences.contains(tagKey)) {
                                    _dietaryPreferences.remove(tagKey);
                                  } else {
                                    _dietaryPreferences.add(tagKey);
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 16),

                            const Row(
                              children: [
                                OnboardingSectionLabel(
                                  label: 'Calculation Profile',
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
                                  icon: Icons.fitness_center,
                                ),
                              ],
                              onValueChanged: (v) => setState(() {
                                _calculationProfile = v;
                                _isAthlete = v == CalculationProfile.athlete;
                              }),
                            ),
                            if (_calculationProfile ==
                                CalculationProfile.athlete) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _bodyFatController,
                                decoration: const InputDecoration(
                                  labelText: 'Body Fat % (for Lean Body Mass)',
                                  hintText: 'e.g. 18.0 (3–60%)',
                                  prefixIcon: Icon(Icons.percent),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,2}\.?\d{0,1}'),
                                  ),
                                ],
                                validator: (v) {
                                  if (_calculationProfile !=
                                      CalculationProfile.athlete) {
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
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      MattePressScale(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _onSubmit,
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text(
                              'Get Started',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
