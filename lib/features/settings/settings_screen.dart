/// Role in Architecture: Presentation UI — Settings & Backup Screen
///
/// What it does: Displays the Health Guide link, Biometric Profile editor,
/// Obsidian/Warm Light theme selector, offline JSON export/restore, and resets.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/backup_service.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../meals/providers/daily_log_provider.dart';
import '../onboarding/onboarding_screen.dart';
import 'health_guide_screen.dart';
import 'models/user_profile.dart';
import 'providers/theme_provider.dart';
import 'providers/user_profile_provider.dart';
import 'widgets/backup_restore_sheets.dart';
import 'widgets/biometric_profile_card.dart';

/// Main Settings tab for configuring biometrics, theme mode, and JSON backups.
///
/// Watches `userProfileProvider` and `themeModeProvider` in `build()` so UI
/// stays reactive, while using `ref.read` for one-shot actions (save, reset).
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
  CalculationProfile _calculationProfile = CalculationProfile.asianStandard;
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
    _calculationProfile = profile.calculationProfile;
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
    final bodyFat = _calculationProfile == CalculationProfile.athlete &&
            _bodyFatController.text.trim().isNotEmpty
        ? double.tryParse(_bodyFatController.text.trim())
        : null;

    // Build a new immutable UserProfile via constructor rather than mutating fields.
    final updatedProfile = UserProfile(
      gender: _gender,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: _activityLevel,
      goal: _goal,
      bodyFatPercentage: bodyFat,
      dietaryPreferences: _dietaryPreferences.toList(growable: false),
      calculationProfile: _calculationProfile,
      isAthlete: _calculationProfile == CalculationProfile.athlete,
    );

    await ref.read(userProfileProvider.notifier).saveProfile(updatedProfile);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biometric profile updated successfully!'),
        ),
      );
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _isExporting = true);
    try {
      final profile = ref.read(userProfileProvider).value;
      final file = await BackupService.exportToFile(
        profile: profile,
        db: DatabaseHelper.instance,
      );
      if (!mounted) return;
      showExportSuccessModal(
        context: context,
        file: file,
        isMounted: () => mounted,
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
    final themeMode = ref.watch(themeModeProvider);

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

          // Bottom padding = 120 clears the floating Liquid Glass nav pill.
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- Health Guide Card ---
                  SettingsSectionCard(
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

                  // --- Biometric Profile Editor ---
                  BiometricProfileCard(
                    ageController: _ageController,
                    heightController: _heightController,
                    weightController: _weightController,
                    bodyFatController: _bodyFatController,
                    gender: _gender,
                    activityLevel: _activityLevel,
                    goal: _goal,
                    calculationProfile: _calculationProfile,
                    onGenderChanged: (v) => setState(() => _gender = v),
                    onActivityLevelChanged: (v) =>
                        setState(() => _activityLevel = v),
                    onGoalChanged: (v) => setState(() => _goal = v),
                    onCalculationProfileChanged: (v) =>
                        setState(() => _calculationProfile = v),
                    onSave: _saveBiometrics,
                  ),
                  const SizedBox(height: 16),

                  // --- Appearance & Theme Section ---
                  SettingsSectionCard(
                    title: 'Appearance & Theme',
                    icon: Icons.palette_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Theme Mode:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        LiquidGlassSegmentedControl<AppThemeMode>(
                          selectedValue: themeMode,
                          segments: const [
                            GlassSegment(
                              value: AppThemeMode.amoledDark,
                              label: 'Obsidian',
                              icon: Icons.dark_mode_outlined,
                            ),
                            GlassSegment(
                              value: AppThemeMode.cleanLight,
                              label: 'Warm Light',
                              icon: Icons.light_mode_outlined,
                            ),
                            GlassSegment(
                              value: AppThemeMode.system,
                              label: 'System',
                              icon: Icons.brightness_auto_outlined,
                            ),
                          ],
                          onValueChanged: (v) {
                            ref
                                .read(themeModeProvider.notifier)
                                .setThemeMode(v);
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getThemeModeDescription(themeMode),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Offline Backup & Portability Section ---
                  SettingsSectionCard(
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
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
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
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.file_download_outlined),
                                label: const Text('Restore Data'),
                                onPressed: _isRestoring
                                    ? null
                                    : () => showRestoreBackupModal(
                                          context: context,
                                          isMounted: () => mounted,
                                          onRestoreJson: _performRestore,
                                        ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- Reset Section ---
                  SettingsSectionCard(
                    title: 'Account & Reset',
                    icon: Icons.refresh,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            color: Colors.orange,
                          ),
                          label: const Text(
                            "Clear Today's Logs",
                            style: TextStyle(color: Colors.orange),
                          ),
                          onPressed: () async {
                            await DatabaseHelper.instance.clearAllLogs();
                            await ref
                                .read(dailyLogProvider.notifier)
                                .loadTodayLogs();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Today's logs cleared"),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon:
                              const Icon(Icons.restart_alt, color: Colors.red),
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

  String _getThemeModeDescription(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.amoledDark:
        return 'Obsidian Charcoal (#12141C) canvas with specular glass surfaces and Sunset Tangerine accents.';
      case AppThemeMode.cleanLight:
        return 'Warm Off-White (#F3EFEA) canvas with warm glass cards and Terracotta Tangerine accents.';
      case AppThemeMode.system:
        return 'Matches your device system dark or light appearance.';
    }
  }
}
