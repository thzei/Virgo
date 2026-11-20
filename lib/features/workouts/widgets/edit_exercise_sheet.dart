/// Role in Architecture: Presentation UI — Edit Exercise Metadata Modal Sheet
///
/// What it does: Lets users edit an activity's name, category (including custom
/// categories), tracking mode, bodyweight flag, and base MET value in SQLite.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../models/activity.dart';
import '../models/activity_item.dart';
import '../providers/activity_provider.dart';
import 'workout_ui_helpers.dart';

/// Bottom sheet editor for updating an existing [Activity] in SQLite.
class EditExerciseSheet extends ConsumerStatefulWidget {
  final Activity activity;
  final ExerciseMode currentMode;
  final List<String> availableCategories;

  const EditExerciseSheet({
    super.key,
    required this.activity,
    required this.currentMode,
    required this.availableCategories,
  });

  @override
  ConsumerState<EditExerciseSheet> createState() => _EditExerciseSheetState();
}

class _EditExerciseSheetState extends ConsumerState<EditExerciseSheet> {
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

              // 2. Category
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
                      avatar: Icon(iconForWorkoutCategory(cat), size: 16),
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
                    child: GlassHighlightCard(
                      label: 'Bodyweight (Inherit Profile)',
                      icon: Icons.accessibility_new_rounded,
                      isSelected: _isBodyweight,
                      onTap: () => setState(() => _isBodyweight = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassHighlightCard(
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
