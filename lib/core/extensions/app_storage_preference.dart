import 'dart:convert';

import 'package:dblite/config/theme/app_theme_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

extension AppStoragePreference on SharedPreferences {
  Future<void> setAppTheme(AppThemeState theme) async {
    await setString('app_theme', jsonEncode(theme.toMap()));
  }

  AppThemeState getAppTheme() {
    final jsonString = getString('app_theme');
    return AppThemeState.fromMap(jsonDecode(jsonString ?? "{}"));
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    await setBool('completed_onboarding', completed);
  }

  bool isOnboardingCompleted() {
    return getBool('completed_onboarding') ?? false;
  }
}
