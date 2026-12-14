/// Role in Architecture: Application Entry Point / Root Theme & Navigation Shell
///
/// What it does: Initializes SQLite seed data and tactile haptics, wraps the app
/// in Riverpod's [ProviderScope], binds Dark / Light themes with repeatable
/// circular reveal transitions, and hosts the 5-tab [MainNavigationScreen].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_helper.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_haptics.dart';
import 'core/widgets/ambient_glass_background.dart';
import 'core/widgets/matte_noise_texture.dart';
import 'core/widgets/metaball_nav_bar.dart';
import 'core/widgets/theme_reveal_overlay.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/meals/meals_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/providers/theme_provider.dart';
import 'features/settings/providers/user_profile_provider.dart';
import 'features/settings/settings_screen.dart';
import 'features/summary/summary_screen.dart';
import 'features/workouts/workouts_screen.dart';

/// Launches the Virgo app after ensuring SQLite default catalogs are seeded.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MatteNoiseTexture.ensureInitialized();
  } catch (_) {
    // Non-fatal fallback if raster grain cannot be initialized on host bindings.
  }
  try {
    await AppHaptics.ensureInitialized();
  } catch (_) {
    // Non-fatal fallback if SharedPreferences cannot initialize during startup.
  }
  try {
    await DatabaseHelper.instance.seedDefaultMalaysianData();
  } catch (_) {
    // Graceful initialization fallback so tests or offline cold starts never hang.
  }
  // ProviderScope stores all Riverpod provider states for the widget tree.
  runApp(const ProviderScope(child: MyApp()));
}

/// Root MaterialApp configuring light/dark Apple Frosted Glass themes,
/// global circular reveal transitions, and startup routing.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `ref.watch` rebuilds MaterialApp immediately when the user toggles Light/Dark.
    final appThemeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Virgo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appThemeMode.materialThemeMode,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) {
        return ThemeRevealOverlay(
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _AppEntryPoint(),
    );
  }
}

/// Checks if a local user profile exists and routes to Home or Onboarding.
class _AppEntryPoint extends ConsumerWidget {
  const _AppEntryPoint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasProfile = ref.watch(hasUserProfileProvider);

    // AsyncValue.when guarantees loading, error, and data states are all handled.
    return hasProfile.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
      data: (exists) {
        if (exists) {
          return const MainNavigationScreen();
        }
        return const OnboardingScreen();
      },
    );
  }
}

/// Root 5-tab navigation shell with static [AmbientGlassBackground] and a
/// translucent Liquid Glass floating pill bottom dock.
class MainNavigationScreen extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  late final AnimationController _tabAnimController;
  late final Animation<double> _tabAnimCurve;

  static const List<Widget> _destinations = [
    DashboardScreen(),
    LogMealScreen(),
    LogActivityScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  static const List<MetaballNavItem> _navItems = [
    MetaballNavItem(
      label: 'Today',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    MetaballNavItem(
      label: 'Meals',
      icon: Icons.restaurant_menu_outlined,
      selectedIcon: Icons.restaurant_menu,
    ),
    MetaballNavItem(
      label: 'Train',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center,
    ),
    MetaballNavItem(
      label: 'Stats',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
    ),
    MetaballNavItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _tabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _tabAnimCurve = CurvedAnimation(
      parent: _tabAnimController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _tabAnimController.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (_currentIndex != index) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => _currentIndex = index);
      _tabAnimController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    // PopScope sends Android Back presses back to Dashboard before exiting the app.
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _currentIndex = 0);
          _tabAnimController.forward(from: 0.0);
        }
      },
      child: Scaffold(
        // extendBody: true lets scrollable content pass cleanly behind the floating pill dock.
        extendBody: true,
        body: AmbientGlassBackground(
          // IndexedStack keeps all 5 tab States mounted across switches while
          // AnimatedBuilder provides a 200ms cross-fade & micro-scale transition.
          child: AnimatedBuilder(
            animation: _tabAnimCurve,
            child: IndexedStack(
              index: _currentIndex,
              children: _destinations,
            ),
            builder: (context, child) {
              final progress = _tabAnimCurve.value;
              return Transform.scale(
                scale: 0.985 + (0.015 * progress),
                child: Opacity(
                  opacity: 0.72 + (0.28 * progress),
                  child: child,
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: MetaballNavBar(
            activeIndex: _currentIndex,
            items: _navItems,
            onTabSelected: _onDestinationSelected,
          ),
        ),
      ),
    );
  }
}
