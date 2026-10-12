import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/config/theme/app_theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class ThemeConfigButton extends StatelessWidget {
  const ThemeConfigButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        showModalBottomSheet(
          context: context,
          useRootNavigator: true,
          showDragHandle: true,
          scrollControlDisabledMaxHeightRatio: 1,
          builder: (context) {
            return _ThemeConfigBottomSheet();
          },
        );
      },
      icon: Icon(Icons.color_lens),
    );
  }
}

class _ThemeConfigBottomSheet extends ConsumerWidget {
  const _ThemeConfigBottomSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.primaryColors;

    final appTheme = ref.watch(appThemeProvider);
    final appThemeNotifier = ref.watch(appThemeProvider.notifier);
    final selectedThemeMode = appTheme.themeMode;
    final selectedPrimaryColor = appTheme.primaryColor;

    return SingleChildScrollView(
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Theme",
                    style: GoogleFonts.outfit(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  Gap(10.h),

                  Row(
                    children: [
                      Expanded(
                        child: _ThemeModeTile(
                          icon: Icons.settings_suggest_rounded,
                          label: "System",
                          selected: selectedThemeMode == ThemeMode.system,
                          onTap: () {
                            appThemeNotifier.changeTheme(
                              themeMode: ThemeMode.system,
                            );
                          },
                        ),
                      ),
                      Gap(12.w),
                      Expanded(
                        child: _ThemeModeTile(
                          icon: Icons.light_mode_rounded,
                          label: "Light",
                          selected: selectedThemeMode == ThemeMode.light,
                          onTap: () {
                            appThemeNotifier.changeTheme(
                              themeMode: ThemeMode.light,
                            );
                          },
                        ),
                      ),
                      Gap(12.w),
                      Expanded(
                        child: _ThemeModeTile(
                          icon: Icons.dark_mode_rounded,
                          label: "Dark",
                          selected: selectedThemeMode == ThemeMode.dark,
                          onTap: () {
                            appThemeNotifier.changeTheme(
                              themeMode: ThemeMode.dark,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Gap(32.h),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Text(
                "Accent Color",
                style: GoogleFonts.outfit(fontSize: 16.sp, fontWeight: FontWeight.w600),
              ),
            ),

            Gap(16.h),

            SizedBox(
              height: 54.w,
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                scrollDirection: Axis.horizontal,
                itemCount: colors.length,
                itemBuilder: (context, index) {
                  final color = colors[index];
                  final isSelected = color == selectedPrimaryColor;

                  return InkWell(
                    borderRadius: BorderRadius.circular(100.r),
                    onTap: () {
                      appThemeNotifier.changeTheme(primaryColor: color);
                    },
                    child: Padding(
                      padding: EdgeInsets.only(right: 10.w),
                      child: Container(
                        width: 54.w,
                        height: 54.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          border: Border.all(
                            color: isSelected
                                ? Colors.white
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 20.sp,
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),

            Gap(32.h),
          ],
        ),
      ),
    );
  }
}

class _ThemeModeTile extends StatelessWidget {
  const _ThemeModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(vertical: 18.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          color: selected
              ? colorScheme.primary.withValues(alpha: 0.12)
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
          border: Border.all(
            color: selected ? colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 26.sp,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            Gap(8.h),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                color: selected ? colorScheme.primary : colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
