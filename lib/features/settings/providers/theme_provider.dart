/// Role in Architecture: State Management (Riverpod — Settings Feature)
/// What it does: Persists and broadcasts the user's selected theme mode
/// (Obsidian Dark, Warm Light, or System) using SharedPreferences.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kThemeModeKey = 'virgo_theme_mode';

enum AppThemeMode {
  amoledDark,
  cleanLight,
  system;

  ThemeMode get materialThemeMode {
    switch (this) {
      case AppThemeMode.amoledDark:
        return ThemeMode.dark;
      case AppThemeMode.cleanLight:
        return ThemeMode.light;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  String get label {
    switch (this) {
      case AppThemeMode.amoledDark:
        return 'Obsidian Dark';
      case AppThemeMode.cleanLight:
        return 'Warm Light';
      case AppThemeMode.system:
        return 'System';
    }
  }
}

/// Manages [AppThemeMode] state so any widget watching [themeModeProvider] rebuilds on theme toggle.
class ThemeModeNotifier extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() {
    _loadThemeMode();
    return AppThemeMode.amoledDark;
  }

  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIndex = prefs.getInt(_kThemeModeKey);
      if (savedIndex != null &&
          savedIndex >= 0 &&
          savedIndex < AppThemeMode.values.length) {
        state = AppThemeMode.values[savedIndex];
      }
    } catch (_) {}
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kThemeModeKey, mode.index);
    } catch (_) {}
  }

  Future<void> toggleDarkLight(bool isCurrentlyDark) async {
    final nextMode =
        isCurrentlyDark ? AppThemeMode.cleanLight : AppThemeMode.amoledDark;
    await setThemeMode(nextMode);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, AppThemeMode>(ThemeModeNotifier.new);
