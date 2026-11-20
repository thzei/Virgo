/// Role in Architecture: Application Entry Point / Root Theme & Navigation Shell
///
/// What it does: Initializes SQLite seed data, wraps the app in Riverpod's
/// [ProviderScope], binds Obsidian Dark / Warm Light themes, and hosts the
/// 5-tab [MainNavigationScreen] with its Liquid Glass floating pill dock.
library;

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_helper.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/glass_card.dart';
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
    await DatabaseHelper.instance.seedDefaultMalaysianData();
  } catch (_) {
    // Graceful initialization fallback so tests or offline cold starts never hang.
  }
  // ProviderScope stores all Riverpod provider states for the widget tree.
  runApp(const ProviderScope(child: MyApp()));
}

/// Root MaterialApp configuring light/dark Liquid Glass themes and startup route.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `ref.watch` rebuilds MaterialApp immediately when the user toggles Light/Dark.
    final appThemeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Virgo: Fitness and Diet Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: appThemeMode.materialThemeMode,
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

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  late int _currentIndex;

  static const List<Widget> _destinations = [
    DashboardScreen(),
    LogMealScreen(),
    LogActivityScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onDestinationSelected(int index) {
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = colorScheme.primary;

    // PopScope sends Android Back presses back to Dashboard before exiting the app.
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        // extendBody: true lets scrollable content pass cleanly behind the floating pill dock.
        extendBody: true,
        body: AmbientGlassBackground(
          // IndexedStack preserves scroll position and state across all 5 tabs.
          child: IndexedStack(
            index: _currentIndex,
            children: _destinations,
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              // BackdropFilter stays strictly on static overlays like this dock (never in ListView items).
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: CustomPaint(
                  foregroundPainter: SpecularRimPainter(
                    borderRadius: BorderRadius.circular(34),
                    isDark: isDark,
                    strokeWidth: 0.9,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E2230).withValues(alpha: 0.72)
                          : const Color(0xFFFAF8F5).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(34),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        _buildNavItem(
                          index: 0,
                          label: 'Dashboard',
                          icon: Icons.dashboard_outlined,
                          selectedIcon: Icons.dashboard,
                          accentColor: accentColor,
                          isDark: isDark,
                        ),
                        _buildNavItem(
                          index: 1,
                          label: 'Meals',
                          icon: Icons.restaurant_menu_outlined,
                          selectedIcon: Icons.restaurant_menu,
                          accentColor: accentColor,
                          isDark: isDark,
                        ),
                        _buildNavItem(
                          index: 2,
                          label: 'Workouts',
                          icon: Icons.fitness_center_outlined,
                          selectedIcon: Icons.fitness_center,
                          accentColor: accentColor,
                          isDark: isDark,
                        ),
                        _buildNavItem(
                          index: 3,
                          label: 'Summary',
                          icon: Icons.insights_outlined,
                          selectedIcon: Icons.insights,
                          accentColor: accentColor,
                          isDark: isDark,
                        ),
                        _buildNavItem(
                          index: 4,
                          label: 'Settings',
                          icon: Icons.settings_outlined,
                          selectedIcon: Icons.settings,
                          accentColor: accentColor,
                          isDark: isDark,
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
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData selectedIcon,
    required Color accentColor,
    required bool isDark,
  }) {
    final isSelected = _currentIndex == index;
    final unselectedColor =
        isDark ? const Color(0xFF9CA3AF) : const Color(0xFF78716C);

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: () => _onDestinationSelected(index),
            child: Container(
              height: double.infinity,
              decoration: isSelected
                  ? BoxDecoration(
                      color:
                          accentColor.withValues(alpha: isDark ? 0.22 : 0.16),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.20),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    )
                  : null,
              child: CustomPaint(
                foregroundPainter: isSelected
                    ? SpecularRimPainter(
                        borderRadius: BorderRadius.circular(26),
                        isDark: isDark,
                        strokeWidth: 0.9,
                        customColors: [
                          accentColor.withValues(alpha: 0.60),
                          accentColor.withValues(alpha: 0.15),
                          accentColor.withValues(alpha: 0.35),
                        ],
                      )
                    : null,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? selectedIcon : icon,
                      size: 20,
                      color: isSelected ? accentColor : unselectedColor,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? accentColor : unselectedColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
