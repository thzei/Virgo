import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/database/database_helper.dart';
import '../../core/services/backup_service.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../onboarding/onboarding_screen.dart';
import 'health_guide_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  late TextEditingController _bodyFatController;

  Gender _gender = Gender.male;
  ActivityLevel _activityLevel = ActivityLevel.sedentary;
  FitnessGoal _goal = FitnessGoal.maintenance;
  bool _isAthlete = false;
  final Set<String> _dietaryPreferences = {};

  bool _isInitialized = false;
  bool _isExporting = false;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController();
    _weightController = TextEditingController();
    _ageController = TextEditingController();
    _bodyFatController = TextEditingController();
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  void _populateFromProfile(UserProfile profile) {
    if (_isInitialized) return;
    _gender = profile.gender;
    _activityLevel = profile.activityLevel;
    _goal = profile.goal;
    _isAthlete = profile.isAthlete;
    _dietaryPreferences.clear();
    _dietaryPreferences.addAll(profile.dietaryPreferences);

    _heightController.text = profile.heightCm.toStringAsFixed(1);
    _weightController.text = profile.weightKg.toStringAsFixed(1);
    _ageController.text = profile.age.toString();
    if (profile.bodyFatPercentage != null) {
      _bodyFatController.text = profile.bodyFatPercentage!.toStringAsFixed(1);
    }
    _isInitialized = true;
  }

  Future<void> _saveBiometrics() async {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim()) ?? 25;
    final heightCm = double.tryParse(_heightController.text.trim()) ?? 170.0;
    final weightKg = double.tryParse(_weightController.text.trim()) ?? 65.0;
    final bodyFat = _isAthlete && _bodyFatController.text.trim().isNotEmpty
        ? double.tryParse(_bodyFatController.text.trim())
        : null;

    final updatedProfile = UserProfile(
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

    await ref.read(userProfileProvider.notifier).saveProfile(updatedProfile);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometric profile updated successfully!')),
      );
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _isExporting = true);
    try {
      final profile = ref.read(userProfileProvider).value;
      await BackupService.shareBackup(
        profile: profile,
        db: DatabaseHelper.instance,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _showRestoreDialog() async {
    final textController = TextEditingController();

    // Check for recent local backup files in app documents dir
    File? latestFile;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('virgo_backup_'))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

      if (files.isNotEmpty) {
        latestFile = files.first;
      }
    } catch (_) {}

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Restore Backup (JSON)'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (latestFile != null) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history, color: Colors.teal),
                      title: const Text('Restore Latest Local Backup'),
                      subtitle: Text(
                        latestFile.path.split(Platform.pathSeparator).last,
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: FilledButton.tonal(
                        child: const Text('Restore'),
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final content = await latestFile!.readAsString();
                          await _performRestore(content);
                        },
                      ),
                    ),
                    const Divider(height: 24),
                  ],
                  const Text(
                    'Or paste backup JSON content below:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: textController,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      hintText: 'Paste valid Virgo backup JSON here...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              child: const Text('Restore JSON'),
              onPressed: () async {
                final text = textController.text.trim();
                if (text.isEmpty) return;
                Navigator.of(ctx).pop();
                await _performRestore(text);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _performRestore(String jsonContent) async {
    setState(() => _isRestoring = true);
    try {
      final backup = await BackupService.restoreFromJson(
        jsonStr: jsonContent,
        db: DatabaseHelper.instance,
        profileNotifier: ref.read(userProfileProvider.notifier),
        logNotifier: ref.read(dailyLogProvider.notifier),
      );

      _isInitialized = false;
      if (backup.profile != null) {
        _populateFromProfile(backup.profile!);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored backup: ${backup.customFoods.length} custom foods, ${backup.dailyLogs.length} logs.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to restore backup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _resetApp() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Virgo Tracker?'),
        content: const Text(
          'This will clear your local biometric profile and return to onboarding. Your logged data remains in offline database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Profile'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(userProfileProvider.notifier).clearProfile();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
          (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profileAsync = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Backup'),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile != null) {
            _populateFromProfile(profile);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Health Guide Card ---
                  _SectionCard(
                    title: 'Health & Calculation Guide',
                    icon: Icons.menu_book_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Explore the science-backed formulas behind BMR, MOH Asian BMI thresholds, Suku Suku Separuh, and real-time MET workout burns.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Open Health Guide'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const HealthGuideScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Biometric Profile Section ---
                  _SectionCard(
                    title: 'Biometric Profile',
                    icon: Icons.person_outline,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Gender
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
                        const SizedBox(height: 12),

                        // Age
                        TextFormField(
                          controller: _ageController,
                          decoration: const InputDecoration(
                            labelText: 'Age',
                            prefixIcon: Icon(Icons.cake_outlined),
                            border: OutlineInputBorder(),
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

                        // Height & Weight
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _heightController,
                                decoration: const InputDecoration(
                                  labelText: 'Height (cm)',
                                  prefixIcon: Icon(Icons.height),
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                                controller: _weightController,
                                decoration: const InputDecoration(
                                  labelText: 'Weight (kg)',
                                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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

                        // Physical Activity Level
                        const Text(
                          'Physical Activity Level (PAL):',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        RadioGroup<ActivityLevel>(
                          groupValue: _activityLevel,
                          onChanged: (ActivityLevel? v) {
                            if (v != null) setState(() => _activityLevel = v);
                          },
                          child: Column(
                            children: ActivityLevel.values.map(
                              (level) => RadioListTile<ActivityLevel>(
                                title: Text(level.description),
                                value: level,
                                dense: true,
                              ),
                            ).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Goal
                        const Text(
                          'Fitness Goal:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        SegmentedButton<FitnessGoal>(
                          segments: const [
                            ButtonSegment(
                              value: FitnessGoal.weightGain,
                              label: Text('Muscle\n(+400)'),
                            ),
                            ButtonSegment(
                              value: FitnessGoal.weightLoss,
                              label: Text('Stamina\n(-400)'),
                            ),
                            ButtonSegment(
                              value: FitnessGoal.maintenance,
                              label: Text('Balanced\n(Plate Split)'),
                            ),
                          ],
                          selected: {_goal},
                          onSelectionChanged: (v) =>
                              setState(() => _goal = v.first),
                        ),
                        const SizedBox(height: 16),

                        // Casual vs Athlete
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Casual (Henry Oxford)'),
                              icon: Icon(Icons.directions_walk),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Athlete (Katch-McArdle)'),
                              icon: Icon(Icons.fitness_center),
                            ),
                          ],
                          selected: {_isAthlete},
                          onSelectionChanged: (v) =>
                              setState(() => _isAthlete = v.first),
                        ),
                        if (_isAthlete) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _bodyFatController,
                            decoration: const InputDecoration(
                              labelText: 'Body Fat % (for Lean Body Mass)',
                              prefixIcon: Icon(Icons.percent),
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (v) {
                              if (!_isAthlete) return null;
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
                          onPressed: _saveBiometrics,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Biometrics'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Offline Backup & Portability Section ---
                  _SectionCard(
                    title: 'Offline Data Backup & Restore',
                    icon: Icons.backup_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '100% Offline Single-User App. Export your data to JSON backup files to prevent loss when reinstalling or changing devices.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: _isExporting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.file_upload_outlined),
                                label: const Text('Export JSON'),
                                onPressed: _isExporting ? null : _exportBackup,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                icon: _isRestoring
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.file_download_outlined),
                                label: const Text('Restore Data'),
                                onPressed: _isRestoring ? null : _showRestoreDialog,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Reset Section ---
                  _SectionCard(
                    title: 'Account & Reset',
                    icon: Icons.refresh,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.delete_sweep_outlined, color: Colors.orange),
                          label: const Text(
                            "Clear Today's Logs",
                            style: TextStyle(color: Colors.orange),
                          ),
                          onPressed: () async {
                            await DatabaseHelper.instance.clearAllLogs();
                            await ref.read(dailyLogProvider.notifier).loadTodayLogs();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Today's logs cleared")),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.restart_alt, color: Colors.red),
                          label: const Text(
                            'Reset User Profile',
                            style: TextStyle(color: Colors.red),
                          ),
                          onPressed: _resetApp,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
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
            const Divider(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}
