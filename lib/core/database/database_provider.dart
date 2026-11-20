/// Role in Architecture: Data Layer / Dependency Injection
/// What it does: Exposes the singleton DatabaseHelper via a Riverpod Provider so
/// notifiers and services can access SQLite cleanly without tight UI coupling.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database_helper.dart';

/// Provides the shared offline [DatabaseHelper] instance across Riverpod providers.
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper.instance;
});
