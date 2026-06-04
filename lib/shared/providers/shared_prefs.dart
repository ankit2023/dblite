import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize sharedPreferencesProvider in main.dart');
});

extension SharedPreferencesExtension on SharedPreferences {
  static const String _themeModeKey = 'dblite_theme_mode';
  static const String _primaryColorKey = 'dblite_primary_color';
  static const String _recentDatabasesKey = 'dblite_recent_databases';

  // Theme Mode
  ThemeMode getThemeMode() {
    final modeStr = getString(_themeModeKey);
    if (modeStr == null) return ThemeMode.system;
    return ThemeMode.values.firstWhere(
      (m) => m.name == modeStr,
      orElse: () => ThemeMode.system,
    );
  }

  Future<bool> setThemeMode(ThemeMode mode) {
    return setString(_themeModeKey, mode.name);
  }

  // Primary Color
  Color? getPrimaryColor() {
    final colorVal = getInt(_primaryColorKey);
    if (colorVal == null) return null;
    return Color(colorVal);
  }

  Future<bool> setPrimaryColor(Color color) {
    return setInt(_primaryColorKey, color.toARGB32());
  }

  // Recent Databases
  String? getRecentDatabases() {
    return getString(_recentDatabasesKey);
  }

  Future<bool> setRecentDatabases(String jsonString) {
    return setString(_recentDatabasesKey, jsonString);
  }

  // Query History
  String _getHistoryKey(String dbPath) {
    return 'dblite_history_${dbPath.hashCode}';
  }

  String? getQueryHistory(String dbPath) {
    return getString(_getHistoryKey(dbPath));
  }

  Future<bool> setQueryHistory(String dbPath, String jsonString) {
    return setString(_getHistoryKey(dbPath), jsonString);
  }

  Future<bool> removeQueryHistory(String dbPath) {
    return remove(_getHistoryKey(dbPath));
  }
}
