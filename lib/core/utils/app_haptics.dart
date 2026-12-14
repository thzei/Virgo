/// Role in Architecture: Core Utility / Tactile Haptic Engine
/// What it does: Triggers reliable hardware vibration on Android via the native
/// `virgo/haptics` MethodChannel (bypassing disabled OEM touch-feedback settings
/// when the Vibrator motor is available) with safe iOS/test fallbacks and
/// persistent user preference storage.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized haptic feedback helper honoring the Settings Haptic Feedback toggle.
class AppHaptics {
  AppHaptics._();

  static const MethodChannel _channel = MethodChannel('virgo/haptics');
  static const String _prefsKey = 'virgo_haptics_enabled';

  static bool _enabled = true;

  /// Whether tactile haptics are currently enabled by the user.
  static bool get isEnabled => _enabled;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  /// Loads the saved haptic preference during app startup.
  static Future<void> ensureInitialized() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefsKey) ?? true;
    } catch (_) {
      _enabled = true;
    }
  }

  /// Updates and persists the haptic preference in [SharedPreferences].
  static Future<void> setEnabled(bool value) async {
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {}
  }

  /// Crisp light tick for tab hops, pills, chips, and segmented controls.
  static Future<void> selection() => _trigger('selection');

  /// Tactile click for quick-logging, drag-release commits, and theme toggles.
  static Future<void> light() => _trigger('light');

  /// Noticeable confirmation pulse for swipe-to-remove and destructive clears.
  static Future<void> medium() => _trigger('medium');

  static Future<void> _trigger(String type) async {
    if (!_enabled || _isTestBinding) return;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final ok = await _channel.invokeMethod<bool>('trigger', <String, String>{
          'type': type,
        });
        if (ok == true) return;
      } catch (_) {
        // Fall back to Flutter's HapticFeedback if native channel is unavailable.
      }
    }

    try {
      switch (type) {
        case 'light':
          await HapticFeedback.lightImpact();
        case 'medium':
        case 'heavy':
          await HapticFeedback.mediumImpact();
        default:
          await HapticFeedback.selectionClick();
      }
    } catch (_) {}
  }
}
