import 'package:dblite/config/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTheme {
  static ThemeData getTheme({
    required Color primaryColor,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;
    final surfaceColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final containerColor = isDark
        ? AppColors.darkSurfaceContainer
        : AppColors.lightSurfaceContainer;
    final borderColor = isDark
        ? AppColors.darkBorder.withValues(alpha: 0.5)
        : AppColors.lightBorder;

    final baseTextTheme = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    final outfitTextTheme = GoogleFonts.outfitTextTheme(baseTextTheme);

    final outfitFamily = GoogleFonts.outfit().fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: surfaceColor,
      dividerColor: borderColor,
      fontFamily: outfitFamily,
      fontFamilyFallback: outfitFamily != null ? [outfitFamily] : null,
      textTheme: outfitTextTheme,
      primaryTextTheme: outfitTextTheme,
      typography: Typography.material2021(
        black: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme),
        white: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
      ),

      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        brightness: brightness,
        surface: surfaceColor,
        surfaceContainer: containerColor,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: isDark ? AppColors.white : AppColors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: scaffoldBg,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
        ),
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18.sp,
          fontWeight: FontWeight.w700,
          color: isDark ? AppColors.white : AppColors.black,
          letterSpacing: -0.3,
        ),
      ),

      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(color: borderColor, width: 1.r),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
          backgroundColor: primaryColor,
          foregroundColor: AppColors.white,
          textStyle: GoogleFonts.outfit(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
          side: BorderSide(color: borderColor),
          textStyle: GoogleFonts.outfit(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: containerColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide(color: primaryColor, width: 1.5.r),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: containerColor,
        selectedColor: primaryColor,
        disabledColor: AppColors.grey,
        secondarySelectedColor: primaryColor,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        labelStyle: GoogleFonts.outfit(
          color: isDark ? AppColors.white70 : AppColors.black87,
          fontSize: 13.sp,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: GoogleFonts.outfit(
          color: AppColors.white,
          fontWeight: FontWeight.w600,
        ),
        brightness: brightness,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
          side: BorderSide(color: borderColor, width: 1.r),
        ),
      ),

      dialogTheme: DialogThemeData(
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18.sp,
          fontWeight: FontWeight.bold,
          color: isDark ? AppColors.white : AppColors.black,
        ),
        contentTextStyle: GoogleFonts.outfit(
          fontSize: 14.sp,
          color: isDark ? AppColors.white70 : AppColors.black87,
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: primaryColor,
        unselectedLabelColor: isDark ? AppColors.white60 : AppColors.black54,
        indicatorColor: primaryColor,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: GoogleFonts.outfit(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.outfit(
          fontSize: 14.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
