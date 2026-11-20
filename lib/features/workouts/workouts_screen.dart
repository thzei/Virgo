/// Role in Architecture: Presentation UI — Workouts & 30-Day Program Screen
///
/// What it does: Combines the active 30-Day Program hero card with the
/// searchable, category-filterable SQLite activity library and logging sheets.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../settings/models/user_profile.dart';
import '../settings/providers/user_profile_provider.dart';
import 'models/activity.dart';
import 'models/workout_program.dart';
import 'providers/activity_provider.dart';
import 'providers/program_provider.dart';
import 'widgets/active_program_banner.dart';
import 'widgets/custom_activity_sheet.dart';
import 'widgets/exercise_log_sheet.dart';
import 'widgets/program_schedule_sheet.dart';
import 'widgets/routine_checklist_sheet.dart';
import 'widgets/workout_ui_helpers.dart';

export 'widgets/program_schedule_sheet.dart' show showThirtyDayScheduleSheet;
export 'widgets/routine_checklist_sheet.dart'
    show showProgramRoutineChecklistSheet;

/// Idiomatic alias for [LogActivityScreen].
typedef WorkoutsScreen = LogActivityScreen;

/// Main Workouts tab hosting the 30-Day Program and Exercise Library.
///
/// Watches [userProfileProvider] and [workoutProgramProvider] in `build()` so
/// changes to the user's PAL or goal immediately refresh the program card.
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
      distinctCategories = await ref.read(activityCategoriesProvider.future);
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

  void _onActivitySelected(Activity activity, double userWeightKg) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ExerciseLogSheet(
        activity: activity,
        userWeightKg: userWeightKg,
        availableCategories: _categories,
        onActivityUpdated: (_) => _loadActivities(),
      ),
    );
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
        onRefresh: _loadActivities,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 105),
          children: [
            // 1. Active 30-Day Program Banner
            ActiveProgramBanner(
              programState: programState,
              userGoal: userGoal,
              onOpenCalendar: () =>
                  showThirtyDayScheduleSheet(context, userGoal, ref),
              onLogRoutine: () =>
                  _openChecklistModal(context, programState.todayRoutine),
            ),
            const SizedBox(height: 24),

            // 2. Browse Activity Library Header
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

            // Category Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  CategoryFilterChip(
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
                    CategoryFilterChip(
                      label: cat,
                      icon: iconForWorkoutCategory(cat),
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
                  onPressed: () => showCustomActivitySheet(
                    context: context,
                    ref: ref,
                    availableCategories: _categories,
                    userWeightKg: userWeight,
                    isMounted: () => mounted,
                    onSaved: _loadActivities,
                  ),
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
                  (act) => ActivityTile(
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
                  (act) => ActivityTile(
                    activity: act,
                    userWeightKg: userWeight,
                    isRecommended: false,
                    onTap: () => _onActivitySelected(act, userWeight),
                  ),
                ),
              ] else ...[
                ..._allActivities.map(
                  (act) => ActivityTile(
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
