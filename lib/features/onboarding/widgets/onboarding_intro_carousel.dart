/// Role in Architecture: Presentation UI — Onboarding Intro Carousel
///
/// What it does: Displays the calm, full-bleed 3-slide welcome tour introducing
/// Virgo's calorie engine, 5-slot nutrition planner, and 30-day program.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';
import 'onboarding_form_widgets.dart';

/// Interactive 3-page swipeable intro carousel shown on first app launch.
class OnboardingIntroCarousel extends StatefulWidget {
  /// Called when the user taps "Skip" or finishes the last slide.
  final VoidCallback onComplete;

  const OnboardingIntroCarousel({super.key, required this.onComplete});

  @override
  State<OnboardingIntroCarousel> createState() =>
      _OnboardingIntroCarouselState();
}

class _OnboardingIntroCarouselState extends State<OnboardingIntroCarousel> {
  // PageController lets us programmatically advance slides when tapping "Next".
  final PageController _pageController = PageController();
  int _currentSlide = 0;

  @override
  void dispose() {
    // Always dispose controllers created in State to avoid memory leaks.
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final secondaryText = AppColors.secondaryText(isDark);

    final slides = <({IconData icon, Color color, String title, String subtitle})>[
      (
        icon: Icons.local_fire_department_rounded,
        color: AppColors.target(isDark),
        title: 'Personalized Daily Calories',
        subtitle:
            'Calibrated daily calorie targets tailored to your body, activity level, and preferred standard.',
      ),
      (
        icon: Icons.restaurant_menu_rounded,
        color: AppColors.primary(isDark),
        title: 'Balanced Plate & 5 Meal Slots',
        subtitle:
            'Structure your daily nutrition across 5 time-aware meal slots with automatic macro tracking tailored to your goal.',
      ),
      (
        icon: Icons.fitness_center_rounded,
        color: AppColors.fat(isDark),
        title: 'Goal-Driven Progressive Training',
        subtitle:
            'Achieve stamina or muscle hypertrophy with our 30-day program, tracking sets, distance, dynamic pace, and real-time burn.',
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AmbientGlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top branding + Skip shortcut
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 12.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const VirgoLogoMark(size: 28, borderRadius: 8),
                        const SizedBox(width: 10),
                        Text(
                          'Virgo',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                    MattePressScale(
                      child: TextButton(
                        onPressed: widget.onComplete,
                        style: TextButton.styleFrom(
                          foregroundColor: secondaryText,
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Full-bleed swipeable carousel pages directly on Layer-0 canvas
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (idx) => setState(() => _currentSlide = idx),
                  itemBuilder: (context, index) {
                    final s = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28.0),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: AppColors.surface(isDark),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: AppColors.hairline(isDark),
                                  width: 0.75,
                                ),
                              ),
                              child: Icon(
                                s.icon,
                                size: 44,
                                color: s.color,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              s.title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: Text(
                                s.subtitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: secondaryText,
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Animated page indicator dots and primary CTA button
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(slides.length, (idx) {
                        final isActive = idx == _currentSlide;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isActive ? 24 : 8,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isActive
                                ? primary
                                : AppColors.well(isDark),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    MattePressScale(
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            if (_currentSlide < slides.length - 1) {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              );
                            } else {
                              widget.onComplete();
                            }
                          },
                          child: Text(
                            _currentSlide == slides.length - 1
                                ? 'Get Started with Profile'
                                : 'Next',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
