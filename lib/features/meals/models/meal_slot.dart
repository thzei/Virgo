/// Role in Architecture: Domain Model (Meals Feature)
/// What it does: Defines the 5 daily MealSlot categories (Breakfast through Late Snack),
/// their display metadata, and time-of-day resolution logic.
library;

import 'package:flutter/material.dart';

/// 5-slot meal categories following Samsung Health style daily architecture.
enum MealSlot {
  breakfast('Breakfast', '06:00 - 10:30', Icons.wb_sunny_outlined),
  lunch('Lunch', '11:30 - 14:30', Icons.restaurant_outlined),
  afternoonSnack('Afternoon Snack', '15:00 - 17:30', Icons.coffee_outlined),
  dinner('Dinner', '18:30 - 21:00', Icons.dinner_dining_outlined),
  lateSnack('Late Snack', '21:30 - 02:00', Icons.nightlight_round_outlined);

  final String label;
  final String timeRange;
  final IconData icon;

  const MealSlot(this.label, this.timeRange, this.icon);

  /// Automatically resolves the active meal slot based on device current time.
  /// 06:00 - 10:59 -> breakfast
  /// 11:00 - 14:44 -> lunch
  /// 14:45 - 17:59 -> afternoonSnack
  /// 18:00 - 21:14 -> dinner
  /// 21:15 - 05:59 -> lateSnack
  static MealSlot fromTime(DateTime time) {
    final minuteOfDay = time.hour * 60 + time.minute;

    if (minuteOfDay >= 360 && minuteOfDay < 660) {
      // 06:00 - 10:59
      return MealSlot.breakfast;
    } else if (minuteOfDay >= 660 && minuteOfDay < 885) {
      // 11:00 - 14:44
      return MealSlot.lunch;
    } else if (minuteOfDay >= 885 && minuteOfDay < 1080) {
      // 14:45 - 17:59
      return MealSlot.afternoonSnack;
    } else if (minuteOfDay >= 1080 && minuteOfDay < 1275) {
      // 18:00 - 21:14
      return MealSlot.dinner;
    } else {
      // 21:15 - 23:59 or 00:00 - 05:59
      return MealSlot.lateSnack;
    }
  }

  /// Deserialization helper for database storage.
  static MealSlot fromKey(String? key) {
    if (key == null) return MealSlot.breakfast;
    final normalized = key.trim().toLowerCase();
    for (final slot in MealSlot.values) {
      if (slot.name.toLowerCase() == normalized ||
          slot.label.toLowerCase() == normalized) {
        return slot;
      }
    }
    return MealSlot.breakfast;
  }
}
