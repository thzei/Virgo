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
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form field controllers
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _bodyFatController = TextEditingController();

  Gender _gender = Gender.male;
  ActivityLevel _activityLevel = ActivityLevel.sedentary;
  FitnessGoal _goal = FitnessGoal.maintenance;
  bool _isAthlete = false;
  final Set<String> _dietaryPreferences = {};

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

    final profile = UserProfile(
      gender: _gender,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: _activityLevel,
      goal: _goal,
      bodyFatPercentage: bodyFat,
      dietaryPreferences: _dietaryPreferences.toList(growable: false),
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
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
                _SectionLabel(label: 'Gender'),
                const SizedBox(height: 8),
                SegmentedButton<Gender>(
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
                _SectionLabel(label: 'Physical Activity Level (PAL)'),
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
                _SectionLabel(label: 'Goal'),
                const SizedBox(height: 8),
                SegmentedButton<FitnessGoal>(
                  segments: const [
                    ButtonSegment(
                      value: FitnessGoal.weightGain,
                      label: Text('Muscle\nFocus'),
                    ),
                    ButtonSegment(
                      value: FitnessGoal.weightLoss,
                      label: Text('Stamina\nFocus'),
                    ),
                    ButtonSegment(
                      value: FitnessGoal.maintenance,
                      label: Text('Balanced /\nHealthy'),
                    ),
                  ],
                  selected: {_goal},
                  onSelectionChanged: (v) =>
                      setState(() => _goal = v.first),
                ),
                const SizedBox(height: 16),

                // --- Dietary Preferences ---
                _SectionLabel(label: 'Dietary Preferences'),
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
                _SectionLabel(label: 'User Type'),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Casual'),
                      icon: Icon(Icons.directions_walk),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Athlete'),
                      icon: Icon(Icons.sports_gymnastics),
                    ),
                  ],
                  selected: {_isAthlete},
                  onSelectionChanged: (v) =>
                      setState(() => _isAthlete = v.first),
                ),
                const SizedBox(height: 8),
                if (_isAthlete) ...[
                  Text(
                    'Athlete mode uses Katch-McArdle BMR with lean body mass.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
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
                      if (!_isAthlete) return null;
                      final bf = double.tryParse(v?.trim() ?? '');
                      if (bf == null || bf < 3 || bf > 60) {
                        return 'Body fat must be between 3% and 60%';
                      }
                      return null;
                    },
                  ),
                ] else
                  Text(
                    'Casual mode uses Henry Oxford BMR (Asian / SE-Asian populations).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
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
