import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/user_profile.dart';
import '../../models/weight_log.dart';
import '../../providers/user_profile_provider.dart';
import '../main_navigation_screen.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final bool startAtForm;
  const OnboardingScreen({super.key, this.startAtForm = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Intro Carousel state
  late bool _showIntro;
  final PageController _pageController = PageController();
  int _currentSlide = 0;

  // Form field controllers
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
    _pageController.dispose();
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

    // Save initial weight log for analytics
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
      return _buildIntroCarousel(context);
    }
    return _buildBiometricForm(context);
  }

  Widget _buildIntroCarousel(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final slides = [
      const _IntroSlideData(
        icon: Icons.local_fire_department_rounded,
        iconColor: Color(0xFF4ADE80),
        title: 'Personalized Daily Calories',
        subtitle:
            'Calibrated resting burn (BMR) and daily baseline expenditure customized to Southeast Asian metabolic equations and your activity level.',
      ),
      const _IntroSlideData(
        icon: Icons.restaurant_menu_rounded,
        iconColor: Color(0xFFFB923C),
        title: 'Balanced Plate & 5 Meal Slots',
        subtitle:
            'Structure your daily nutrition across 5 time-aware meal slots with automatic macro tracking tailored to your goal.',
      ),
      const _IntroSlideData(
        icon: Icons.fitness_center_rounded,
        iconColor: Color(0xFF38BDF8),
        title: 'Goal-Driven Progressive Training',
        subtitle:
            'Achieve stamina or muscle hypertrophy with our 30-day program, tracking sets, distance, dynamic MET auto-pace, and real-time fat burn.',
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top action bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.fitness_center, color: colorScheme.primary, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        'Virgo',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showIntro = false),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),

            // Carousel Pages
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (idx) => setState(() => _currentSlide = idx),
                itemBuilder: (context, index) {
                  final s = slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s.iconColor.withAlpha(25),
                            border: Border.all(
                              color: s.iconColor.withAlpha(80),
                              width: 2,
                            ),
                          ),
                          child: Icon(s.icon, size: 68, color: s.iconColor),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.subtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Dots & Navigation
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: Column(
                children: [
                  // Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slides.length, (idx) {
                      final isActive = idx == _currentSlide;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () {
                        if (_currentSlide < slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          setState(() => _showIntro = false);
                        }
                      },
                      child: Text(
                        _currentSlide == slides.length - 1
                            ? 'Get Started with Profile'
                            : 'Next',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
                // --- Header ---
                Icon(Icons.fitness_center, size: 48, color: colorScheme.primary),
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
                const _SectionLabel(label: 'Gender'),
                const SizedBox(height: 8),
                SegmentedButton<Gender>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: Gender.male,
                      label: Text('Male'),
                      icon: Icon(Icons.male),
                    ),
                    ButtonSegment(
                      value: Gender.female,
                      label: Text('Female'),
                      icon: Icon(Icons.female),
                    ),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (v) =>
                      setState(() => _gender = v.first),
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
                const _SectionLabel(label: 'Physical Activity Level (PAL)'),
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
                const _SectionLabel(label: 'Goal'),
                const SizedBox(height: 8),
                SegmentedButton<FitnessGoal>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: FitnessGoal.weightGain,
                      label: Text('Muscle', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: FitnessGoal.weightLoss,
                      label: Text('Stamina', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: FitnessGoal.maintenance,
                      label: Text('Balanced', maxLines: 1),
                    ),
                  ],
                  selected: {_goal},
                  onSelectionChanged: (v) =>
                      setState(() => _goal = v.first),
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
                const _SectionLabel(label: 'Dietary Preferences'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _DietChip(
                      label: 'Halal',
                      value: 'halal',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                    _DietChip(
                      label: 'Vegetarian',
                      value: 'vegetarian',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                    _DietChip(
                      label: 'Lactose Free',
                      value: 'lactose_free',
                      selected: _dietaryPreferences,
                      onChanged: () => setState(() {}),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // --- User Type ---
                const _SectionLabel(label: 'User Type'),
                const SizedBox(height: 8),
                SegmentedButton<CalculationProfile>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: CalculationProfile.asianStandard,
                      label: Text('Asian', maxLines: 1),
                      icon: Icon(Icons.location_on_outlined),
                    ),
                    ButtonSegment(
                      value: CalculationProfile.globalWho,
                      label: Text('Global', maxLines: 1),
                      icon: Icon(Icons.public_outlined),
                    ),
                    ButtonSegment(
                      value: CalculationProfile.athlete,
                      label: Text('Athlete', maxLines: 1),
                      icon: Icon(Icons.sports_gymnastics),
                    ),
                  ],
                  selected: {_calculationProfile},
                  onSelectionChanged: (v) => setState(() {
                    _calculationProfile = v.first;
                    _isAthlete = v.first == CalculationProfile.athlete;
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

class _IntroSlideData {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _IntroSlideData({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _DietChip extends StatelessWidget {
  final String label;
  final String value;
  final Set<String> selected;
  final VoidCallback onChanged;

  const _DietChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected.contains(value);
    return FilterChip(
      showCheckmark: false,
      label: Text(label),
      selected: isSelected,
      onSelected: (bool sel) {
        if (sel) {
          selected.add(value);
        } else {
          selected.remove(value);
        }
        onChanged();
      },
    );
  }
}
