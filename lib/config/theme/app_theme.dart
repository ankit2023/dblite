import 'package:dblite/config/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

abstract final class AppTheme {
  static ThemeData getTheme({
    required Color primaryColor,
    required Brightness brightness,
  }) {
    // final isDark = brightness == Brightness.dark;

    return ThemeData(
      primaryColor: primaryColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        brightness: brightness,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: AppColors.white,
        surfaceTintColor: AppColors.white,
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: primaryColor,
        selectedIconTheme: IconThemeData(color: AppColors.white),
        unselectedIconTheme: IconThemeData(color: AppColors.white),
        selectedLabelStyle: TextStyle(color: AppColors.white),
        unselectedLabelStyle: TextStyle(color: AppColors.white),
        unselectedItemColor: AppColors.white,
        selectedItemColor: AppColors.white,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(double.infinity, 52.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          foregroundColor: AppColors.white,
        ),
      ),
    );
  }
}
