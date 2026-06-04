import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyle {
  static TextTheme textTheme(Color textColor) {
    return TextTheme(
      titleLarge: GoogleFonts.dmSans(
        fontSize: 20.sp,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 15.sp,
        color: textColor,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 13.sp,
        color: textColor,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
    );
  }

  static TextStyle monospace({
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.normal,
    double height = 1.4,
  }) {
    return GoogleFonts.robotoMono(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
    );
  }
}
