/// Role in Architecture: Presentation UI — Settings & Backup Screen
///
/// What it does: Renders iOS-style grouped Layer-1 sections (PROFILE, APPEARANCE,
/// DATA & BACKUP, and standalone GUIDE card) with clean Dark / Light / System
/// theme selection, contextual `(i)` info bubbles, and JSON backup controls.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_haptics.dart';
import '../../core/utils/backup_service.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../core/widgets/info_bubble_button.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
import '../../core/widgets/theme_reveal_overlay.dart';
import '../meals/providers/daily_log_provider.dart';
import '../onboarding/onboarding_screen.dart';
import 'health_guide_screen.dart';
import 'models/user_profile.dart';
import 'providers/theme_provider.dart';
import 'providers/user_profile_provider.dart';
import 'widgets/backup_restore_sheets.dart';
import 'widgets/biometric_profile_card.dart';

/// Main Settings tab for auto-saving biometrics, theme mode, JSON backups, and Guide.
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

  late FocusNode _ageFocus;
  late FocusNode _heightFocus;
  late FocusNode _weightFocus;
  late FocusNode _bodyFatFocus;

  Gender _gender = Gender.male;
  ActivityLevel _activityLevel = ActivityLevel.sedentary;
  FitnessGoal _goal = FitnessGoal.maintenance;
  CalculationProfile _calculationProfile = CalculationProfile.asianStandard;
  final Set<String> _dietaryPreferences = {};
  final Map<String, String> _localCustomTags = {};
  UserProfile? _lastSyncedProfile;

  bool _isInitialized = false;
  bool _isExporting = false;
  bool _isRestoring = false;
  bool _showSavedBadge = false;
  Timer? _savedBadgeTimer;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController();
    _weightController = TextEditingController();
    _ageController = TextEditingController();
    _bodyFatController = TextEditingController();

    _ageFocus = FocusNode()..addListener(() => _onFocusLoss(_ageFocus));
    _heightFocus = FocusNode()..addListener(() => _onFocusLoss(_heightFocus));
    _weightFocus = FocusNode()..addListener(() => _onFocusLoss(_weightFocus));
    _bodyFatFocus = FocusNode()..addListener(() => _onFocusLoss(_bodyFatFocus));
  }

  @override
  void dispose() {
    _savedBadgeTimer?.cancel();
    _ageFocus.dispose();
    _heightFocus.dispose();
    _weightFocus.dispose();
    _bodyFatFocus.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  void _onFocusLoss(FocusNode node) {
    if (!node.hasFocus && _isInitialized) {
      _autoSaveBiometrics(showFormErrors: true);
    }
  }

  void _populateFromProfile(UserProfile profile) {
    if (!_isInitialized) {
      _gender = profile.gender;
      _activityLevel = profile.activityLevel;
      _goal = profile.goal;
      _calculationProfile = profile.calculationProfile;
      _dietaryPreferences
        ..clear()
        ..addAll(profile.dietaryPreferences);

      _heightController.text = profile.heightCm.toStringAsFixed(1);
      _weightController.text = profile.weightKg.toStringAsFixed(1);
      _ageController.text = profile.age.toString();
      if (profile.bodyFatPercentage != null) {
        _bodyFatController.text =
            profile.bodyFatPercentage!.toStringAsFixed(1);
      } else {
        _bodyFatController.clear();
      }
      _isInitialized = true;
      _lastSyncedProfile = profile;
      return;
    }

    if (profile != _lastSyncedProfile) {
      _gender = profile.gender;
      _activityLevel = profile.activityLevel;
      _goal = profile.goal;
      _calculationProfile = profile.calculationProfile;
      _dietaryPreferences
        ..clear()
        ..addAll(profile.dietaryPreferences);

      if (!_heightFocus.hasFocus) {
        _heightController.text = profile.heightCm.toStringAsFixed(1);
      }
      if (!_weightFocus.hasFocus) {
        _weightController.text = profile.weightKg.toStringAsFixed(1);
      }
      if (!_ageFocus.hasFocus) {
        _ageController.text = profile.age.toString();
      }
      if (!_bodyFatFocus.hasFocus) {
        if (profile.bodyFatPercentage != null) {
          _bodyFatController.text =
              profile.bodyFatPercentage!.toStringAsFixed(1);
        } else {
          _bodyFatController.clear();
        }
      }
      _lastSyncedProfile = profile;
    }
  }

  Future<void> _autoSaveBiometrics({bool showFormErrors = false}) async {
    if (showFormErrors) {
      _formKey.currentState?.validate();
    }

    final currentSaved =
        ref.read(userProfileProvider).asData?.value ?? _lastSyncedProfile;

    final parsedAge = int.tryParse(_ageController.text.trim());
    final parsedHeight = double.tryParse(_heightController.text.trim());
    final parsedWeight = double.tryParse(_weightController.text.trim());

    final age = BiometricCalculator.isValidAge(parsedAge)
        ? parsedAge!
        : currentSaved?.age;
    final heightCm = BiometricCalculator.isValidHeight(parsedHeight)
        ? parsedHeight!
        : currentSaved?.heightCm;
    final weightKg = BiometricCalculator.isValidWeight(parsedWeight)
        ? parsedWeight!
        : currentSaved?.weightKg;

    if (age == null || heightCm == null || weightKg == null) {
      return;
    }

    final parsedBf = double.tryParse(_bodyFatController.text.trim());
    final validBf = (parsedBf != null && parsedBf >= 3 && parsedBf <= 60)
        ? parsedBf
        : null;
    final bodyFat = _calculationProfile == CalculationProfile.athlete
        ? validBf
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
      calculationProfile: _calculationProfile,
      isAthlete: _calculationProfile == CalculationProfile.athlete,
    );

    if (updatedProfile == _lastSyncedProfile) {
      return;
    }

    _lastSyncedProfile = updatedProfile;
    await ref.read(userProfileProvider.notifier).saveProfile(updatedProfile);

    if (!mounted) return;
    _savedBadgeTimer?.cancel();
    setState(() => _showSavedBadge = true);
    if (!_isTestBinding) {
      _savedBadgeTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) {
          setState(() => _showSavedBadge = false);
        }
      });
    }
  }

  void _toggleDietaryPreference(String tagKey) {
    setState(() {
      if (_dietaryPreferences.contains(tagKey)) {
        _dietaryPreferences.remove(tagKey);
      } else {
        _dietaryPreferences.add(tagKey);
      }
    });
    _autoSaveBiometrics();
  }

  Future<void> _showAddCustomDietaryTagDialog() async {
    final controller = TextEditingController();
    final raw = await showMatteDialog<String>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final primary = AppColors.primary(isDark);
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Custom Dietary Tag',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'e.g. Nut Free, Low Sugar, Vegan',
                  prefixIcon: Icon(Icons.label_outline_rounded),
                ),
                onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        Navigator.of(ctx).pop(controller.text.trim()),
                    child: const Text('Add'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();

    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return;

    String key;
    try {
      key = await DatabaseHelper.instance.insertCustomDietaryTag(trimmed);
    } catch (_) {
      key = DatabaseHelper.normalizeDietaryTagKey(trimmed);
    }
    if (key.isEmpty || !mounted) return;

    ref.invalidate(customDietaryTagsProvider);
    setState(() {
      _localCustomTags[key] = trimmed;
      _dietaryPreferences.add(key);
    });
    await _autoSaveBiometrics();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showMatteDialog<bool>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Reset Virgo?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will clear your local biometric profile and return to onboarding. Your logged data remains in offline database.',
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.burned(isDark),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Reset Profile'),
                ),
              ],
            ),
          ],
        ),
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
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final burnColor = AppColors.burned(isDark);
    final profileAsync = ref.watch(userProfileProvider);
    final themeMode = ref.watch(themeModeProvider);
    final hapticsEnabled = ref.watch(hapticsEnabledProvider);
    final customDietaryTags = <String, String>{
      ...ref.watch(customDietaryTagsProvider).asData?.value ??
          const <String, String>{},
      ..._localCustomTags,
    };

    return AmbientGlassBackground.wrapIfNeeded(
      context,
      child: MatteScrollHost(
        builder: (context, isScrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: MatteFrostedAppBar(
            isScrolled: isScrolled,
            title: const Text('Settings'),
          ),
          body: profileAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (profile) {
              if (profile != null) {
                _populateFromProfile(profile);
              }

              return Builder(
                builder: (bodyContext) {
                  final topInset = MediaQuery.paddingOf(bodyContext).top + 12.0;
                  // Bottom padding = 120 clears the floating Metaball nav pill.
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, topInset, 16, 120),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ─── 1. PROFILE SECTION ───
                          const SectionHeaderLabel('Profile'),
                          GlassCard(
                            padding: EdgeInsets.zero,
                            child: BiometricProfileCard(
                              ageController: _ageController,
                              heightController: _heightController,
                              weightController: _weightController,
                              bodyFatController: _bodyFatController,
                              ageFocusNode: _ageFocus,
                              heightFocusNode: _heightFocus,
                              weightFocusNode: _weightFocus,
                              bodyFatFocusNode: _bodyFatFocus,
                              gender: _gender,
                              activityLevel: _activityLevel,
                              goal: _goal,
                              calculationProfile: _calculationProfile,
                              dietaryPreferences: _dietaryPreferences,
                              customDietaryTags: customDietaryTags,
                              showSavedIndicator: _showSavedBadge,
                              embedded: true,
                              onGenderChanged: (v) {
                                AppHaptics.selection();
                                setState(() => _gender = v);
                                _autoSaveBiometrics();
                              },
                              onActivityLevelChanged: (v) {
                                AppHaptics.selection();
                                setState(() => _activityLevel = v);
                                _autoSaveBiometrics();
                              },
                              onGoalChanged: (v) {
                                AppHaptics.selection();
                                setState(() => _goal = v);
                                _autoSaveBiometrics();
                              },
                              onDietaryTagToggled: _toggleDietaryPreference,
                              onAddCustomDietaryTag:
                                  _showAddCustomDietaryTagDialog,
                              onCalculationProfileChanged: (v) {
                                AppHaptics.selection();
                                setState(() => _calculationProfile = v);
                                _autoSaveBiometrics();
                              },
                              onNumericChanged: () =>
                                  _autoSaveBiometrics(showFormErrors: false),
                              onNumericSubmitted: () =>
                                  _autoSaveBiometrics(showFormErrors: true),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ─── 2. APPEARANCE SECTION ───
                          const SectionHeaderLabel('Appearance'),
                          GlassCard(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Theme Mode',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                LiquidGlassSegmentedControl<AppThemeMode>(
                                  selectedValue: themeMode,
                                  segments: const [
                                    GlassSegment(
                                      value: AppThemeMode.amoledDark,
                                      label: 'Dark',
                                      icon: Icons.dark_mode_outlined,
                                    ),
                                    GlassSegment(
                                      value: AppThemeMode.cleanLight,
                                      label: 'Light',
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
                                  onValueChangedWithOffset: (v, tapOrigin) {
                                    final reveal =
                                        ThemeRevealOverlay.maybeOf(context);
                                    if (reveal != null) {
                                      reveal.triggerReveal(
                                        origin: tapOrigin,
                                        onSwitchTheme: () {
                                          ref
                                              .read(themeModeProvider.notifier)
                                              .setThemeMode(v);
                                        },
                                      );
                                    } else {
                                      ref
                                          .read(themeModeProvider.notifier)
                                          .setThemeMode(v);
                                    }
                                  },
                                ),
                                const SizedBox(height: 14),
                                const HairlineDivider(),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Text(
                                      'Haptic Feedback',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const InfoBubbleButton(
                                      title: 'Haptic Feedback',
                                      message:
                                          'Subtle tactile vibration when switching tabs, toggling controls, quick-logging meals, or swiping to remove entries.',
                                    ),
                                    const Spacer(),
                                    Switch.adaptive(
                                      value: hapticsEnabled,
                                      activeTrackColor: primary,
                                      onChanged: (val) => ref
                                          .read(hapticsEnabledProvider.notifier)
                                          .setEnabled(val),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ─── 3. DATA & BACKUP (MERGED WITH LOG/PROFILE RESET) ───
                          const SectionHeaderLabel('Data & Backup'),
                          GlassCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Offline Data Backup & Restore',
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const InfoBubbleButton(
                                            title: 'Offline Data & Backup',
                                            message:
                                                'Virgo runs 100% offline on your device. Export a JSON backup file before reinstalling or switching phones.',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: MattePressScale(
                                              child: OutlinedButton.icon(
                                                icon: _isExporting
                                                    ? const SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons
                                                            .file_upload_outlined,
                                                        size: 18,
                                                      ),
                                                label:
                                                    const Text('Export JSON'),
                                                onPressed: _isExporting
                                                    ? null
                                                    : _exportBackup,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: MattePressScale(
                                              child: FilledButton.tonalIcon(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor: primary
                                                      .withValues(alpha: 0.14),
                                                  foregroundColor: primary,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                  ),
                                                ),
                                                icon: _isRestoring
                                                    ? const SizedBox(
                                                        width: 16,
                                                        height: 16,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons
                                                            .file_download_outlined,
                                                        size: 18,
                                                      ),
                                                label:
                                                    const Text('Restore Data'),
                                                onPressed: _isRestoring
                                                    ? null
                                                    : () =>
                                                        showRestoreBackupModal(
                                                          context: context,
                                                          isMounted: () =>
                                                              mounted,
                                                          onRestoreJson:
                                                              _performRestore,
                                                        ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const HairlineDivider(indent: 16, endIndent: 16),
                                ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 2,
                                  ),
                                  leading: Icon(
                                    Icons.delete_sweep_outlined,
                                    color: primary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    "Clear Today's Logs",
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: primary,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onTap: () async {
                                    await DatabaseHelper.instance
                                        .clearAllLogs();
                                    await ref
                                        .read(dailyLogProvider.notifier)
                                        .loadTodayLogs();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text("Today's logs cleared"),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const HairlineDivider(indent: 16, endIndent: 16),
                                ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 2,
                                  ),
                                  leading: Icon(
                                    Icons.restart_alt,
                                    color: burnColor,
                                    size: 20,
                                  ),
                                  title: Text(
                                    'Reset User Profile',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: burnColor,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onTap: _resetApp,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ─── 4. STANDALONE HEALTH & CALCULATION GUIDE CARD ───
                          const SectionHeaderLabel('Guide'),
                          GlassCard(
                            padding: EdgeInsets.zero,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Icon(
                                Icons.menu_book_outlined,
                                color: primary,
                                size: 20,
                              ),
                              title: const Text(
                                'Health & Calculation Guide',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: Icon(
                                Icons.chevron_right_rounded,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const HealthGuideScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
