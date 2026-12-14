/// Role in Architecture: State Management (Riverpod — Settings Feature)
/// What it does: Persists and broadcasts the user's selected theme mode
/// (Dark, Light, or System) and global Haptic Feedback preference.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_haptics.dart';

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
        return 'Dark';
      case AppThemeMode.cleanLight:
        return 'Light';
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

/// Manages the global tactile Haptic Feedback toggle backed by [AppHaptics].
class HapticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    _syncFromStorage();
    return AppHaptics.isEnabled;
  }

  Future<void> _syncFromStorage() async {
    await AppHaptics.ensureInitialized();
    state = AppHaptics.isEnabled;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    await AppHaptics.setEnabled(enabled);
    if (enabled) {
      await AppHaptics.light();
    }
  }
}

final hapticsEnabledProvider =
    NotifierProvider<HapticsEnabledNotifier, bool>(HapticsEnabledNotifier.new);
