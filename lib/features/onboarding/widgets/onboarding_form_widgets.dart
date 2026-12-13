/// Role in Architecture: Presentation UI — Onboarding Form Helper Widgets
///
/// What it does: Provides neutral section header labels and the rounded Virgo
/// brand logo mark used across the onboarding carousel and setup form.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Rounded Virgo brand logo rendered from the bundled app icon asset.
class VirgoLogoMark extends StatelessWidget {
  final double size;
  final double borderRadius;

  const VirgoLogoMark({
    super.key,
    this.size = 28,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: AppColors.hairline(isDark),
          width: 0.75,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          'assets/icon/virgo_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Calm neutral section header label used above form controls in onboarding.
class OnboardingSectionLabel extends StatelessWidget {
  final String label;

  const OnboardingSectionLabel({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
