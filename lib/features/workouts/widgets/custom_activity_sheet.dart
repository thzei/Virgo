/// Role in Architecture: Presentation UI — Custom Activity Modal Sheet
///
/// What it does: Displays a modal sheet where users can create and log a
/// custom exercise or category, with Auto (Intensity MET) or Manual calories.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../meals/providers/daily_log_provider.dart';
import '../models/activity.dart';
import '../providers/activity_provider.dart';
import 'workout_ui_helpers.dart';

/// Launches the modal sheet for logging (and optionally saving) a custom workout.
Future<void> showCustomActivitySheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> availableCategories,
  required double userWeightKg,
  required bool Function() isMounted,
  required Future<void> Function() onSaved,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final customCategoryController = TextEditingController();
  final durationController = TextEditingController(text: '30');
  final caloriesController = TextEditingController();

  final categories = <String>[...availableCategories];
  String category =
      categories.contains('Sports') ? 'Sports' : categories.first;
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
          final burnColor = AppColors.burned(isDark);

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
                            ...categories.map((cat) {
                              final selected =
                                  !isCustomCategory && category == cat;
                              return ChoiceChip(
                                showCheckmark: false,
                                avatar: Icon(
                                  iconForWorkoutCategory(cat),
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

                        Row(
                          children: [
                            Expanded(
                              child: GlassHighlightCard(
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
                              child: GlassHighlightCard(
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
                          Row(
                            children: [
                              Expanded(
                                child: GlassHighlightCard(
                                  label: 'Light',
                                  isSelected: intensity == 'Light',
                                  onTap: () => setSheetState(
                                    () => intensity = 'Light',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GlassHighlightCard(
                                  label: 'Moderate',
                                  isSelected: intensity == 'Moderate',
                                  onTap: () => setSheetState(
                                    () => intensity = 'Moderate',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GlassHighlightCard(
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
                              color: burnColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 18,
                                  color: burnColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Estimated Burn: ~${autoKcal.toStringAsFixed(0)} kcal',
                                  style: TextStyle(
                                    color: burnColor,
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
                                  if (isMounted()) {
                                    await onSaved();
                                    if (isMounted() && context.mounted) {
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

  nameController.dispose();
  customCategoryController.dispose();
  durationController.dispose();
  caloriesController.dispose();
}
