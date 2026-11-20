/// Role in Architecture: Presentation UI — Add Custom Food Modal Sheet
///
/// What it does: Displays a frosted Liquid Glass bottom sheet where users can
/// create a custom food with category, macros, and built-in/custom dietary tags.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/biometric_calculator.dart';
import '../../../core/widgets/glass_card.dart';
import '../models/food_item.dart';

/// Idiomatic alias for [AddCustomFoodDialog].
typedef CustomFoodSheet = AddCustomFoodDialog;

/// Frosted Glass Modal Bottom Sheet for adding custom foods.
///
/// - Height capped at 85% of viewport height so it clears status bar / notch
/// - BackdropFilter blur 16px with 28px rounded top corners and specular rim
class AddCustomFoodDialog extends StatefulWidget {
  const AddCustomFoodDialog({super.key});

  @override
  State<AddCustomFoodDialog> createState() => _AddCustomFoodDialogState();
}

class _AddCustomFoodDialogState extends State<AddCustomFoodDialog> {
  static const Map<String, String> _kBuiltInTags = {
    'halal': 'Halal',
    'vegetarian': 'Vegetarian',
    'lactose_free': 'Lactose Free',
  };

  static const Map<String, String> _kFoodCategories = {
    'rice_noodles': 'Rice & Noodles',
    'protein_mains': 'Protein & Mains',
    'snacks_fruits': 'Snacks & Fruits',
    'drinks': 'Drinks',
  };

  IconData _iconForFoodCategory(String categoryKey) {
    switch (categoryKey) {
      case 'rice_noodles':
        return Icons.ramen_dining_rounded;
      case 'protein_mains':
        return Icons.egg_alt_rounded;
      case 'snacks_fruits':
        return Icons.apple_rounded;
      case 'drinks':
        return Icons.local_cafe_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _portionController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _customTagController = TextEditingController();

  String _selectedFoodCategory = 'protein_mains';
  final Set<String> _selectedTags = {};
  Map<String, String> _customTags = {};
  bool _showCustomTagInput = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCustomTags();
  }

  Future<void> _loadCustomTags() async {
    final tags = await DatabaseHelper.instance.getCustomDietaryTags();
    if (mounted) {
      setState(() {
        _customTags = Map<String, String>.fromEntries(
          tags.entries.where((e) => !_kBuiltInTags.containsKey(e.key)),
        );
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _portionController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _customTagController.dispose();
    super.dispose();
  }

  Future<void> _addCustomTag() async {
    final raw = _customTagController.text.trim();
    if (raw.isEmpty) return;
    final key = await DatabaseHelper.instance.insertCustomDietaryTag(raw);
    if (key.isEmpty) return;
    if (mounted) {
      setState(() {
        if (!_kBuiltInTags.containsKey(key)) {
          _customTags[key] = raw;
        }
        _selectedTags.add(key);
        _customTagController.clear();
        _showCustomTagInput = false;
      });
    }
  }

  void _toggleTag(String key) {
    setState(() {
      if (_selectedTags.contains(key)) {
        _selectedTags.remove(key);
      } else {
        _selectedTags.add(key);
      }
    });
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    if (_showCustomTagInput && _customTagController.text.trim().isNotEmpty) {
      await _addCustomTag();
    }

    final name = _nameController.text.trim();
    final portion = _portionController.text.trim();
    final calories = double.parse(_caloriesController.text.trim());
    final protein = double.parse(_proteinController.text.trim());
    final carbs = double.parse(_carbsController.text.trim());
    final fat = double.parse(_fatController.text.trim());

    final tags = _selectedTags.toList(growable: false);

    final food = FoodItem(
      name: name,
      portionSize: portion,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isCustom: true,
      dietaryTags: tags,
      foodCategory: _selectedFoodCategory,
    );

    try {
      final id = await DatabaseHelper.instance.insertFood(food);
      final createdFood = food.copyWith(id: id);
      if (mounted) {
        Navigator.of(context).pop(createdFood);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save custom food: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = colorScheme.primary;
    final bottomSafePadding = MediaQuery.of(context).viewPadding.bottom + 16;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
            child: CustomPaint(
              foregroundPainter: SpecularRimPainter(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                isDark: isDark,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E2230).withValues(alpha: 0.92)
                      : const Color(0xFFFAF8F5).withValues(alpha: 0.96),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, bottomSafePadding),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Drag Handle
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
                          const SizedBox(height: 14),

                          // Header Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.add_circle_outline,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Add Custom Food',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                tooltip: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 1. Food Name
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Food Name *',
                              hintText: 'e.g. Homemade Laksa',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Food name is required';
                              }
                              if (v.trim().length < 2) {
                                return 'Food name is too short';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // 2. Serving Size Description
                          TextFormField(
                            controller: _portionController,
                            decoration: const InputDecoration(
                              labelText: 'Serving Size Description *',
                              hintText: 'e.g. 1 bowl (250g), 2 slices, 1 plate',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Serving size is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // 3. Explicit Food Category Selector
                          Text(
                            'Food Category',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _kFoodCategories.entries.map((entry) {
                              final isSelected =
                                  _selectedFoodCategory == entry.key;
                              return ChoiceChip(
                                showCheckmark: false,
                                avatar: Icon(
                                  _iconForFoodCategory(entry.key),
                                  size: 16,
                                ),
                                label: Text(entry.value),
                                selected: isSelected,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(
                                      () => _selectedFoodCategory = entry.key,
                                    );
                                  }
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),

                          // 4. Calories (kcal)
                          TextFormField(
                            controller: _caloriesController,
                            decoration: const InputDecoration(
                              labelText: 'Calories (kcal) *',
                              hintText: '0 - 5000',
                              suffixText: 'kcal',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Calories are required';
                              }
                              final val = double.tryParse(v.trim());
                              if (val == null) return 'Enter a valid number';
                              if (!BiometricCalculator.isValidCalories(val)) {
                                return 'Calories must be between 0 and 5000 kcal';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          // 5. Macro Inputs
                          TextFormField(
                            controller: _proteinController,
                            decoration: const InputDecoration(
                              labelText: 'Protein (g) *',
                              hintText: 'e.g. 24.5',
                              suffixText: 'g',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              final val = double.tryParse(v.trim());
                              if (val == null || val < 0 || val > 500) {
                                return '0 - 500g';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _carbsController,
                            decoration: const InputDecoration(
                              labelText: 'Carbohydrates (g) *',
                              hintText: 'e.g. 45.0',
                              suffixText: 'g',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              final val = double.tryParse(v.trim());
                              if (val == null || val < 0 || val > 500) {
                                return '0 - 500g';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),

                          TextFormField(
                            controller: _fatController,
                            decoration: const InputDecoration(
                              labelText: 'Fat (g) *',
                              hintText: 'e.g. 12.0',
                              suffixText: 'g',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              final val = double.tryParse(v.trim());
                              if (val == null || val < 0 || val > 500) {
                                return '0 - 500g';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          // 6. Dietary Tags
                          Text(
                            'Dietary Tags',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in _kBuiltInTags.entries)
                                _DietaryGlassPill(
                                  label: entry.value,
                                  isSelected: _selectedTags.contains(entry.key),
                                  accent: accent,
                                  isDark: isDark,
                                  onTap: () => _toggleTag(entry.key),
                                ),
                              for (final customEntry in _customTags.entries)
                                _DietaryGlassPill(
                                  label: customEntry.value,
                                  isSelected:
                                      _selectedTags.contains(customEntry.key),
                                  accent: accent,
                                  isDark: isDark,
                                  onTap: () => _toggleTag(customEntry.key),
                                ),
                              ActionChip(
                                label: Text(
                                  '+ Custom Tag',
                                  style: TextStyle(
                                    fontWeight: _showCustomTagInput
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: _showCustomTagInput
                                        ? accent
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                backgroundColor: _showCustomTagInput
                                    ? accent.withValues(alpha: 0.18)
                                    : null,
                                onPressed: () {
                                  setState(() {
                                    _showCustomTagInput = !_showCustomTagInput;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (_showCustomTagInput) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _customTagController,
                                    decoration: const InputDecoration(
                                      labelText: 'New Dietary Tag',
                                      hintText:
                                          'e.g. Keto, Vegan, Low Carb, Gluten-Free',
                                      isDense: true,
                                    ),
                                    onSubmitted: (_) => _addCustomTag(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  onPressed: _addCustomTag,
                                  child: const Text('Add Tag'),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),

                          // Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                child: const Text('Cancel'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _isSaving ? null : _onSave,
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Save Food'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DietaryGlassPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  const _DietaryGlassPill({
    required this.label,
    required this.isSelected,
    required this.accent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: CustomPaint(
          foregroundPainter: SpecularRimPainter(
            borderRadius: BorderRadius.circular(14),
            isDark: isDark,
            strokeWidth: isSelected ? 1.2 : 0.9,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? accent.withValues(alpha: 0.18)
                  : (isDark
                      ? const Color(0xFF232736).withValues(alpha: 0.50)
                      : const Color(0xFFFFFFFF).withValues(alpha: 0.70)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? accent
                    : (isDark
                        ? const Color(0xFFF5F5F7)
                        : const Color(0xFF1C1917)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
