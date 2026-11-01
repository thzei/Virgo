import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/biometric_calculator.dart';
import '../../models/food_item.dart';

class AddCustomFoodDialog extends StatefulWidget {
  const AddCustomFoodDialog({super.key});

  @override
  State<AddCustomFoodDialog> createState() => _AddCustomFoodDialogState();
}

class _AddCustomFoodDialogState extends State<AddCustomFoodDialog> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _portionController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  bool _isHalal = false;
  bool _isVegetarian = false;
  bool _isLactoseFree = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _portionController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final name = _nameController.text.trim();
    final portion = _portionController.text.trim();
    final calories = double.parse(_caloriesController.text.trim());
    final protein = double.parse(_proteinController.text.trim());
    final carbs = double.parse(_carbsController.text.trim());
    final fat = double.parse(_fatController.text.trim());

    final tags = <String>[];
    if (_isHalal) tags.add('halal');
    if (_isVegetarian) tags.add('vegetarian');
    if (_isLactoseFree) tags.add('lactose_free');

    final food = FoodItem(
      name: name,
      portionSize: portion,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isCustom: true,
      dietaryTags: tags,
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

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Add Custom Food',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Food Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Food Name *',
                    hintText: 'e.g. Homemade Laksa',
                    border: OutlineInputBorder(),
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

                // Serving Size
                TextFormField(
                  controller: _portionController,
                  decoration: const InputDecoration(
                    labelText: 'Serving Size Description *',
                    hintText: 'e.g. 1 bowl (250g), 2 slices, 1 plate',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Serving size is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Calories
                TextFormField(
                  controller: _caloriesController,
                  decoration: const InputDecoration(
                    labelText: 'Calories (kcal) *',
                    hintText: '0 - 5000',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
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

                // Macros Row: Protein, Carbs, Fat
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _proteinController,
                        decoration: const InputDecoration(
                          labelText: 'Protein (g) *',
                          hintText: '0.0',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final val = double.tryParse(v.trim());
                          if (val == null || val < 0 || val > 500) {
                            return '0 - 500g';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _carbsController,
                        decoration: const InputDecoration(
                          labelText: 'Carbs (g) *',
                          hintText: '0.0',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final val = double.tryParse(v.trim());
                          if (val == null || val < 0 || val > 500) {
                            return '0 - 500g';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _fatController,
                        decoration: const InputDecoration(
                          labelText: 'Fat (g) *',
                          hintText: '0.0',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                        ],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Required';
                          final val = double.tryParse(v.trim());
                          if (val == null || val < 0 || val > 500) {
                            return '0 - 500g';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dietary Flags
                Text(
                  'Dietary Tags',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                CheckboxListTile(
                  title: const Text('Halal'),
                  value: _isHalal,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setState(() => _isHalal = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Vegetarian'),
                  value: _isVegetarian,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setState(() => _isVegetarian = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Lactose Free (Lactose Intolerant safe)'),
                  value: _isLactoseFree,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (v) => setState(() => _isLactoseFree = v ?? false),
                ),
                const SizedBox(height: 20),

                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isSaving ? null : _onSave,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
    );
  }
}
