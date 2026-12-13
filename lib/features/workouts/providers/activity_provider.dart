/// Role in Architecture: State Management (Riverpod — Workouts Feature)
/// What it does: Exposes reactive FutureProviders for the SQLite Activity Library,
/// distinct workout categories (built-in plus custom), and recently logged workouts.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../models/activity.dart';

/// Provider exposing all activities from SQLite (seeded + custom).
final activityProvider = FutureProvider<List<Activity>>((ref) async {
  await DatabaseHelper.instance.seedDefaultData();
  return await DatabaseHelper.instance.getAllActivities();
});

/// Provider exposing all distinct workout categories from SQLite.
final activityCategoriesProvider = FutureProvider<List<String>>((ref) async {
  // Watching activityProvider keeps category chips synced after adding/editing exercises.
  ref.watch(activityProvider);
  return await DatabaseHelper.instance.getDistinctActivityCategories();
});

/// Provider exposing up to 10 distinct recently logged workout movements.
final recentActivitiesProvider = FutureProvider<List<Activity>>((ref) async {
  return await DatabaseHelper.instance.getRecentActivities(limit: 10);
});
