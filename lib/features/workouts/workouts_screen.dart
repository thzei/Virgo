/// Role in Architecture: Presentation UI — Workouts & 30-Day Program Screen
///
/// What it does: Combines the active 30-Day Program hero card with a Meal-Picker-
/// symmetrical Activity Library featuring `+ Custom` in the AppBar, non-scrolling
/// Recommended / Recent / All toggle, and a unified category Filter bottom sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/database/database_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/glass_segmented_control.dart';
import '../../core/widgets/matte_frosted_app_bar.dart';
import '../../core/widgets/matte_press_scale.dart';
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

enum _WorkoutQuickTab { recommended, recent, all }

/// Main Workouts tab hosting the 30-Day Program and Exercise Library.
///
/// Watches [userProfileProvider], [workoutProgramProvider], and
/// [recentActivitiesProvider] in `build()` so changes stay synced.
class LogActivityScreen extends ConsumerStatefulWidget {
  const LogActivityScreen({super.key});

  @override
  ConsumerState<LogActivityScreen> createState() => _LogActivityScreenState();
}

class _LogActivityScreenState extends ConsumerState<LogActivityScreen> {
  final _searchController = TextEditingController();
  _WorkoutQuickTab _quickTab = _WorkoutQuickTab.recommended;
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
        _categories = distinctCategories
            .map(formatWorkoutCategoryLabel)
            .toList(growable: false);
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

  List<Activity> _computeDisplayedActivities(
    List<Activity> recentActivities,
    FitnessGoal goal,
  ) {
    if (_quickTab == _WorkoutQuickTab.recent) {
      final query = _searchController.text.trim().toLowerCase();
      return recentActivities.where((a) {
        final matchesCategory = _selectedCategory == 'all' ||
            a.category.toLowerCase() == _selectedCategory.toLowerCase();
        final matchesQuery =
            query.isEmpty || a.name.toLowerCase().contains(query);
        return matchesCategory && matchesQuery;
      }).toList(growable: false);
    }

    if (_quickTab == _WorkoutQuickTab.recommended) {
      final targetFocus = _targetFocusForGoal(goal);
      final rec = _allActivities
          .where((a) => a.targetFocus == targetFocus)
          .toList(growable: false);
      return rec.isNotEmpty ? rec : _allActivities;
    }

    return _allActivities;
  }

  void _openChecklistModal(BuildContext context, WorkoutProgramDay? routine) {
    if (routine == null) return;
    showProgramRoutineChecklistSheet(context, routine);
  }

  void _onActivitySelected(Activity activity, double userWeightKg) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ExerciseLogSheet(
        activity: activity,
        userWeightKg: userWeightKg,
        availableCategories: _categories,
        onActivityUpdated: (_) => _loadActivities(),
      ),
    );
  }

  void _openCategoryFilterSheet() {
    var draftCategory = _selectedCategory;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final isDark = theme.brightness == Brightness.dark;
            final primary = AppColors.primary(isDark);

            return MatteFrostedSheet(
              maxHeightFraction: 0.72,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Filter Workouts',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Activity Categories',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _WorkoutFilterPill(
                          label: 'All',
                          icon: Icons.grid_view_rounded,
                          isSelected: draftCategory.toLowerCase() == 'all',
                          isDark: isDark,
                          primary: primary,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheetState(() => draftCategory = 'all');
                          },
                        ),
                        for (final cat in _categories)
                          _WorkoutFilterPill(
                            label: cat,
                            icon: iconForWorkoutCategory(cat),
                            isSelected: draftCategory.toLowerCase() ==
                                cat.toLowerCase(),
                            isDark: isDark,
                            primary: primary,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setSheetState(() => draftCategory = cat);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedCategory = 'all');
                              _loadActivities();
                              Navigator.of(sheetCtx).pop();
                            },
                            child: const Text('Clear'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedCategory = draftCategory;
                                if (draftCategory != 'all' &&
                                    _quickTab == _WorkoutQuickTab.recommended) {
                                  _quickTab = _WorkoutQuickTab.all;
                                }
                              });
                              _loadActivities();
                              Navigator.of(sheetCtx).pop();
                            },
                            child: const Text('Apply'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final profile = ref.watch(userProfileProvider).value;
    final userWeight = profile?.weightKg ?? 70.0;
    final userGoal = profile?.goal ?? FitnessGoal.maintenance;
    final programState = ref.watch(workoutProgramProvider);
    final recentActivities =
        ref.watch(recentActivitiesProvider).value ?? const <Activity>[];
    final displayedActivities =
        _computeDisplayedActivities(recentActivities, userGoal);
    final activeFilterCount =
        _selectedCategory.toLowerCase() == 'all' ? 0 : 1;

    return AmbientGlassBackground.wrapIfNeeded(
      context,
      child: MatteScrollHost(
        builder: (context, isScrolled) => Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: MatteFrostedAppBar(
            isScrolled: isScrolled,
            title: const Text('Log Exercise'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: MattePressScale(
                  child: FilledButton.tonalIcon(
                    onPressed: () => showCustomActivitySheet(
                      context: context,
                      ref: ref,
                      availableCategories: _categories,
                      userWeightKg: userWeight,
                      isMounted: () => mounted,
                      onSaved: _loadActivities,
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text(
                      'Custom',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: primary.withValues(alpha: 0.14),
                      foregroundColor: primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Builder(
            builder: (bodyContext) {
              final topInset = MediaQuery.paddingOf(bodyContext).top + 12.0;
              return RefreshIndicator(
                onRefresh: _loadActivities,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, topInset, 16, 112),
                  children: [
                    // 1. Active 30-Day Program Banner
                    MatteEntrance(
                      index: 0,
                      child: ActiveProgramBanner(
                        programState: programState,
                        userGoal: userGoal,
                        onOpenCalendar: () =>
                            showThirtyDayScheduleSheet(context, userGoal, ref),
                        onLogRoutine: () => _openChecklistModal(
                          context,
                          programState.todayRoutine,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // 2. Browse Activity Library Header (Symmetrical with Meals)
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
                          '${displayedActivities.length} exercises',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFeatures: AppColors.tabularFigures,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Search + Filter Icon Button Row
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
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            onChanged: (val) {
                              if (val.trim().isNotEmpty &&
                                  _quickTab == _WorkoutQuickTab.recommended) {
                                setState(() => _quickTab = _WorkoutQuickTab.all);
                              }
                              _loadActivities();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        MattePressScale(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: Material(
                                  color: activeFilterCount > 0
                                      ? primary.withValues(alpha: 0.14)
                                      : AppColors.well(isDark),
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: _openCategoryFilterSheet,
                                    child: Tooltip(
                                      message: 'Filter Workouts',
                                      child: Icon(
                                        Icons.tune_rounded,
                                        size: 20,
                                        color: activeFilterCount > 0
                                            ? primary
                                            : colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (activeFilterCount > 0)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$activeFilterCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        fontFeatures: AppColors.tabularFigures,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Non-Scrolling Quick Toggle (Recommended | Recent | All)
                    LiquidGlassSegmentedControl<_WorkoutQuickTab>(
                      height: 44,
                      selectedValue: _quickTab,
                      segments: const [
                        GlassSegment(
                          value: _WorkoutQuickTab.recommended,
                          label: 'Recommended',
                        ),
                        GlassSegment(
                          value: _WorkoutQuickTab.recent,
                          label: 'Recent',
                        ),
                        GlassSegment(
                          value: _WorkoutQuickTab.all,
                          label: 'All',
                        ),
                      ],
                      onValueChanged: (tab) => setState(() => _quickTab = tab),
                    ),
                    const SizedBox(height: 12),

                    // Activity List (Grouped Layer-1 Hairline List)
                    if (_isLoading && _quickTab != _WorkoutQuickTab.recent)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (displayedActivities.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 44,
                                color: colorScheme.outline,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _quickTab == _WorkoutQuickTab.recent
                                    ? 'No recent workouts yet'
                                    : 'No activities found',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _quickTab == _WorkoutQuickTab.recent
                                    ? 'Workouts you log will appear here for quick re-entry.'
                                    : 'Try adjusting your search or filter settings.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GlassCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0;
                                i < displayedActivities.length;
                                i++) ...[
                              ActivityTile(
                                activity: displayedActivities[i],
                                userWeightKg: userWeight,
                                isRecommended:
                                    _quickTab == _WorkoutQuickTab.recommended,
                                isGrouped: true,
                                onTap: () => _onActivitySelected(
                                  displayedActivities[i],
                                  userWeight,
                                ),
                              ),
                              if (i < displayedActivities.length - 1)
                                const HairlineDivider(indent: 16, endIndent: 16),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WorkoutFilterPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isDark;
  final Color primary;
  final VoidCallback onTap;

  const _WorkoutFilterPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isDark,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final textColor =
        isSelected ? primary : Theme.of(context).colorScheme.onSurface;

    return MattePressScale(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : AppColors.well(isDark),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.42)
                    : AppColors.hairline(isDark),
                width: 0.75,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: textColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: textColor,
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
