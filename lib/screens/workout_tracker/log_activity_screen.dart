import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/activity.dart';
import '../../models/activity_item.dart';
import '../../models/user_profile.dart';
import '../../models/workout_program.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/program_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';

/// Unified Workouts tab inspired by Samsung Health and Mi Fitness.
/// 1. Top Hero: 'Active 30-Day Program' banner with today's routine & 'View 30-Day Calendar'
/// 2. Below: 'Browse Activity Library' with horizontal category chips and clean search
/// 3. Predefined exercises strictly locked to their native tracking mode (with subtle Edit button)
/// 4. Single-line uncrushed titles on activity cards with mode in subtitle.
class LogActivityScreen extends ConsumerStatefulWidget {
  const LogActivityScreen({super.key});

  @override
  ConsumerState<LogActivityScreen> createState() => _LogActivityScreenState();
}

class _LogActivityScreenState extends ConsumerState<LogActivityScreen> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'all';
  List<Activity> _allActivities = [];
  List<String> _categories = List<String>.from(
    DatabaseHelper.builtInWorkoutCategories,
  );
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    var distinctCategories = List<String>.from(
      DatabaseHelper.builtInWorkoutCategories,
    );
    var results = <Activity>[];

    try {
      final allActs = await ref.read(activityProvider.future);
      distinctCategories =
          await ref.read(activityCategoriesProvider.future);
      final query = _searchController.text.trim().toLowerCase();
      results = allActs.where((a) {
        final matchesCategory = _selectedCategory == 'all' ||
            a.category.toLowerCase() == _selectedCategory.toLowerCase();
        final matchesQuery =
            query.isEmpty || a.name.toLowerCase().contains(query);
        return matchesCategory && matchesQuery;
      }).toList();
    } catch (_) {
      try {
        await DatabaseHelper.instance.seedDefaultData();
        distinctCategories =
            await DatabaseHelper.instance.getDistinctActivityCategories();
        final query = _searchController.text.trim();
        if (_selectedCategory == 'all') {
          results = query.isEmpty
              ? await DatabaseHelper.instance.getAllActivities()
              : await DatabaseHelper.instance.searchActivities(query);
        } else {
          results = query.isEmpty
              ? await DatabaseHelper.instance
                  .getActivitiesByCategory(_selectedCategory)
              : await DatabaseHelper.instance.searchActivities(
                  query,
                  category: _selectedCategory,
                );
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _categories = distinctCategories;
        _allActivities = results;
        _isLoading = false;
      });
    }
  }

  String _targetFocusForGoal(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.weightGain:
        return 'muscle';
      case FitnessGoal.weightLoss:
        return 'stamina';
      case FitnessGoal.maintenance:
        return 'balanced';
    }
  }

  void _openChecklistModal(BuildContext context, WorkoutProgramDay? routine) {
    if (routine == null) return;
    showProgramRoutineChecklistSheet(context, routine);
  }

  Future<void> _openCustomActivityDialog(double userWeightKg) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final customCategoryController = TextEditingController();
    final durationController = TextEditingController(text: '30');
    final caloriesController = TextEditingController();

    final availableCategories = <String>[
      ..._categories,
    ];
    String category = availableCategories.contains('Sports')
        ? 'Sports'
        : availableCategories.first;
    bool isCustomCategory = false;
    String intensity = 'Moderate';
    bool isManualCalories = false;
    bool saveToLibrary = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (statefulCtx, setSheetState) {
            final theme = Theme.of(sheetCtx);
            final colorScheme = theme.colorScheme;
            final isDark = theme.brightness == Brightness.dark;
            final bottomInset = MediaQuery.of(sheetCtx).viewPadding.bottom;

            double met = 5.0;
            if (intensity == 'Light') met = 3.0;
            if (intensity == 'Vigorous') met = 8.0;

            final duration =
                double.tryParse(durationController.text.trim()) ?? 30.0;
            final autoKcal = (met * 3.5 * userWeightKg / 200.0) * duration;

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF12151E).withValues(alpha: 0.96)
                        : const Color(0xFFFFFFFF).withValues(alpha: 0.96),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 16),
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Drag Handle
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.fitness_center,
                                    color: colorScheme.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Custom Activity',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.close, size: 20),
                                onPressed: () => Navigator.of(sheetCtx).pop(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: 'Activity Name *',
                              hintText: 'e.g. Pickleball, Rock Climbing',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Please enter a name'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Category',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...availableCategories.map((cat) {
                                final selected =
                                    !isCustomCategory && category == cat;
                                return ChoiceChip(
                                  showCheckmark: false,
                                  avatar: Icon(
                                    _iconForCategory(cat),
                                    size: 16,
                                  ),
                                  label: Text(cat),
                                  selected: selected,
                                  onSelected: (_) {
                                    setSheetState(() {
                                      isCustomCategory = false;
                                      category = cat;
                                    });
                                  },
                                );
                              }),
                              ActionChip(
                                label: Text(
                                  '+ Custom Category',
                                  style: TextStyle(
                                    fontWeight: isCustomCategory
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isCustomCategory
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                backgroundColor: isCustomCategory
                                    ? colorScheme.primary.withValues(alpha: 0.18)
                                    : null,
                                onPressed: () {
                                  setSheetState(() {
                                    isCustomCategory = true;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (isCustomCategory) ...[
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: customCategoryController,
                              decoration: const InputDecoration(
                                labelText: 'Custom Category Name *',
                                hintText:
                                    'e.g. Yoga, Swimming, Martial Arts, Pilates',
                              ),
                              validator: (v) {
                                if (!isCustomCategory) return null;
                                if (v == null || v.trim().isEmpty) {
                                  return 'Please enter a category name';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: durationController,
                            decoration: const InputDecoration(
                              labelText: 'Duration (minutes) *',
                              suffixText: 'mins',
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            validator: (v) {
                              final n = int.tryParse(v?.trim() ?? '');
                              if (n == null || n <= 0 || n > 360) {
                                return 'Enter 1 - 360 mins';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Equal-width Glass Highlight Cards for Auto vs Manual
                          Row(
                            children: [
                              Expanded(
                                child: _GlassHighlightCard(
                                  label: 'Auto (Intensity)',
                                  icon: Icons.speed,
                                  isSelected: !isManualCalories,
                                  onTap: () => setSheetState(
                                    () => isManualCalories = false,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _GlassHighlightCard(
                                  label: 'Direct (Manual kcal)',
                                  icon: Icons.edit_note,
                                  isSelected: isManualCalories,
                                  onTap: () => setSheetState(
                                    () => isManualCalories = true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          if (!isManualCalories) ...[
                            Text(
                              'Workout Intensity:',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Equal-width Glass Highlight Cards for Intensity (never wraps)
                            Row(
                              children: [
                                Expanded(
                                  child: _GlassHighlightCard(
                                    label: 'Light',
                                    isSelected: intensity == 'Light',
                                    onTap: () => setSheetState(
                                      () => intensity = 'Light',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _GlassHighlightCard(
                                    label: 'Moderate',
                                    isSelected: intensity == 'Moderate',
                                    onTap: () => setSheetState(
                                      () => intensity = 'Moderate',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _GlassHighlightCard(
                                    label: 'Vigorous',
                                    isSelected: intensity == 'Vigorous',
                                    onTap: () => setSheetState(
                                      () => intensity = 'Vigorous',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark
                                        ? const Color(0xFFFF5A5F)
                                        : const Color(0xFFE11D48))
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 18,
                                    color: isDark
                                        ? const Color(0xFFFF5A5F)
                                        : const Color(0xFFE11D48),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Estimated Burn: ~${autoKcal.toStringAsFixed(0)} kcal',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFFFF5A5F)
                                          : const Color(0xFFE11D48),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
                            TextFormField(
                              controller: caloriesController,
                              decoration: const InputDecoration(
                                labelText: 'Manual Calories Burned (kcal) *',
                                suffixText: 'kcal',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              validator: (v) {
                                if (!isManualCalories) return null;
                                final c = double.tryParse(v?.trim() ?? '');
                                if (c == null || c <= 0) {
                                  return 'Enter valid calories';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 12),

                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Save to Activity Library',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text(
                              'Easily log this custom movement again anytime',
                              style: TextStyle(fontSize: 11),
                            ),
                            value: saveToLibrary,
                            onChanged: (v) =>
                                setSheetState(() => saveToLibrary = v),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => Navigator.of(sheetCtx).pop(),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  icon: const Icon(Icons.check, size: 16),
                                  label: const Text('Log Workout'),
                                  onPressed: () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    final name = nameController.text.trim();
                                    final finalCategory = isCustomCategory
                                        ? customCategoryController.text.trim()
                                        : category;
                                    final durationVal = double.parse(
                                      durationController.text.trim(),
                                    );
                                    final burned = isManualCalories
                                        ? double.parse(
                                            caloriesController.text.trim(),
                                          )
                                        : autoKcal;

                                    if (isCustomCategory &&
                                        finalCategory.isNotEmpty) {
                                      await DatabaseHelper.instance
                                          .insertCustomWorkoutCategory(
                                        finalCategory,
                                      );
                                    }

                                    if (saveToLibrary) {
                                      await DatabaseHelper.instance
                                          .insertActivity(
                                        Activity(
                                          name: name,
                                          category: finalCategory,
                                          metValue: met,
                                          targetFocus: 'balanced',
                                          defaultMode: 'rounds',
                                        ),
                                      );
                                    }

                                    ref.invalidate(activityProvider);
                                    ref.invalidate(activityCategoriesProvider);

                                    await ref
                                        .read(dailyLogProvider.notifier)
                                        .addActivityLog(
                                          itemId: null,
                                          name: name,
                                          durationMinutes: durationVal,
                                          caloriesBurned: burned,
                                          exerciseMode: 'rounds',
                                        );

                                    if (sheetCtx.mounted) {
                                      Navigator.of(sheetCtx).pop();
                                    }
                                    if (mounted) {
                                      await _loadActivities();
                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Logged "$name" (~${burned.toStringAsFixed(0)} kcal)',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onActivitySelected(Activity activity, double userWeightKg) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SamsungHealthWorkoutSheet(
        activity: activity,
        userWeightKg: userWeightKg,
        availableCategories: _categories,
        onActivityUpdated: (_) {
          _loadActivities();
        },
      ),
    );
  }

  void _open30DayCalendarSheet(BuildContext context, FitnessGoal userGoal) {
    showThirtyDayScheduleSheet(context, userGoal, ref);
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profile = ref.watch(userProfileProvider).value;
    final userWeight = profile?.weightKg ?? 70.0;
    final userGoal = profile?.goal ?? FitnessGoal.maintenance;
    final recommendedFocus = _targetFocusForGoal(userGoal);
    final programState = ref.watch(workoutProgramProvider);

    // Split activities into recommended and others
    final recommendedActivities = _allActivities
        .where((a) => a.targetFocus == recommendedFocus)
        .toList(growable: false);

    final otherActivities = _allActivities
        .where((a) => a.targetFocus != recommendedFocus)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Exercise'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadActivities();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 105),
          children: [
            // ─── 1. ACTIVE 30-DAY PROGRAM BANNER CARD ───
            _ActiveProgramBanner(
              programState: programState,
              userGoal: userGoal,
              onOpenCalendar: () => _open30DayCalendarSheet(context, userGoal),
              onLogRoutine: () =>
                  _openChecklistModal(context, programState.todayRoutine),
            ),
            const SizedBox(height: 24),

            // ─── 2. BROWSE ACTIVITY LIBRARY SECTION ───
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Browse Activity Library',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_allActivities.length} exercises',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Category Filter Chips (Dynamic from SQLite activities + custom categories)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryFilterChip(
                    label: 'All',
                    icon: Icons.grid_view_rounded,
                    isSelected: _selectedCategory.toLowerCase() == 'all',
                    onSelected: () {
                      setState(() => _selectedCategory = 'all');
                      _loadActivities();
                    },
                  ),
                  for (final cat in _categories) ...[
                    const SizedBox(width: 8),
                    _CategoryFilterChip(
                      label: cat,
                      icon: _iconForCategory(cat),
                      isSelected:
                          _selectedCategory.toLowerCase() == cat.toLowerCase(),
                      onSelected: () {
                        setState(() => _selectedCategory = cat);
                        _loadActivities();
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Search input & Custom Activity button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search workouts...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _loadActivities();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (_) => _loadActivities(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Custom'),
                  onPressed: () => _openCustomActivityDialog(userWeight),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Activity List
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_allActivities.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: theme.colorScheme.outline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No activities found',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Try adjusting your search or select another category.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              if (_selectedCategory == 'all' &&
                  _searchController.text.trim().isEmpty &&
                  recommendedActivities.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: colorScheme.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Recommended for Your Goal (${userGoal.label.split('(').first.trim()})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...recommendedActivities.map(
                  (act) => _ActivityTile(
                    activity: act,
                    userWeightKg: userWeight,
                    isRecommended: true,
                    onTap: () => _onActivitySelected(act, userWeight),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'All Exercises',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...otherActivities.map(
                  (act) => _ActivityTile(
                    activity: act,
                    userWeightKg: userWeight,
                    isRecommended: false,
                    onTap: () => _onActivitySelected(act, userWeight),
                  ),
                ),
              ] else ...[
                ..._allActivities.map(
                  (act) => _ActivityTile(
                    activity: act,
                    userWeightKg: userWeight,
                    isRecommended: false,
                    onTap: () => _onActivitySelected(act, userWeight),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Active 30-Day Program Banner Card
// ─────────────────────────────────────────────────

class _ActiveProgramBanner extends ConsumerWidget {
  final WorkoutProgramState programState;
  final FitnessGoal userGoal;
  final VoidCallback onOpenCalendar;
  final VoidCallback onLogRoutine;

  const _ActiveProgramBanner({
    required this.programState,
    required this.userGoal,
    required this.onOpenCalendar,
    required this.onLogRoutine,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final routine = programState.todayRoutine;
    final isCompletedToday = programState.isCompletedToday;
    final isPausedToday = programState.isPausedToday;
    final isCompleted =
        programState.isCurrentDayCompleted || isCompletedToday;
    final emeraldColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final durationColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    String programTitle;
    switch (userGoal) {
      case FitnessGoal.weightGain:
        programTitle = '30-Day Muscle Hypertrophy';
        break;
      case FitnessGoal.weightLoss:
        programTitle = '30-Day Aerobic Engine & VO2 Max';
        break;
      case FitnessGoal.maintenance:
        programTitle = '30-Day Functional Bodyweight & Sports';
        break;
    }

    return GlassCard(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top tag and View Calendar button
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isCompletedToday
                          ? emeraldColor
                          : (isPausedToday
                              ? durationColor
                              : colorScheme.primary))
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isCompletedToday
                      ? '✓ DAY ${programState.completedTodayDayNumber} COMPLETED TODAY'
                      : (isPausedToday
                          ? '⏸ RESTING TODAY • DAY ${programState.currentDay} PAUSED'
                          : 'ACTIVE 30-DAY PROGRAM'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isCompletedToday
                        ? emeraldColor
                        : (isPausedToday
                            ? durationColor
                            : colorScheme.primary),
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: const Text(
                  'View 30-Day Calendar',
                  style: TextStyle(fontSize: 12),
                ),
                onPressed: onOpenCalendar,
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            programTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              programState.palBadgeLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Day ${programState.currentDay} of 30',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Flexible(
                child: Text(
                  '${(programState.completionPercentage * 100).toStringAsFixed(0)}% Completed (${programState.completedDays.length}/30)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: programState.completionPercentage,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),

          if (isPausedToday) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: durationColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resting Today • Day ${programState.currentDay} Paused',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Taking a recovery day (0 kcal). Day ${programState.currentDay} will be ready tomorrow!',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          icon: const Icon(Icons.play_arrow_rounded, size: 16),
                          label: const Text(
                            'Resume Workout',
                            style: TextStyle(fontSize: 12),
                          ),
                          onPressed: () async {
                            await ref
                                .read(workoutProgramProvider.notifier)
                                .resumeWorkoutToday();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Resumed Day ${programState.currentDay} workout!',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 16,
                        ),
                        label: const Text(
                          'Schedule',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: onOpenCalendar,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (isCompletedToday) ...[
            Builder(
              builder: (context) {
                final completedDayNum = programState.completedTodayDayNumber;
                final completedRoutine = programState.completedTodayRoutine;
                final routineLogsBurn = ref
                    .watch(dailyLogProvider)
                    .logs
                    .where(
                      (l) =>
                          l.isActivity &&
                          l.mealSlot == 'Day $completedDayNum Routine',
                    )
                    .fold<double>(0.0, (sum, l) => sum + l.calories);
                final burnedKcal = completedRoutine?.isRestDay == true
                    ? 0
                    : (routineLogsBurn > 0
                        ? routineLogsBurn.round()
                        : (completedRoutine?.estimatedTotalCalories.round() ??
                            0));
                final nextDayNum = (completedDayNum + 1).clamp(1, 30);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: emeraldColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Great work! Today's workout is complete.",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        completedRoutine?.isRestDay == true
                            ? 'You checked in Day $completedDayNum • Scheduled Recovery & Mobility (0 kcal). Rest up — Day $nextDayNum unlocks tomorrow.'
                            : 'You finished Day $completedDayNum (~$burnedKcal kcal burned). Rest up — Day $nextDayNum unlocks tomorrow.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              icon: const Icon(
                                Icons.calendar_month_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'View 30-Day Schedule',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: onOpenCalendar,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.undo_rounded, size: 16),
                            label: const Text(
                              'Undo',
                              style: TextStyle(fontSize: 12),
                            ),
                            onPressed: () async {
                              await ref
                                  .read(workoutProgramProvider.notifier)
                                  .undoToday();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Today's program routine undone.",
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ] else if (routine != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withAlpha(80),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isCompleted
                            ? emeraldColor.withValues(alpha: 0.18)
                            : colorScheme.primaryContainer,
                        child: Icon(
                          routine.isRestDay
                              ? Icons.self_improvement_rounded
                              : (isCompleted ? Icons.check : Icons.play_arrow),
                          color:
                              isCompleted ? emeraldColor : colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              routine.isRestDay
                                  ? 'Day ${routine.dayNumber} • Scheduled Recovery & Mobility (0 kcal)'
                                  : 'Day ${routine.dayNumber} • ${routine.title}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              routine.isRestDay
                                  ? '0 extra workout kcal • Recovery & mobility'
                                  : '${routine.exercises.length} exercises • ~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!routine.isRestDay)
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: isCompleted ? null : onLogRoutine,
                          child: Text(
                            isCompleted ? 'Done' : 'Start',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  if (routine.isRestDay) ...[
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      icon: const Icon(
                        Icons.self_improvement_rounded,
                        size: 16,
                      ),
                      label: const Text(
                        '✓ Check In Rest Day',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: isCompleted
                          ? null
                          : () async {
                              final ok = await ref
                                  .read(workoutProgramProvider.notifier)
                                  .checkInScheduledRestDay();
                              if (context.mounted && ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Checked in Day ${routine.dayNumber} Scheduled Rest Day (0 kcal)!',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Activity List Tile (Single Line Title & Mode in Subtitle)
// ─────────────────────────────────────────────────

class _ActivityTile extends StatelessWidget {
  final Activity activity;
  final double userWeightKg;
  final bool isRecommended;
  final VoidCallback onTap;

  const _ActivityTile({
    required this.activity,
    required this.userWeightKg,
    required this.isRecommended,
    required this.onTap,
  });

  String _formatCategory(String cat) {
    if (cat.isEmpty) return cat;
    return cat[0].toUpperCase() + cat.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final detectedMode = activity.defaultMode != null
        ? ExerciseMode.fromKey(activity.defaultMode)
        : WorkoutCalculator.detectMode(
            name: activity.name,
            category: activity.category,
          );

    final estBurn30Min = BiometricCalculator.calculateActivityBurn(
      metValue: activity.metValue,
      weightKg: userWeightKg,
      durationMinutes: 30,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: isRecommended ? 1.5 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isRecommended
            ? BorderSide(color: colorScheme.primary.withAlpha(120), width: 1.5)
            : BorderSide(color: colorScheme.outlineVariant.withAlpha(40)),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: isRecommended
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          child: Icon(
            _iconForCategory(activity.category),
            color: isRecommended
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 20,
          ),
        ),
        // Title on a SINGLE clean line without wide badge overcrowding
        title: Text(
          activity.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Mode label placed cleanly into subtitle
        subtitle: Text(
          '${_formatCategory(activity.category)} • ${detectedMode.label} • ~${estBurn30Min.toStringAsFixed(0)} kcal/30m',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right, size: 18),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// 30-Day Calendar Sheet & Shared Routine Checklist Modal
// ─────────────────────────────────────────────────

void showProgramRoutineChecklistSheet(
  BuildContext context,
  WorkoutProgramDay routine,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ProgramRoutineChecklistSheet(routine: routine),
  );
}

void showThirtyDayScheduleSheet(
  BuildContext context,
  FitnessGoal userGoal,
  WidgetRef ref,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return _ThirtyDayCalendarSheet(
        userGoal: userGoal,
        onDayTapped: (day, isCurrent, isCompleted) {
          _showProgramDayDetailSheet(context, ref, day, isCurrent, isCompleted);
        },
      );
    },
  );
}

void _showProgramDayDetailSheet(
  BuildContext context,
  WidgetRef ref,
  WorkoutProgramDay day,
  bool isCurrentDay,
  bool isCompleted,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Consumer(
        builder: (ctx, ref, _) {
          final theme = Theme.of(ctx);
          final colorScheme = theme.colorScheme;
          final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
          final programState = ref.watch(workoutProgramProvider);
          final liveIsCompleted =
              programState.completedDays.contains(day.dayNumber);
          final liveIsCurrent = day.dayNumber == programState.currentDay;

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'DAY ${day.dayNumber}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          day.focus.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    day.isRestDay
                        ? 'Day ${day.dayNumber} • Scheduled Recovery & Mobility (0 kcal)'
                        : day.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.tips,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Divider(height: 24),
                  if (day.isRestDay)
                    const Text(
                      'Scheduled Rest Day (0 kcal): Focus on hydration, gentle mobility, and recovery.',
                    )
                  else ...[
                    const Text(
                      'Prescribed Exercises:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...day.exercises.map((ex) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Icon(
                              _iconForCategory(ex.category),
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ex.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              ex.summaryLabel,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 20),
                  if (!programState.isCompletedToday)
                    Row(
                      children: [
                        if (!liveIsCurrent)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                ref
                                    .read(workoutProgramProvider.notifier)
                                    .setCurrentDay(day.dayNumber);
                                Navigator.of(ctx).pop();
                              },
                              child: const Text('Set as Active Day'),
                            ),
                          ),
                        if (!liveIsCurrent) const SizedBox(width: 12),
                        Expanded(
                          child: day.isRestDay &&
                                  liveIsCurrent &&
                                  !liveIsCompleted
                              ? FilledButton.icon(
                                  icon: const Icon(
                                    Icons.self_improvement_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('✓ Check In Rest Day'),
                                  onPressed: () async {
                                    await ref
                                        .read(workoutProgramProvider.notifier)
                                        .checkInScheduledRestDay();
                                    if (ctx.mounted) {
                                      Navigator.of(ctx).pop();
                                    }
                                  },
                                )
                              : FilledButton(
                                  onPressed: () {
                                    if (liveIsCompleted) {
                                      ref
                                          .read(
                                            workoutProgramProvider.notifier,
                                          )
                                          .uncompleteDay(day.dayNumber);
                                    } else {
                                      ref
                                          .read(
                                            workoutProgramProvider.notifier,
                                          )
                                          .completeDay(
                                            day.dayNumber,
                                            advanceIfCurrent: liveIsCurrent,
                                          );
                                    }
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(
                                    liveIsCompleted
                                        ? 'Mark Incomplete'
                                        : 'Mark Completed',
                                  ),
                                ),
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withAlpha(80),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Routine locked for today — Day ${programState.currentDay} unlocks tomorrow.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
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
        },
      );
    },
  );
}

class _ThirtyDayCalendarSheet extends ConsumerWidget {
  final FitnessGoal userGoal;
  final void Function(WorkoutProgramDay day, bool isCurrent, bool isCompleted)
      onDayTapped;

  const _ThirtyDayCalendarSheet({
    required this.userGoal,
    required this.onDayTapped,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final programState = ref.watch(workoutProgramProvider);
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '30-Day Program Schedule',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  icon: const Icon(Icons.restart_alt, size: 16),
                  label: const Text(
                    'Reset / Undo',
                    style: TextStyle(fontSize: 12),
                  ),
                  onPressed: () => _showResetOrUndoDialog(context, ref),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  programState.palBadgeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
            Text(
              programState.isCompletedToday
                  ? "Today's routine is completed and locked. Next program day unlocks tomorrow."
                  : 'Tap any day to preview prescribed exercises or take a recovery day.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.self_improvement_rounded, size: 18),
              label: Text(
                programState.isCompletedToday
                    ? 'Locked Until Tomorrow (Completed Today)'
                    : (programState.isPausedToday
                        ? "Resume Today's Workout (Paused)"
                        : (programState.todayRoutine?.isRestDay == true
                            ? '✓ Check In Rest Day'
                            : 'Take a Rest Day Today')),
              ),
              onPressed: programState.isCompletedToday
                  ? null
                  : () async {
                      if (programState.isPausedToday) {
                        await ref
                            .read(workoutProgramProvider.notifier)
                            .resumeWorkoutToday();
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Resumed Day ${programState.currentDay} workout!',
                              ),
                            ),
                          );
                        }
                        return;
                      }
                      final ok = await ref
                          .read(workoutProgramProvider.notifier)
                          .takeRestDayToday();
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        if (ok) {
                          final isScheduledRest =
                              programState.todayRoutine?.isRestDay == true;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isScheduledRest
                                    ? 'Checked in Scheduled Rest Day (0 kcal)!'
                                    : 'Day ${programState.currentDay} paused for recovery (0 kcal) — ready tomorrow!',
                              ),
                            ),
                          );
                        }
                      }
                    },
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: programState.programDays.length,
                itemBuilder: (context, index) {
                  final d = programState.programDays[index];
                  final dayCompleted =
                      programState.completedDays.contains(d.dayNumber);
                  final isCurrent = d.dayNumber == programState.currentDay;
                  final isActiveToday =
                      isCurrent && !programState.isCompletedToday;
                  final isTomorrowLocked =
                      isCurrent && programState.isCompletedToday;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    elevation: isActiveToday ? 1.5 : 0.5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isActiveToday
                          ? BorderSide(color: colorScheme.primary, width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      onTap: () {
                        Navigator.of(context).pop();
                        onDayTapped(d, isCurrent, dayCompleted);
                      },
                      leading: CircleAvatar(
                        backgroundColor: dayCompleted
                            ? const Color(0xFF34D399).withValues(alpha: 0.20)
                            : (isActiveToday
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerHighest),
                        child: dayCompleted
                            ? const Icon(Icons.check,
                                color: Color(0xFF059669), size: 20)
                            : Text(
                                '${d.dayNumber}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isActiveToday
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      title: Text(
                        d.isRestDay
                            ? 'Day ${d.dayNumber} • Scheduled Recovery & Mobility'
                            : 'Day ${d.dayNumber} • ${d.title}',
                        style: TextStyle(
                          fontWeight: isActiveToday
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        d.isRestDay
                            ? 'Scheduled Recovery & Mobility (0 kcal)'
                            : '${d.exercises.length} exercises • ~${d.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: isActiveToday
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withAlpha(30),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'ACTIVE',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            )
                          : (isTomorrowLocked
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        size: 10,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'TOMORROW',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : const Icon(Icons.arrow_forward_ios, size: 12)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetOrUndoDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset or Undo Program'),
        content: const Text(
          'Choose an action:\n\n'
          '• Undo Today: Unmarks today\'s routine and deletes today\'s program workout log so you can re-log.\n\n'
          '• Reset to Day 1: Restarts the entire 30-day program from Day 1.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(workoutProgramProvider.notifier).undoToday();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Today\'s program routine undone.'),
                  ),
                );
              }
            },
            child: const Text('Undo Today'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(workoutProgramProvider.notifier).resetProgram();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Program reset back to Day 1.')),
                );
              }
            },
            child: const Text('Reset to Day 1'),
          ),
        ],
      ),
    );
  }
}

class _GlassHighlightCard extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _GlassHighlightCard({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final selectedBg = colorScheme.primary.withValues(alpha: 0.18);
    final unselectedBg = isDark
        ? const Color(0xFF151821).withValues(alpha: 0.55)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          foregroundPainter: SpecularRimPainter(
            borderRadius: BorderRadius.circular(12),
            isDark: isDark,
            strokeWidth: isSelected ? 1.2 : 0.9,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? selectedBg : unselectedBg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onSelected;

  const _CategoryFilterChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      showCheckmark: false,
      avatar: icon != null ? Icon(icon, size: 16) : null,
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
    );
  }
}

IconData _iconForCategory(String category) {
  final lower = category.trim().toLowerCase();
  if (lower.contains('yoga') ||
      lower.contains('mobility') ||
      lower.contains('pilates') ||
      lower.contains('stretch') ||
      lower.contains('flexibility')) {
    return Icons.self_improvement_rounded;
  }
  switch (lower) {
    case 'gym':
      return Icons.fitness_center_rounded;
    case 'calisthenics':
      return Icons.accessibility_new_rounded;
    case 'cardio':
    case 'running':
      return Icons.directions_run_rounded;
    case 'walking':
      return Icons.directions_walk_rounded;
    case 'cycling':
      return Icons.directions_bike_rounded;
    case 'swimming':
      return Icons.pool_rounded;
    case 'sports':
      return Icons.sports_tennis_rounded;
    case 'martial arts':
    case 'boxing':
      return Icons.sports_mma_rounded;
    default:
      return Icons.bolt_rounded;
  }
}

// ─────────────────────────────────────────────────
// Samsung Health / Mi Fitness Locked Workout Bottom Sheet
// ─────────────────────────────────────────────────

class _SamsungHealthWorkoutSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final double userWeightKg;
  final List<String> availableCategories;
  final ValueChanged<Activity>? onActivityUpdated;

  const _SamsungHealthWorkoutSheet({
    required this.activity,
    required this.userWeightKg,
    this.availableCategories = const [
      'Gym',
      'Calisthenics',
      'Cardio',
      'Sports',
      'Yoga & Mobility',
    ],
    this.onActivityUpdated,
  });

  @override
  ConsumerState<_SamsungHealthWorkoutSheet> createState() =>
      _SamsungHealthWorkoutSheetState();
}

class _SamsungHealthWorkoutSheetState
    extends ConsumerState<_SamsungHealthWorkoutSheet> {
  late Activity _activity;
  late ExerciseMode _mode;

  // Mode 1: Distance
  double _distanceKm = 3.0;
  int _distanceDurationMinutes = 30;

  // Mode 2: Strength
  int _sets = 3;
  int _reps = 10;
  double _weightLiftedKg = 20.0;
  int _restSeconds = 60;

  // Mode 3: Rounds (Jump rope or sports)
  int _skipsCount = 500;
  int _roundsCount = 3;
  double _roundDurationMinutes = 3.0;
  String _sportsIntensity = 'casual'; // 'casual' or 'competitive'

  // Mode 4: Yoga & Mobility (Flow Intensity & Session Duration)
  double _yogaMet = 3.3; // 2.5 (Gentle), 3.3 (Flow), 4.0 (Power)
  int _yogaDurationMinutes = 30;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _mode = _activity.defaultMode != null
        ? ExerciseMode.fromKey(_activity.defaultMode)
        : WorkoutCalculator.detectMode(
            name: _activity.name,
            category: _activity.category,
          );
    if (_activity.metValue <= 2.8) {
      _yogaMet = 2.5;
    } else if (_activity.metValue >= 3.7) {
      _yogaMet = 4.0;
    } else {
      _yogaMet = 3.3;
    }
  }

  bool get _isJumpRope =>
      _activity.name.toLowerCase().contains('jump rope') ||
      _activity.name.toLowerCase().contains('rope');

  bool get _isYogaOrMobility {
    final lower = _activity.category.trim().toLowerCase();
    return lower.contains('yoga') ||
        lower.contains('mobility') ||
        lower.contains('pilates');
  }

  Future<void> _openEditExerciseSheet(BuildContext context) async {
    final catsAsync = ref.read(activityCategoriesProvider);
    final categories = catsAsync.value ?? widget.availableCategories;

    final updated = await showModalBottomSheet<Activity>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditExerciseSheet(
        activity: _activity,
        currentMode: _mode,
        availableCategories: categories,
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _activity = updated;
        if (updated.defaultMode != null) {
          _mode = ExerciseMode.fromKey(updated.defaultMode);
        }
      });
      widget.onActivityUpdated?.call(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final activity = _activity;
    final profile = ref.watch(userProfileProvider).value;
    final profileWeightKg = profile?.weightKg ?? widget.userWeightKg;
    final isBodyweight = activity.isBodyweight;
    final effectiveUserWeightKg = profileWeightKg;

    final catLower = activity.category.trim().toLowerCase();
    final isNonBodyweightPillCategory = _isYogaOrMobility ||
        catLower == 'cardio' ||
        catLower == 'sports';
    final showBodyweightPill = isBodyweight && !isNonBodyweightPillCategory;

    // Compute live metrics based on strictly assigned mode
    double totalCaloriesBurned = 0.0;
    double workoutDurationMinutes = 0.0;

    if (_isYogaOrMobility) {
      totalCaloriesBurned = BiometricCalculator.calculateActivityBurn(
        metValue: _yogaMet,
        weightKg: effectiveUserWeightKg,
        durationMinutes: _yogaDurationMinutes,
      );
      workoutDurationMinutes = _yogaDurationMinutes.toDouble();
    } else {
      switch (_mode) {
        case ExerciseMode.distance:
          final speed = WorkoutCalculator.calculateSpeedKmh(
            distanceKm: _distanceKm,
            durationMinutes: _distanceDurationMinutes.toDouble(),
          );
          final dynamicMet = WorkoutCalculator.getDynamicDistanceMet(
            activityName: activity.name,
            speedKmh: speed,
            defaultMet: activity.metValue,
          );
          totalCaloriesBurned =
              WorkoutCalculator.calculateDistanceCaloriesBurned(
            met: dynamicMet,
            weightKg: effectiveUserWeightKg,
            durationMinutes: _distanceDurationMinutes.toDouble(),
          );
          workoutDurationMinutes = _distanceDurationMinutes.toDouble();
          break;

        case ExerciseMode.strength:
          totalCaloriesBurned =
              WorkoutCalculator.calculateStrengthCaloriesBurned(
            sets: _sets,
            reps: _reps,
            restSeconds: _restSeconds,
            weightKg: effectiveUserWeightKg,
            activeMet: activity.metValue > 0 ? activity.metValue : 6.0,
          );
          workoutDurationMinutes =
              WorkoutCalculator.calculateStrengthTotalDurationMinutes(
            sets: _sets,
            reps: _reps,
            restSeconds: _restSeconds,
          );
          break;

        case ExerciseMode.rounds:
          if (_isJumpRope) {
            totalCaloriesBurned =
                WorkoutCalculator.calculateJumpRopeCaloriesBurned(
              skips: _skipsCount,
              weightKg: effectiveUserWeightKg,
            );
            workoutDurationMinutes =
                WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);
          } else {
            totalCaloriesBurned =
                WorkoutCalculator.calculateRoundsCaloriesBurned(
              rounds: _roundsCount,
              roundDurationMinutes: _roundDurationMinutes,
              intensity: _sportsIntensity,
              weightKg: effectiveUserWeightKg,
            );
            workoutDurationMinutes = _roundsCount * _roundDurationMinutes;
          }
          break;
      }
    }

    final fatBurnedGrams =
        BiometricCalculator.calculateFatBurnedGrams(totalCaloriesBurned);
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    final burnColor =
        isDark ? const Color(0xFFFF5A5F) : const Color(0xFFE11D48);
    final durationColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final fatBurnColor =
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + bottomInset + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Un-crushed Header: Title + Edit button on top row, Category badge on second line
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    activity.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                  ),
                  tooltip: 'Edit Exercise',
                  onPressed: () => _openEditExerciseSheet(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _iconForCategory(activity.category),
                      size: 14,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      activity.category,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ─── LIVE BURN PREVIEW BANNER (Liquid Glass Card) ───
            GlassCard(
              padding: const EdgeInsets.all(16),
              borderRadius: BorderRadius.circular(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          color: burnColor,
                          size: 26,
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${totalCaloriesBurned.toStringAsFixed(0)} kcal',
                            style: TextStyle(
                              color: burnColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'Calories Burned',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          color: durationColor,
                          size: 26,
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${workoutDurationMinutes.toStringAsFixed(1)} min',
                            style: TextStyle(
                              color: durationColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'Total Duration',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 44,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Icon(
                          Icons.water_drop_outlined,
                          color: fatBurnColor,
                          size: 26,
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${fatBurnedGrams.toStringAsFixed(1)} g',
                            style: TextStyle(
                              color: fatBurnColor,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'Est. Fat Burn',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ─── COMPACT BODYWEIGHT PILL (Only for Bodyweight Calisthenics/Gym) ───
            if (showBodyweightPill) ...[
              _buildBodyweightStatusRow(
                theme: theme,
                colorScheme: colorScheme,
                profileWeightKg: profileWeightKg,
              ),
              const SizedBox(height: 16),
            ],

            // ─── STRICT FORM RENDERING BY LOCKED MODE ───
            if (_isYogaOrMobility)
              _buildYogaMobilityForm(theme, colorScheme)
            else if (_mode == ExerciseMode.distance)
              _buildDistanceForm(theme, colorScheme, activity)
            else if (_mode == ExerciseMode.strength)
              _buildStrengthForm(theme, colorScheme, isBodyweight: isBodyweight)
            else
              _buildRoundsForm(theme, colorScheme),

            const SizedBox(height: 20),

            // ─── LOG WORKOUT ACTION BUTTON ───
            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: Text(
                'Log Workout (${totalCaloriesBurned.toStringAsFixed(0)} kcal)',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () async {
                final loggedWeightKg =
                    !_isYogaOrMobility && _mode == ExerciseMode.strength
                        ? (isBodyweight
                            ? double.parse(profileWeightKg.toStringAsFixed(1))
                            : _weightLiftedKg)
                        : null;

                await ref.read(dailyLogProvider.notifier).addActivityLog(
                      itemId: activity.id,
                      name: activity.name,
                      durationMinutes: workoutDurationMinutes,
                      caloriesBurned: totalCaloriesBurned,
                      exerciseMode: _mode.name,
                      distanceKm: !_isYogaOrMobility &&
                              _mode == ExerciseMode.distance
                          ? _distanceKm
                          : null,
                      setsCount: !_isYogaOrMobility &&
                              _mode == ExerciseMode.strength
                          ? _sets
                          : null,
                      repsCount: !_isYogaOrMobility &&
                              _mode == ExerciseMode.strength
                          ? _reps
                          : null,
                      weightLiftedKg: loggedWeightKg,
                      roundsCount: !_isYogaOrMobility &&
                              _mode == ExerciseMode.rounds &&
                              !_isJumpRope
                          ? _roundsCount
                          : null,
                      skipsCount: !_isYogaOrMobility &&
                              _mode == ExerciseMode.rounds &&
                              _isJumpRope
                          ? _skipsCount
                          : null,
                    );

                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Logged ${activity.name} (${totalCaloriesBurned.toStringAsFixed(0)} kcal burned)',
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBodyweightStatusRow({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required double profileWeightKg,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return CustomPaint(
      foregroundPainter: SpecularRimPainter(
        borderRadius: BorderRadius.circular(12),
        isDark: isDark,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.monitor_weight_outlined,
              size: 16,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Bodyweight • ${profileWeightKg.toStringAsFixed(1)} kg (From Profile)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── YOGA & MOBILITY MODE BUILDER ───
  Widget _buildYogaMobilityForm(ThemeData theme, ColorScheme colorScheme) {
    final presets = <MapEntry<String, double>>[
      const MapEntry('Gentle (2.5)', 2.5),
      const MapEntry('Flow (3.3)', 3.3),
      const MapEntry('Power (4.0)', 4.0),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Flow Intensity:',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (int i = 0; i < presets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _GlassHighlightCard(
                  label: presets[i].key,
                  isSelected: (_yogaMet - presets[i].value).abs() < 0.1,
                  onTap: () => setState(() => _yogaMet = presets[i].value),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Session Duration:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            Text(
              '$_yogaDurationMinutes mins',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _yogaDurationMinutes.toDouble().clamp(5.0, 120.0),
          min: 5,
          max: 120,
          divisions: 23,
          label: '$_yogaDurationMinutes mins',
          onChanged: (val) {
            setState(() => _yogaDurationMinutes = val.round());
          },
        ),
        Row(
          children: [
            for (int i = 0; i < const [15, 30, 45, 60].length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _GlassHighlightCard(
                  label: '${const [15, 30, 45, 60][i]}m',
                  isSelected:
                      _yogaDurationMinutes == const [15, 30, 45, 60][i],
                  onTap: () => setState(
                    () => _yogaDurationMinutes = const [15, 30, 45, 60][i],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ─── MODE 1 BUILDER: DISTANCE ───
  Widget _buildDistanceForm(
    ThemeData theme,
    ColorScheme colorScheme,
    Activity activity,
  ) {
    final speed = WorkoutCalculator.calculateSpeedKmh(
      distanceKm: _distanceKm,
      durationMinutes: _distanceDurationMinutes.toDouble(),
    );
    final pace = WorkoutCalculator.calculatePaceMinPerKm(
      distanceKm: _distanceKm,
      durationMinutes: _distanceDurationMinutes.toDouble(),
    );
    final isDark = theme.brightness == Brightness.dark;

    const distancePresets = [1.0, 3.0, 5.0, 10.0];
    const durationPresets = [15, 30, 45, 60];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Strictly 2 equal-width Expanded glass pills (Speed and Pace)
        Row(
          children: [
            Expanded(
              child: CustomPaint(
                foregroundPainter: SpecularRimPainter(
                  borderRadius: BorderRadius.circular(12),
                  isDark: isDark,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.speed, size: 16, color: colorScheme.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Speed: ${speed.toStringAsFixed(1)} km/h',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomPaint(
                foregroundPainter: SpecularRimPainter(
                  borderRadius: BorderRadius.circular(12),
                  isDark: isDark,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.av_timer,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Pace: ${pace.toStringAsFixed(1)} min/km',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Distance Stepper / Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Distance:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '${_distanceKm.toStringAsFixed(2)} km',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _distanceKm.clamp(0.5, 30.0),
          min: 0.5,
          max: 30.0,
          divisions: 59,
          label: '${_distanceKm.toStringAsFixed(1)} km',
          onChanged: (val) {
            setState(() => _distanceKm = double.parse(val.toStringAsFixed(2)));
          },
        ),

        // Quick Distance chips (4-column Expanded Row with 8px spacing)
        Row(
          children: [
            for (int i = 0; i < distancePresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _GlassHighlightCard(
                  label: '${distancePresets[i].toInt()} km',
                  isSelected: (_distanceKm - distancePresets[i]).abs() < 0.1,
                  onTap: () => setState(() => _distanceKm = distancePresets[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        // Duration Stepper / Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Duration:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            Text(
              '$_distanceDurationMinutes minutes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: _distanceDurationMinutes.toDouble(),
          min: 5,
          max: 180,
          divisions: 175,
          label: '$_distanceDurationMinutes mins',
          onChanged: (val) {
            setState(() => _distanceDurationMinutes = val.round());
          },
        ),
        // Quick Duration chips (4-column Expanded Row with 8px spacing: 15m, 30m, 45m, 60m)
        Row(
          children: [
            for (int i = 0; i < durationPresets.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _GlassHighlightCard(
                  label: '${durationPresets[i]}m',
                  isSelected: _distanceDurationMinutes == durationPresets[i],
                  onTap: () => setState(
                    () => _distanceDurationMinutes = durationPresets[i],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ─── MODE 2 BUILDER: STRENGTH ───
  Widget _buildStrengthForm(
    ThemeData theme,
    ColorScheme colorScheme, {
    required bool isBodyweight,
  }) {
    final activeMinutes = WorkoutCalculator.calculateStrengthActiveTimeMinutes(
      sets: _sets,
      reps: _reps,
    );
    final restMinutes = WorkoutCalculator.calculateStrengthRestTimeMinutes(
      sets: _sets,
      restSeconds: _restSeconds,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Active vs Rest Time
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.flash_on, size: 16),
              label: Text('Active: ${activeMinutes.toStringAsFixed(1)} min'),
            ),
            Chip(
              avatar: const Icon(Icons.airline_seat_recline_normal, size: 16),
              label: Text('Rest: ${restMinutes.toStringAsFixed(1)} min'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Sets and Reps Counter
        Row(
          children: [
            Expanded(
              child: _NumericCounter(
                label: 'Sets',
                value: _sets,
                min: 1,
                max: 20,
                onChanged: (v) => setState(() => _sets = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumericCounter(
                label: 'Reps / Set',
                value: _reps,
                min: 1,
                max: 100,
                onChanged: (v) => setState(() => _reps = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // External Weight Stepper (only for external-weight exercises)
        if (!isBodyweight) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'External Weight (kg):',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${_weightLiftedKg.toStringAsFixed(1)} kg',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _weightLiftedKg.clamp(0.0, 150.0),
            min: 0,
            max: 150,
            divisions: 30,
            label: '${_weightLiftedKg.toStringAsFixed(0)} kg',
            onChanged: (val) {
              setState(() => _weightLiftedKg = val.roundToDouble());
            },
          ),
        ],

        // Rest Time Interval Selection
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Rest Between Sets:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${_restSeconds}s',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [30, 45, 60, 90, 120].map((s) {
            final isSelected = _restSeconds == s;
            return ChoiceChip(
              showCheckmark: false,
              label: Text('${s}s'),
              selected: isSelected,
              onSelected: (sel) {
                if (sel) setState(() => _restSeconds = s);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── MODE 3 BUILDER: ROUNDS ───
  Widget _buildRoundsForm(ThemeData theme, ColorScheme colorScheme) {
    if (_isJumpRope) {
      final estMinutes =
          WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Skips Count:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              Text(
                '$_skipsCount skips (~$estMinutes min)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _skipsCount.toDouble().clamp(100.0, 3000.0),
            min: 100,
            max: 3000,
            divisions: 29,
            label: '$_skipsCount skips',
            onChanged: (val) {
              setState(() => _skipsCount = val.round());
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [300, 500, 1000, 1500].map((skips) {
              final isSelected = _skipsCount == skips;
              return ChoiceChip(
                showCheckmark: false,
                label: Text('$skips'),
                selected: isSelected,
                onSelected: (sel) {
                  if (sel) setState(() => _skipsCount = skips);
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Intensity selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Intensity:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LiquidGlassSegmentedControl<String>(
                selectedValue: _sportsIntensity,
                segments: const [
                  GlassSegment(value: 'casual', label: 'Casual (4.5)'),
                  GlassSegment(
                    value: 'competitive',
                    label: 'Match (7.0)',
                  ),
                ],
                onValueChanged: (val) {
                  setState(() => _sportsIntensity = val);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Rounds and Round Duration Counters
        Row(
          children: [
            Expanded(
              child: _NumericCounter(
                label: 'Rounds / Sets',
                value: _roundsCount,
                min: 1,
                max: 15,
                onChanged: (v) => setState(() => _roundsCount = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumericCounter(
                label: 'Mins / Round',
                value: _roundDurationMinutes.round(),
                min: 1,
                max: 60,
                onChanged: (v) =>
                    setState(() => _roundDurationMinutes = v.toDouble()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NumericCounter extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _NumericCounter({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove, size: 18),
                onPressed: value > min ? () => onChanged(value - 1) : null,
              ),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 18),
                onPressed: value < max ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Comprehensive "Edit Exercise" Bottom Sheet
// ─────────────────────────────────────────────────

class _EditExerciseSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final ExerciseMode currentMode;
  final List<String> availableCategories;

  const _EditExerciseSheet({
    required this.activity,
    required this.currentMode,
    required this.availableCategories,
  });

  @override
  ConsumerState<_EditExerciseSheet> createState() => _EditExerciseSheetState();
}

class _EditExerciseSheetState extends ConsumerState<_EditExerciseSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _customCategoryController;
  late TextEditingController _metController;

  late String _category;
  bool _isCustomCategory = false;
  late ExerciseMode _trackingMode;
  late bool _isBodyweight;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.activity.name);
    _customCategoryController = TextEditingController();
    _metController = TextEditingController(
      text: widget.activity.metValue.toStringAsFixed(1),
    );
    _category = widget.activity.category;
    _trackingMode = widget.currentMode;
    _isBodyweight = widget.activity.isBodyweight;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customCategoryController.dispose();
    _metController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    final categories = <String>{
      ...DatabaseHelper.builtInWorkoutCategories,
      ...widget.availableCategories,
      if (_category.trim().isNotEmpty) _category.trim(),
    }.toList(growable: false);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + bottomInset + 16,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.edit, color: colorScheme.primary, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Edit Exercise',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1. Exercise Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Exercise Name',
                  prefixIcon: Icon(Icons.fitness_center_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter an exercise name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // 2. Category (existing categories + "+ Custom Category" input)
              Text(
                'Category',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...categories.map((cat) {
                    final isSelected = !_isCustomCategory &&
                        _category.toLowerCase() == cat.toLowerCase();
                    return ChoiceChip(
                      showCheckmark: false,
                      avatar: Icon(_iconForCategory(cat), size: 16),
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _isCustomCategory = false;
                          _category = cat;
                        });
                      },
                    );
                  }),
                  ActionChip(
                    label: Text(
                      '+ Custom Category',
                      style: TextStyle(
                        fontWeight: _isCustomCategory
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: _isCustomCategory
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    backgroundColor: _isCustomCategory
                        ? colorScheme.primary.withValues(alpha: 0.18)
                        : null,
                    onPressed: () {
                      setState(() {
                        _isCustomCategory = true;
                      });
                    },
                  ),
                ],
              ),
              if (_isCustomCategory) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customCategoryController,
                  decoration: const InputDecoration(
                    labelText: 'Custom Category Name',
                    hintText: 'e.g. Yoga, Swimming, Martial Arts, Pilates',
                  ),
                  validator: (v) {
                    if (!_isCustomCategory) return null;
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter a custom category';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),

              // 3. Tracking Mode
              Text(
                'Tracking Mode',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    showCheckmark: false,
                    label: const Text('Strength & Reps'),
                    selected: _trackingMode == ExerciseMode.strength,
                    onSelected: (_) =>
                        setState(() => _trackingMode = ExerciseMode.strength),
                  ),
                  ChoiceChip(
                    showCheckmark: false,
                    label: const Text('Distance & Pace'),
                    selected: _trackingMode == ExerciseMode.distance,
                    onSelected: (_) =>
                        setState(() => _trackingMode = ExerciseMode.distance),
                  ),
                  ChoiceChip(
                    showCheckmark: false,
                    label: const Text('Rounds & Count'),
                    selected: _trackingMode == ExerciseMode.rounds,
                    onSelected: (_) =>
                        setState(() => _trackingMode = ExerciseMode.rounds),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4. Weight Type
              Text(
                'Weight Type',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _GlassHighlightCard(
                      label: 'Bodyweight (Inherit Profile)',
                      icon: Icons.accessibility_new_rounded,
                      isSelected: _isBodyweight,
                      onTap: () => setState(() => _isBodyweight = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _GlassHighlightCard(
                      label: 'External Weight (kg)',
                      icon: Icons.fitness_center_rounded,
                      isSelected: !_isBodyweight,
                      onTap: () => setState(() => _isBodyweight = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 5. Base MET Value
              TextFormField(
                controller: _metController,
                decoration: const InputDecoration(
                  labelText: 'Base MET Value',
                  prefixIcon: Icon(Icons.bolt_outlined),
                  suffixText: 'METs',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed <= 0 || parsed > 25) {
                    return 'Enter 1.0 - 25.0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Light (3.0)'),
                    onPressed: () =>
                        setState(() => _metController.text = '3.0'),
                  ),
                  ActionChip(
                    label: const Text('Moderate (5.0)'),
                    onPressed: () =>
                        setState(() => _metController.text = '5.0'),
                  ),
                  ActionChip(
                    label: const Text('Vigorous (8.0)'),
                    onPressed: () =>
                        setState(() => _metController.text = '8.0'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              FilledButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save Changes'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final finalCategory = _isCustomCategory
                      ? _customCategoryController.text.trim()
                      : _category.trim();
                  final parsedMet =
                      double.tryParse(_metController.text.trim()) ??
                          widget.activity.metValue;

                  final updated = widget.activity.copyWith(
                    name: _nameController.text.trim(),
                    category: finalCategory,
                    defaultMode: _trackingMode.name,
                    isBodyweight: _isBodyweight,
                    metValue: parsedMet,
                  );

                  await DatabaseHelper.instance.updateActivity(updated);
                  ref.invalidate(activityProvider);
                  ref.invalidate(activityCategoriesProvider);

                  if (context.mounted) {
                    Navigator.of(context).pop(updated);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Today's Routine Checklist Sheet (Stops Spam & Records Routine)
// ─────────────────────────────────────────────────

class _ProgramRoutineChecklistSheet extends ConsumerStatefulWidget {
  final WorkoutProgramDay routine;
  const _ProgramRoutineChecklistSheet({required this.routine});

  @override
  ConsumerState<_ProgramRoutineChecklistSheet> createState() =>
      _ProgramRoutineChecklistSheetState();
}

class _ProgramRoutineChecklistSheetState
    extends ConsumerState<_ProgramRoutineChecklistSheet> {
  late List<bool> _checked;
  bool _showEmptySelectionPrompt = false;
  bool _isGentlePace = false;

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(widget.routine.exercises.length, false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final programState = ref.watch(workoutProgramProvider);
    final routine = widget.routine;
    final isCompletedToday = programState.isCompletedToday;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom + 16;

    if (isCompletedToday) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 48),
              const SizedBox(height: 12),
              const Text(
                "Today's Routine Already Completed!",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Only 1 program day can be completed per calendar date. Progression unlocks tomorrow.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.of(context).pop();
                        await ref
                            .read(workoutProgramProvider.notifier)
                            .undoToday();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text("Reset today's program routine status"),
                            ),
                          );
                        }
                      },
                      child: const Text('Reset / Undo Today'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (routine.isRestDay) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'DAY ${routine.dayNumber}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Day ${routine.dayNumber} • Scheduled Recovery & Mobility (0 kcal)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                routine.tips,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.self_improvement_rounded, size: 18),
                label: const Text('✓ Check In Rest Day'),
                onPressed: () async {
                  await ref
                      .read(workoutProgramProvider.notifier)
                      .checkInScheduledRestDay();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Checked in Day ${routine.dayNumber} Scheduled Rest Day (0 kcal)!',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
    }

    final displayExercises = _isGentlePace
        ? routine.exercises.map((e) => e.scaleVolume(0.75)).toList()
        : routine.exercises;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + bottomPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'DAY ${routine.dayNumber} ROUTINE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    routine.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ProgramChecklistPacePill(
                    label: 'Pace: Standard (PAL)',
                    isSelected: !_isGentlePace,
                    isDark: isDark,
                    accent: colorScheme.primary,
                    onTap: () => setState(() => _isGentlePace = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ProgramChecklistPacePill(
                    label: 'Gentle (-25%)',
                    isSelected: _isGentlePace,
                    isDark: isDark,
                    accent: colorScheme.primary,
                    onTap: () => setState(() => _isGentlePace = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Check off exercises and tap Complete to record your routine:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: displayExercises.length,
                itemBuilder: (context, idx) {
                  final ex = displayExercises[idx];
                  final isChecked = _checked[idx];
                  return CheckboxListTile(
                    value: isChecked,
                    contentPadding: EdgeInsets.zero,
                    fillColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0xFFFF7E33);
                      }
                      return isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.09);
                    }),
                    checkColor: Colors.white,
                    side: WidgetStateBorderSide.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return BorderSide.none;
                      }
                      return isDark
                          ? BorderSide(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 1.0,
                            )
                          : BorderSide(
                              color: Colors.black.withValues(alpha: 0.22),
                              width: 1.0,
                            );
                    }),
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    title: Text(
                      ex.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isChecked
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                        decoration: isChecked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    subtitle: Text(
                      '${ex.summaryLabel} • ~${ex.estimatedCalories.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _checked[idx] = val ?? false;
                        if (_checked[idx]) {
                          _showEmptySelectionPrompt = false;
                        }
                      });
                    },
                  );
                },
              ),
            ),
            if (_showEmptySelectionPrompt) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF47B38).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Color(0xFFF47B38),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Please check at least one completed exercise first.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFF47B38),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text("Complete Today's Routine"),
              onPressed: () async {
                final selected = <ProgramExercise>[];
                for (int i = 0; i < displayExercises.length; i++) {
                  if (_checked[i]) {
                    selected.add(displayExercises[i]);
                  }
                }
                if (selected.isEmpty) {
                  setState(() => _showEmptySelectionPrompt = true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please check at least one completed exercise first.',
                      ),
                    ),
                  );
                  return;
                }
                final success = await ref
                    .read(workoutProgramProvider.notifier)
                    .logAndCompleteRoutine(exercises: selected);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Day ${routine.dayNumber} routine logged! Locked until tomorrow.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              icon: const Icon(Icons.self_improvement_rounded, size: 16),
              label: const Text('Take a Rest Day Today'),
              onPressed: () async {
                final ok = await ref
                    .read(workoutProgramProvider.notifier)
                    .takeRestDayToday();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  if (ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Day ${routine.dayNumber} paused for recovery (0 kcal) — ready tomorrow!',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgramChecklistPacePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  const _ProgramChecklistPacePill({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: CustomPaint(
          foregroundPainter: SpecularRimPainter(
            borderRadius: BorderRadius.circular(12),
            isDark: isDark,
            strokeWidth: isSelected ? 1.2 : 0.9,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? accent.withValues(alpha: 0.16)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.05)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? accent
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
