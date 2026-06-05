import 'package:dblite/config/theme/app_colors.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class AppThemeState extends Equatable {
  final Color primaryColor;
  final ThemeMode themeMode;

  const AppThemeState({
    this.primaryColor = AppColors.indigoAccent,
    this.themeMode = ThemeMode.system,
  });

  @override
  List<Object> get props => [primaryColor, themeMode];

  AppThemeState copyWith({Color? primaryColor, ThemeMode? themeMode}) {
    return AppThemeState(
      primaryColor: primaryColor ?? this.primaryColor,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'primaryColor': primaryColor.toARGB32(),
      'themeMode': themeMode.index,
    };
  }

  factory AppThemeState.fromMap(Map<String, dynamic> map) {
    return AppThemeState(
      primaryColor: map['primaryColor'] != null
          ? Color(map['primaryColor'])
          : AppColors.indigoAccent,
      themeMode: ThemeMode.values[map['themeMode'] ?? 0],
    );
  }
}
