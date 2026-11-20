import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/database/database_helper.dart';
import '../../core/services/backup_service.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/user_profile.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../onboarding/onboarding_screen.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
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
      _showExportSuccessModal(file);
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

  void _showExportSuccessModal(File file) {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final fileSizeKb = (file.lengthSync() / 1024).toStringAsFixed(1);
    String savedDisplayPath = BackupService.formatDisplayPath(file.path, fileName);

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Color(0xFF4ADE80),
                          size: 28,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Backup Saved Successfully',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withAlpha(90),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Size: $fileSizeKb KB',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Saved to:\n$savedDisplayPath',
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(
                              Icons.folder_open_rounded,
                              size: 16,
                            ),
                            label: const Text('Choose Folder / Save'),
                            onPressed: () async {
                              final jsonStr = await file.readAsString();
                              final chosenPath =
                                  await BackupService.saveToUserChosenFolder(
                                fileName: fileName,
                                jsonString: jsonStr,
                              );
                              setModalState(() {
                                savedDisplayPath = chosenPath;
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Backup saved to $chosenPath',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.share, size: 16),
                            label: const Text('Share / Send File'),
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              await SharePlus.instance.share(
                                ShareParams(
                                  files: [
                                    XFile(
                                      file.path,
                                      mimeType: 'application/json',
                                    ),
                                  ],
                                  subject: 'Virgo Fitness Backup ($fileName)',
                                  text:
                                      'Virgo Fitness and Diet Tracker offline backup JSON.',
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showRestoreDialog() async {
    List<File> localBackups = [];
    try {
      final dir = await getApplicationDocumentsDirectory();
      localBackups = dir
          .listSync()
          .whereType<File>()
          .where((f) {
            final name = f.path.split(Platform.pathSeparator).last;
            return name.startsWith('virgo_backup_') && name.endsWith('.json');
          })
          .toList()
        ..sort(
          (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
        );
    } catch (_) {}

    if (!mounted) return;

    final textController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + bottomInset + 16,
            ),
            child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Restore Virgo Data',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Restore from a file on your device or a previously saved backup.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Option 1: Pick from Device
                  Card(
                    elevation: 0,
                    color: Theme.of(ctx)
                        .colorScheme
                        .primaryContainer
                        .withAlpha(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color:
                            Theme.of(ctx).colorScheme.primary.withAlpha(100),
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Theme.of(ctx).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.folder_open,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                      ),
                      title: const Text(
                        'Pick .json File from Device',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Select backup from Downloads or internal storage',
                        style: TextStyle(fontSize: 11),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        try {
                          final pickedFiles = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['json'],
                          );
                          if (pickedFiles.isNotEmpty &&
                              pickedFiles.first.path != null) {
                            final file = File(pickedFiles.first.path!);
                            final content = await file.readAsString();
                            await _performRestore(content);
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('File pick failed: $e'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Option 2: Locally Saved Backups
                  if (localBackups.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.history, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Locally Saved Backups (${localBackups.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...localBackups.take(5).map((file) {
                      final name =
                          file.path.split(Platform.pathSeparator).last;
                      final modDate = file.lastModifiedSync();
                      final dateStr =
                          DateFormat('yyyy-MM-dd HH:mm').format(modDate);
                      final sizeKb =
                          (file.lengthSync() / 1024).toStringAsFixed(1);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        elevation: 0.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          dense: true,
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '$dateStr • $sizeKb KB',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            child: const Text(
                              'Restore',
                              style: TextStyle(fontSize: 11),
                            ),
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              final content = await file.readAsString();
                              await _performRestore(content);
                            },
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                  ],

                  // Option 3: Manual JSON Text Paste
                  Theme(
                    data: Theme.of(ctx)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text(
                        'Or paste JSON string manually',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      children: [
                        TextField(
                          controller: textController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText:
                                'Paste valid Virgo backup JSON here...',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonal(
                            onPressed: () async {
                              final text = textController.text.trim();
                              if (text.isEmpty) return;
                              Navigator.of(ctx).pop();
                              await _performRestore(text);
                            },
                            child: const Text('Restore from Paste'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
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
                        const SizedBox(height: 12),

                        // Age
                        TextFormField(
                          controller: _ageController,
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

                        // Height & Weight
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _heightController,
                                decoration: const InputDecoration(
                                  labelText: 'Height (cm)',
                                  prefixIcon: Icon(Icons.height),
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

                        // Calculation Profile
                        const Text(
                          'Calculation Profile:',
                          style: TextStyle(fontWeight: FontWeight.w600),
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
                          }),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _getProfileDescription(_calculationProfile),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (_calculationProfile ==
                            CalculationProfile.athlete) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _bodyFatController,
                            decoration: const InputDecoration(
                              labelText: 'Body Fat % (for Lean Body Mass)',
                              prefixIcon: Icon(Icons.percent),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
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

                  // --- Appearance & Theme Section ---
                  _SectionCard(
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
                          selectedValue: ref.watch(themeModeProvider),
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
                          _getThemeModeDescription(ref.watch(themeModeProvider)),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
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
