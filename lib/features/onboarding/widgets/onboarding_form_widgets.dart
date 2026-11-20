/// Role in Architecture: Presentation UI — Onboarding Form Helper Widgets
///
/// What it does: Provides small reusable label and dietary-preference chip
/// widgets used inside the onboarding biometric setup form.
library;

import 'package:flutter/material.dart';

/// Highlighted section header label used above form controls in onboarding.
class OnboardingSectionLabel extends StatelessWidget {
  final String label;

  const OnboardingSectionLabel({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

/// Toggleable filter chip for selecting user dietary preferences (Halal, etc.).
class OnboardingDietChip extends StatelessWidget {
  final String label;
  final String value;
  final Set<String> selected;
  final VoidCallback onChanged;

  const OnboardingDietChip({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected.contains(value);
    return FilterChip(
      showCheckmark: false,
      label: Text(label),
      selected: isSelected,
      onSelected: (bool sel) {
        if (sel) {
          selected.add(value);
        } else {
          selected.remove(value);
        }
        onChanged();
      },
    );
  }
}
