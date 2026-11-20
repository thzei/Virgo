/// Role in Architecture: Presentation UI — Onboarding Intro Carousel
///
/// What it does: Displays the 3-slide welcome tour introducing Virgo's calorie
/// engine, 5-slot nutrition planner, and 30-day workout program before setup.
library;

import 'package:flutter/material.dart';

/// Immutable data model holding one intro slide's icon, accent color, and copy.
@immutable
class IntroSlideData {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const IntroSlideData({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });
}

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

  static const List<IntroSlideData> _slides = [
    IntroSlideData(
      icon: Icons.local_fire_department_rounded,
      iconColor: Color(0xFF4ADE80),
      title: 'Personalized Daily Calories',
      subtitle:
          'Calibrated resting burn (BMR) and daily baseline expenditure customized to Southeast Asian metabolic equations and your activity level.',
    ),
    IntroSlideData(
      icon: Icons.restaurant_menu_rounded,
      iconColor: Color(0xFFFB923C),
      title: 'Balanced Plate & 5 Meal Slots',
      subtitle:
          'Structure your daily nutrition across 5 time-aware meal slots with automatic macro tracking tailored to your goal.',
    ),
    IntroSlideData(
      icon: Icons.fitness_center_rounded,
      iconColor: Color(0xFF38BDF8),
      title: 'Goal-Driven Progressive Training',
      subtitle:
          'Achieve stamina or muscle hypertrophy with our 30-day program, tracking sets, distance, dynamic MET auto-pace, and real-time fat burn.',
    ),
  ];

  @override
  void dispose() {
    // Always dispose controllers created in State to avoid memory leaks.
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top branding + Skip shortcut
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.fitness_center,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Virgo',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: widget.onComplete,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),

            // Swipeable carousel pages
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentSlide = idx),
                itemBuilder: (context, index) {
                  final s = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s.iconColor.withValues(alpha: 0.10),
                            border: Border.all(
                              color: s.iconColor.withValues(alpha: 0.31),
                              width: 2,
                            ),
                          ),
                          child: Icon(s.icon, size: 68, color: s.iconColor),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.subtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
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
                    children: List.generate(_slides.length, (idx) {
                      final isActive = idx == _currentSlide;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: () {
                        if (_currentSlide < _slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          widget.onComplete();
                        }
                      },
                      child: Text(
                        _currentSlide == _slides.length - 1
                            ? 'Get Started with Profile'
                            : 'Next',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
