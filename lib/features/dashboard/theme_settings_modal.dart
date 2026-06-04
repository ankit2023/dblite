import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../theme/app_colors.dart';
import '../../theme/theme.dart';

class ThemeSettingsModal extends ConsumerWidget {
  const ThemeSettingsModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => const ThemeSettingsModal(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeState = ref.watch(themeProvider);
    final themeNotifier = ref.read(themeProvider.notifier);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBg : AppColors.lightBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
          SizedBox(height: 18.h),

          Text(
            'Theme Settings',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20.h),

          // Theme Mode Selectors
          Text(
            'Select Mode',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              color: themeState.primaryColor,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: _buildModeButton(
                  context,
                  title: 'System',
                  icon: Icons.brightness_auto_outlined,
                  isSelected: themeState.themeMode == ThemeMode.system,
                  onTap: () => themeNotifier.setThemeMode(ThemeMode.system),
                  isDark: isDark,
                  activeColor: themeState.primaryColor,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _buildModeButton(
                  context,
                  title: 'Light',
                  icon: Icons.light_mode_outlined,
                  isSelected: themeState.themeMode == ThemeMode.light,
                  onTap: () => themeNotifier.setThemeMode(ThemeMode.light),
                  isDark: isDark,
                  activeColor: themeState.primaryColor,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _buildModeButton(
                  context,
                  title: 'Dark',
                  icon: Icons.dark_mode_outlined,
                  isSelected: themeState.themeMode == ThemeMode.dark,
                  onTap: () => themeNotifier.setThemeMode(ThemeMode.dark),
                  isDark: isDark,
                  activeColor: themeState.primaryColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 24.h),

          // Primary Theme Color Selectors
          Text(
            'App Accent Color',
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              color: themeState.primaryColor,
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 48.h,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: AppColors.themeColors.length,
              itemBuilder: (context, index) {
                final color = AppColors.themeColors[index];
                final isSelected =
                    themeState.primaryColor.toARGB32() == color.toARGB32();

                return GestureDetector(
                  onTap: () => themeNotifier.setPrimaryColor(color),
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 6.w),
                    width: 38.r,
                    height: 38.r,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? (isDark ? Colors.white : Colors.black87)
                            : Colors.transparent,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  }

  Widget _buildModeButton(
    BuildContext context, {
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required Color activeColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.08)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.02)
                    : Colors.black.withValues(alpha: 0.02)),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? Colors.white10 : Colors.black12),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? activeColor
                  : (isDark ? Colors.white60 : Colors.black54),
              size: 20.r,
            ),
            SizedBox(height: 4.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? activeColor
                    : (isDark ? Colors.white60 : Colors.black87),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
