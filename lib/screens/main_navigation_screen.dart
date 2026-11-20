import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets/glass_card.dart';
import 'analytics/analytics_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'meal_planner/log_meal_screen.dart';
import 'settings/settings_screen.dart';
import 'workout_tracker/log_activity_screen.dart';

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

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: AmbientGlassBackground(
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
