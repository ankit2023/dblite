import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/config/theme/app_theme_provider.dart';
import 'package:dblite/core/layout/custom_color_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class ThemeAppearanceSheet extends ConsumerStatefulWidget {
  const ThemeAppearanceSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => const ThemeAppearanceSheet(),
    );
  }

  @override
  ConsumerState<ThemeAppearanceSheet> createState() =>
      _ThemeAppearanceSheetState();
}

class _ThemeAppearanceSheetState extends ConsumerState<ThemeAppearanceSheet> {
  static const List<Color> _curatedColors = [
    Color(0xFF6366F1), // Indigo Electric (Default)
    Color(0xFF06B6D4), // Cyber Cyan
    Color(0xFF10B981), // Emerald Aurora
    Color(0xFF8B5CF6), // Royal Violet
    Color(0xFFF43F5E), // Sunset Crimson
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFFF59E0B), // Amber Glow
    Color(0xFF14B8A6), // Deep Teal
    Color(0xFFEC4899), // Neon Pink
    Color(0xFF2563EB), // Royal Blue
    Color(0xFFEA580C), // Vivid Orange
    Color(0xFF64748B), // Slate Studio
  ];

  Future<void> _showCustomColorPicker(
    BuildContext context,
    Color currentColor,
  ) async {
    final pickedColor = await CustomColorPickerSheet.show(
      context: context,
      initialColor: currentColor,
    );
    if (pickedColor != null && mounted) {
      ref
          .read(appThemeProvider.notifier)
          .changeTheme(primaryColor: pickedColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(appThemeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(7.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.palette_outlined,
                    color: theme.primaryColor,
                    size: 20.sp,
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Theme & Appearance",
                        style: GoogleFonts.outfit(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Customize display mode and accent color",
                        style: GoogleFonts.outfit(
                          fontSize: 11.sp,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Gap(22.h),

            // Mode Section Title
            Text(
              "Theme Mode",
              style: GoogleFonts.outfit(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: theme.primaryColor,
              ),
            ),
            Gap(10.h),

            // Theme Mode Selector Cards
            Row(
              children: [
                _buildModeCard(
                  context: context,
                  label: "System",
                  icon: Icons.brightness_auto_rounded,
                  mode: ThemeMode.system,
                  isSelected: themeState.themeMode == ThemeMode.system,
                  onTap: () {
                    ref
                        .read(appThemeProvider.notifier)
                        .changeTheme(themeMode: ThemeMode.system);
                  },
                ),
                Gap(10.w),
                _buildModeCard(
                  context: context,
                  label: "Dark",
                  icon: Icons.dark_mode_rounded,
                  mode: ThemeMode.dark,
                  isSelected: themeState.themeMode == ThemeMode.dark,
                  onTap: () {
                    ref
                        .read(appThemeProvider.notifier)
                        .changeTheme(themeMode: ThemeMode.dark);
                  },
                ),
                Gap(10.w),
                _buildModeCard(
                  context: context,
                  label: "Light",
                  icon: Icons.light_mode_rounded,
                  mode: ThemeMode.light,
                  isSelected: themeState.themeMode == ThemeMode.light,
                  onTap: () {
                    ref
                        .read(appThemeProvider.notifier)
                        .changeTheme(themeMode: ThemeMode.light);
                  },
                ),
              ],
            ),

            Gap(20.h),

            // Primary Color Section Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Primary Accent Color",
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: theme.primaryColor,
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      _showCustomColorPicker(context, themeState.primaryColor),
                  icon: const Icon(Icons.colorize_rounded, size: 14),
                  label: const Text("Custom"),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Gap(10.h),

            // Color Palette Swatches
            Wrap(
              spacing: 12.w,
              runSpacing: 12.h,
              children: [
                ..._curatedColors.map((color) {
                  final isSelected =
                      themeState.primaryColor.toARGB32() == color.toARGB32();
                  return InkWell(
                    onTap: () {
                      ref
                          .read(appThemeProvider.notifier)
                          .changeTheme(primaryColor: color);
                    },
                    borderRadius: BorderRadius.circular(22.r),
                    child: Container(
                      width: 42.r,
                      height: 42.r,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.transparent,
                          width: isSelected ? 2.5.r : 0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(
                              alpha: isSelected ? 0.45 : 0.25,
                            ),
                            blurRadius: isSelected ? 8 : 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isSelected
                          ? const Center(
                              child: Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            )
                          : null,
                    ),
                  );
                }),
                // Custom Color swatch circle
                InkWell(
                  onTap: () =>
                      _showCustomColorPicker(context, themeState.primaryColor),
                  borderRadius: BorderRadius.circular(22.r),
                  child: Container(
                    width: 42.r,
                    height: 42.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.dividerColor,
                        width: 1.5.r,
                      ),
                      color: isDark
                          ? AppColors.darkSurfaceContainer
                          : AppColors.lightSurfaceContainer,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.colorize_rounded,
                        size: 18.sp,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String label,
    required IconData icon,
    required ThemeMode mode,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 12.h),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.primaryColor.withValues(alpha: 0.12)
                : (isDark
                      ? AppColors.darkSurfaceContainer
                      : AppColors.lightSurfaceContainer),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isSelected
                  ? theme.primaryColor
                  : theme.dividerColor.withValues(alpha: 0.6),
              width: isSelected ? 1.5.r : 1.r,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 22.sp,
                color: isSelected
                    ? theme.primaryColor
                    : (isDark ? Colors.grey[400] : Colors.grey[600]),
              ),
              Gap(6.h),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? theme.primaryColor
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
