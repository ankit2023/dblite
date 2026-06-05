import 'dart:async';

import 'package:dblite/config/theme/app_theme_state.dart';
import 'package:dblite/core/extensions/app_storage_preference.dart';
import 'package:dblite/core/utils/shared_preference_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppThemeProvider extends Notifier<AppThemeState> {
  @override
  AppThemeState build() {
    final pref = ref.read(sharedPreferenceProvider);
    return pref.getAppTheme();
  }

  void changeTheme({ThemeMode? themeMode, Color? primaryColor}) {
    state = state.copyWith(themeMode: themeMode, primaryColor: primaryColor);
    unawaited(ref.read(sharedPreferenceProvider).setAppTheme(state));
  }
}

final appThemeProvider = NotifierProvider<AppThemeProvider, AppThemeState>(
  AppThemeProvider.new,
);
