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
    final query = _searchController.text.trim();
    List<Activity> results;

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

    if (mounted) {
      setState(() {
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _ProgramRoutineChecklistSheet(routine: routine),
    );
  }

  Future<void> _openCustomActivityDialog(double userWeightKg) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final durationController = TextEditingController(text: '30');
    final caloriesController = TextEditingController();

    String category = 'Sports';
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

            double met = 5.0;
            if (intensity == 'Light') met = 3.0;
            if (intensity == 'Vigorous') met = 8.0;

            final duration =
                double.tryParse(durationController.text.trim()) ?? 30.0;
            final autoKcal = (met * 3.5 * userWeightKg / 200.0) * duration;

            return Padding(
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
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF242938)
                        : const Color(0xFFE2E8F0),
                    width: 1.0,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                                  style: theme.textTheme.titleMedium?.copyWith(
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
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter a name'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Gym', child: Text('Gym')),
                            DropdownMenuItem(
                              value: 'Calisthenics',
                              child: Text('Calisthenics'),
                            ),
                            DropdownMenuItem(
                              value: 'Cardio',
                              child: Text('Cardio'),
                            ),
                            DropdownMenuItem(
                              value: 'Sports',
                              child: Text('Sports'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => category = v);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: durationController,
                          decoration: const InputDecoration(
                            labelText: 'Duration (minutes) *',
                            border: OutlineInputBorder(),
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
                              color: colorScheme.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_fire_department,
                                  size: 18,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Estimated Burn: ~${autoKcal.toStringAsFixed(0)} kcal',
                                  style: TextStyle(
                                    color: colorScheme.primary,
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
                              border: OutlineInputBorder(),
                              suffixText: 'kcal',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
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
                                  if (!formKey.currentState!.validate()) return;
                                  final name = nameController.text.trim();
                                  final durationVal = double.parse(
                                    durationController.text.trim(),
                                  );
                                  final burned = isManualCalories
                                      ? double.parse(
                                          caloriesController.text.trim(),
                                        )
                                      : autoKcal;

                                  if (saveToLibrary) {
                                    await DatabaseHelper.instance.insertActivity(
                                      Activity(
                                        name: name,
                                        category: category,
                                        metValue: met,
                                        targetFocus: 'balanced',
                                        defaultMode: 'rounds',
                                      ),
                                    );
                                  }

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
                                    _loadActivities();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Logged "$name" (~${burned.toStringAsFixed(0)} kcal)',
                                        ),
                                      ),
                                    );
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
      ),
    );
  }

  void _open30DayCalendarSheet(BuildContext context, FitnessGoal userGoal) {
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
            _showDayDetailSheet(context, day, isCurrent, isCompleted);
          },
        );
      },
    );
  }

  void _showDayDetailSheet(
    BuildContext context,
    WorkoutProgramDay day,
    bool isCurrentDay,
    bool isCompleted,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                day.title,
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
                  'Rest Day: Focus on hydration, mobility, and muscle recovery.',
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
                            style: const TextStyle(fontWeight: FontWeight.w600),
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
              Row(
                children: [
                  if (!isCurrentDay)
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
                  if (!isCurrentDay) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (isCompleted) {
                          ref
                              .read(workoutProgramProvider.notifier)
                              .uncompleteDay(day.dayNumber);
                        } else {
                          ref
                              .read(workoutProgramProvider.notifier)
                              .completeDay(day.dayNumber);
                        }
                        Navigator.of(ctx).pop();
                      },
                      child: Text(
                        isCompleted ? 'Mark Incomplete' : 'Mark Completed',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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

            // Category Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryFilterChip(
                    label: 'All',
                    isSelected: _selectedCategory == 'all',
                    onSelected: () {
                      setState(() => _selectedCategory = 'all');
                      _loadActivities();
                    },
                  ),
                  const SizedBox(width: 8),
                  _CategoryFilterChip(
                    label: '🏋️ Gym',
                    isSelected: _selectedCategory == 'gym',
                    onSelected: () {
                      setState(() => _selectedCategory = 'gym');
                      _loadActivities();
                    },
                  ),
                  const SizedBox(width: 8),
                  _CategoryFilterChip(
                    label: '🤸 Calisthenics',
                    isSelected: _selectedCategory == 'calisthenics',
                    onSelected: () {
                      setState(() => _selectedCategory = 'calisthenics');
                      _loadActivities();
                    },
                  ),
                  const SizedBox(width: 8),
                  _CategoryFilterChip(
                    label: '🏃 Cardio',
                    isSelected: _selectedCategory == 'cardio',
                    onSelected: () {
                      setState(() => _selectedCategory = 'cardio');
                      _loadActivities();
                    },
                  ),
                  const SizedBox(width: 8),
                  _CategoryFilterChip(
                    label: '🏸 Sports',
                    isSelected: _selectedCategory == 'sports',
                    onSelected: () {
                      setState(() => _selectedCategory = 'sports');
                      _loadActivities();
                    },
                  ),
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
                      hintText: 'Search workouts (Walking, Gym)...',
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
                        borderRadius: BorderRadius.circular(12),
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
                      Icons.stars,
                      color: Colors.amber.shade700,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Recommended For You (${userGoal.label.split('(').first.trim()})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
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

class _ActiveProgramBanner extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final routine = programState.todayRoutine;
    final isCompleted =
        programState.isCurrentDayCompleted || programState.isCompletedToday;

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

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? Colors.teal.shade300
              : colorScheme.primary.withAlpha(80),
          width: 1.5,
        ),
      ),
      child: Padding(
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
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ACTIVE 30-DAY PROGRAM',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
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
            const SizedBox(height: 4),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Day ${programState.currentDay} of 30',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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

            if (routine != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withAlpha(80),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: isCompleted
                          ? Colors.teal.shade100
                          : colorScheme.primaryContainer,
                      child: Icon(
                        isCompleted ? Icons.check : Icons.play_arrow,
                        color: isCompleted
                            ? Colors.teal.shade800
                            : colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Day ${routine.dayNumber} • ${routine.title}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            routine.isRestDay
                                ? 'Active recovery day'
                                : '${routine.exercises.length} exercises • ~${routine.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: isCompleted ? null : onLogRoutine,
                      child: Text(
                        isCompleted ? 'Done' : 'Start',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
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
// 30-Day Calendar Sheet Modal
// ─────────────────────────────────────────────────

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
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
          Text(
            'Tap any day to preview prescribed exercises or set as active day.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: programState.programDays.length,
              itemBuilder: (context, index) {
                final d = programState.programDays[index];
                final dayCompleted =
                    programState.completedDays.contains(d.dayNumber);
                final isCurrent = d.dayNumber == programState.currentDay;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  elevation: isCurrent ? 1.5 : 0.5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: isCurrent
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
                          ? Colors.teal.shade100
                          : (isCurrent
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerHighest),
                      child: dayCompleted
                          ? Icon(Icons.check,
                              color: Colors.teal.shade800, size: 20)
                          : Text(
                              '${d.dayNumber}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCurrent
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    title: Text(
                      d.title,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      d.isRestDay
                          ? 'Rest Day'
                          : '${d.exercises.length} exercises • ~${d.estimatedTotalCalories.toStringAsFixed(0)} kcal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: isCurrent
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
                        : const Icon(Icons.arrow_forward_ios, size: 12),
                  ),
                );
              },
            ),
          ),
        ],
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
        ? const Color(0xFF151821).withValues(alpha: 0.50)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.50);

    final selectedBorder = Border.all(color: colorScheme.primary, width: 1.5);
    final unselectedBorder = Border.all(
      color: isDark
          ? const Color(0xFF242938)
          : colorScheme.outlineVariant.withValues(alpha: 0.50),
      width: 1.0,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : unselectedBg,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? selectedBorder : unselectedBorder,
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
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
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
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _CategoryFilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      showCheckmark: false,
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
    );
  }
}

IconData _iconForCategory(String category) {
  switch (category.toLowerCase()) {
    case 'gym':
      return Icons.fitness_center;
    case 'calisthenics':
      return Icons.sports_gymnastics;
    case 'cardio':
    case 'running':
      return Icons.directions_run;
    case 'walking':
      return Icons.directions_walk;
    case 'cycling':
      return Icons.directions_bike;
    case 'swimming':
      return Icons.pool;
    case 'sports':
      return Icons.sports_tennis;
    case 'flexibility':
      return Icons.self_improvement;
    default:
      return Icons.local_fire_department;
  }
}

// ─────────────────────────────────────────────────
// Samsung Health / Mi Fitness Locked Workout Bottom Sheet
// ─────────────────────────────────────────────────

class _SamsungHealthWorkoutSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final double userWeightKg;

  const _SamsungHealthWorkoutSheet({
    required this.activity,
    required this.userWeightKg,
  });

  @override
  ConsumerState<_SamsungHealthWorkoutSheet> createState() =>
      _SamsungHealthWorkoutSheetState();
}

class _SamsungHealthWorkoutSheetState
    extends ConsumerState<_SamsungHealthWorkoutSheet> {
  late ExerciseMode _mode;
  bool _isEditingMode = false;

  // Mode 1: Distance
  double _distanceKm = 3.0;
  int _distanceDurationMinutes = 30;

  // Mode 2: Strength
  int _sets = 3;
  int _reps = 10;
  double _weightLiftedKg = 0.0;
  int _restSeconds = 60;

  // Mode 3: Rounds (Jump rope or sports)
  int _skipsCount = 500;
  int _roundsCount = 3;
  double _roundDurationMinutes = 3.0;
  String _sportsIntensity = 'casual'; // 'casual' or 'competitive'

  @override
  void initState() {
    super.initState();
    // Strictly lock mode to exercise's default_mode or algorithmic detection
    _mode = widget.activity.defaultMode != null
        ? ExerciseMode.fromKey(widget.activity.defaultMode)
        : WorkoutCalculator.detectMode(
            name: widget.activity.name,
            category: widget.activity.category,
          );
  }

  bool get _isJumpRope =>
      widget.activity.name.toLowerCase().contains('jump rope') ||
      widget.activity.name.toLowerCase().contains('rope');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activity = widget.activity;

    // Compute live metrics based on strictly assigned mode
    double totalCaloriesBurned = 0.0;
    double workoutDurationMinutes = 0.0;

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
        totalCaloriesBurned = WorkoutCalculator.calculateDistanceCaloriesBurned(
          met: dynamicMet,
          weightKg: widget.userWeightKg,
          durationMinutes: _distanceDurationMinutes.toDouble(),
        );
        workoutDurationMinutes = _distanceDurationMinutes.toDouble();
        break;

      case ExerciseMode.strength:
        totalCaloriesBurned = WorkoutCalculator.calculateStrengthCaloriesBurned(
          sets: _sets,
          reps: _reps,
          restSeconds: _restSeconds,
          weightKg: widget.userWeightKg,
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
          totalCaloriesBurned = WorkoutCalculator.calculateJumpRopeCaloriesBurned(
            skips: _skipsCount,
            weightKg: widget.userWeightKg,
          );
          workoutDurationMinutes =
              WorkoutCalculator.calculateJumpRopeDurationMinutes(_skipsCount);
        } else {
          totalCaloriesBurned = WorkoutCalculator.calculateRoundsCaloriesBurned(
            rounds: _roundsCount,
            roundDurationMinutes: _roundDurationMinutes,
            intensity: _sportsIntensity,
            weightKg: widget.userWeightKg,
          );
          workoutDurationMinutes = _roundsCount * _roundDurationMinutes;
        }
        break;
    }

    final fatBurnedGrams =
        BiometricCalculator.calculateFatBurnedGrams(totalCaloriesBurned);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Name, Category Chip, and subtle Edit button
          Row(
            children: [
              Expanded(
                child: Text(
                  activity.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(_iconForCategory(activity.category), size: 14),
                label: Text(activity.category),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(
                  _isEditingMode ? Icons.check : Icons.edit_outlined,
                  size: 18,
                ),
                tooltip: _isEditingMode ? 'Done Editing' : 'Customize Mode',
                onPressed: () {
                  setState(() => _isEditingMode = !_isEditingMode);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ─── OPTIONAL MODE SWITCHER: Visible ONLY when user explicitly taps Edit ───
          if (_isEditingMode) ...[
            Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withAlpha(80),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Override Tracking Mode:',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<ExerciseMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ExerciseMode.distance,
                        label: Text('Distance'),
                        icon: Icon(Icons.route_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ExerciseMode.strength,
                        label: Text('Strength'),
                        icon: Icon(Icons.fitness_center_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ExerciseMode.rounds,
                        label: Text('Rounds'),
                        icon: Icon(Icons.timer_outlined, size: 16),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selected) {
                      setState(() => _mode = selected.first);
                    },
                  ),
                ],
              ),
            ),
          ],

          // ─── LIVE BURN PREVIEW BANNER (Samsung Health AMOLED Style) ───
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade800, Colors.teal.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${totalCaloriesBurned.toStringAsFixed(0)} kcal',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Calories Burned',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Container(width: 1, height: 44, color: Colors.white24),
                Column(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${workoutDurationMinutes.toStringAsFixed(1)} min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Total Duration',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                Container(width: 1, height: 44, color: Colors.white24),
                Column(
                  children: [
                    const Icon(
                      Icons.water_drop_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fatBurnedGrams.toStringAsFixed(1)} g',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Est. Fat Burn',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── STRICT FORM RENDERING BY LOCKED MODE ───
          if (_mode == ExerciseMode.distance)
            _buildDistanceForm(theme, colorScheme, activity)
          else if (_mode == ExerciseMode.strength)
            _buildStrengthForm(theme, colorScheme)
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
              await ref.read(dailyLogProvider.notifier).addActivityLog(
                    itemId: activity.id,
                    name: activity.name,
                    durationMinutes: workoutDurationMinutes,
                    caloriesBurned: totalCaloriesBurned,
                    exerciseMode: _mode.name,
                    distanceKm: _mode == ExerciseMode.distance ? _distanceKm : null,
                    setsCount: _mode == ExerciseMode.strength ? _sets : null,
                    repsCount: _mode == ExerciseMode.strength ? _reps : null,
                    weightLiftedKg:
                        _mode == ExerciseMode.strength ? _weightLiftedKg : null,
                    roundsCount: _mode == ExerciseMode.rounds && !_isJumpRope
                        ? _roundsCount
                        : null,
                    skipsCount: _mode == ExerciseMode.rounds && _isJumpRope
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
    final dynamicMet = WorkoutCalculator.getDynamicDistanceMet(
      activityName: activity.name,
      speedKmh: speed,
      defaultMet: activity.metValue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Speed, Pace & MET Chips
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Chip(
              avatar: const Icon(Icons.speed, size: 16),
              label: Text('Speed: ${speed.toStringAsFixed(1)} km/h'),
            ),
            Chip(
              avatar: const Icon(Icons.av_timer, size: 16),
              label: Text('Pace: ${pace.toStringAsFixed(1)} min/km'),
            ),
            Chip(
              avatar: const Icon(Icons.bolt, size: 16),
              label: Text('MET: ${dynamicMet.toStringAsFixed(1)}'),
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

        // Quick Distance chips
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [1.0, 3.0, 5.0, 10.0].map((d) {
            final isSelected = (_distanceKm - d).abs() < 0.1;
            return ChoiceChip(
              showCheckmark: false,
              label: Text('${d.toInt()} km'),
              selected: isSelected,
              onSelected: (sel) {
                if (sel) setState(() => _distanceKm = d);
              },
            );
          }).toList(),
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [15, 28, 30, 45, 60].map((mins) {
            final isSelected = _distanceDurationMinutes == mins;
            return ChoiceChip(
              showCheckmark: false,
              label: Text('$mins mins'),
              selected: isSelected,
              onSelected: (sel) {
                if (sel) setState(() => _distanceDurationMinutes = mins);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── MODE 2 BUILDER: STRENGTH ───
  Widget _buildStrengthForm(ThemeData theme, ColorScheme colorScheme) {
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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

        // Load Weight Stepper (optional for bodyweight)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Weight (kg):',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              _weightLiftedKg == 0 ? 'Bodyweight' : '$_weightLiftedKg kg',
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
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'casual', label: Text('Casual (4.5)')),
                ButtonSegment(
                  value: 'competitive',
                  label: Text('Match (7.0)'),
                ),
              ],
              selected: {_sportsIntensity},
              onSelectionChanged: (val) {
                setState(() => _sportsIntensity = val.first);
              },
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

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(widget.routine.exercises.length, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final programState = ref.watch(workoutProgramProvider);
    final routine = widget.routine;
    final isCompletedToday = programState.isCompletedToday;

    if (isCompletedToday) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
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
      );
    }

    if (routine.isRestDay) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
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
                const Text(
                  'Rest & Active Recovery',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
              icon: const Icon(Icons.check),
              label: const Text('Mark Rest Day Completed'),
              onPressed: () async {
                await ref
                    .read(workoutProgramProvider.notifier)
                    .logAndCompleteRoutine();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Completed Day ${routine.dayNumber} Rest Day!'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
          const SizedBox(height: 6),
          Text(
            'Check off exercises and tap Complete to record your routine:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.4,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: routine.exercises.length,
              itemBuilder: (context, idx) {
                final ex = routine.exercises[idx];
                return CheckboxListTile(
                  value: _checked[idx],
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    ex.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: _checked[idx]
                          ? TextDecoration.none
                          : TextDecoration.lineThrough,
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
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: const Text("Complete Today's Routine"),
            onPressed: () async {
              final selected = <ProgramExercise>[];
              for (int i = 0; i < routine.exercises.length; i++) {
                if (_checked[i]) {
                  selected.add(routine.exercises[i]);
                }
              }
              if (selected.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select at least 1 exercise'),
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
        ],
      ),
    );
  }
}
