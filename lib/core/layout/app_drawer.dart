import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/config/theme/app_theme_provider.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';


class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  static const String privacyPolicyUrl =
      'https://sites.google.com/view/dbliteprivacypolicy/home';

  Future<void> _launchPrivacyPolicy() async {
    final uri = Uri.parse(privacyPolicyUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        MyToast.error("Could not open privacy policy URL.");
      }
    } catch (e) {
      MyToast.error("Failed to open link: $e");
    }
  }

  void _showAboutDialog(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          title: Row(
            children: [
              Image.asset(AppImages.dbliteIcon, width: 32.r, height: 32.r),
              Gap(12.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "DB Lite Studio",
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Version 2.0.0",
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "A modern, high-performance database management studio for SQLite, PostgreSQL, MySQL, and MongoDB directly on your mobile device.",
                style: GoogleFonts.outfit(fontSize: 13.sp, height: 1.4),
              ),
              Gap(16.h),
              Divider(height: 1, color: theme.dividerColor),
              Gap(12.h),
              Row(
                children: [
                  Icon(Icons.person_outline_rounded,
                      size: 18.sp, color: theme.primaryColor),
                  Gap(8.w),
                  Text(
                    "Developer: ",
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    "Ankit",
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: theme.primaryColor,
                    ),
                  ),
                ],
              ),
              Gap(8.h),
              Row(
                children: [
                  Icon(Icons.code_rounded,
                      size: 18.sp, color: theme.primaryColor),
                  Gap(8.w),
                  Text(
                    "Built with Flutter & Riverpod",
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref) {
    final themeState = ref.read(appThemeProvider);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Appearance",
                  style: GoogleFonts.outfit(fontSize: 16.sp, fontWeight: FontWeight.bold),
                ),
                Gap(12.h),
                RadioGroup<ThemeMode>(
                  groupValue: themeState.themeMode,
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(appThemeProvider.notifier).changeTheme(themeMode: mode);
                      Navigator.pop(context);
                    }
                  },
                  child: Column(
                    children: const [
                      RadioListTile<ThemeMode>(
                        title: Text("System Default"),
                        value: ThemeMode.system,
                      ),
                      RadioListTile<ThemeMode>(
                        title: Text("Dark Theme (Obsidian)"),
                        value: ThemeMode.dark,
                      ),
                      RadioListTile<ThemeMode>(
                        title: Text("Light Theme"),
                        value: ThemeMode.light,
                      ),
                    ],
                  ),
                ),
              ],

            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Drawer(
      child: Column(
        children: [
          // Drawer Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20.w,
              MediaQuery.of(context).padding.top + 20.h,
              20.w,
              20.h,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              border: Border(
                bottom: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.5),
                  width: 1.r,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: theme.primaryColor.withValues(alpha: 0.3),
                      width: 1.r,
                    ),
                  ),
                  child: Image.asset(AppImages.dbliteIcon,
                      width: 36.r, height: 36.r),
                ),
                Gap(12.h),
                Row(
                  children: [
                    Text(
                      "DB Lite Studio",
                      style: GoogleFonts.outfit(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Gap(8.w),
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        "v2.0",
                        style: GoogleFonts.outfit(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: theme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                Gap(4.h),
                Text(
                  "Universal Database Manager",
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Drawer Navigation Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text("Theme & Appearance"),
                  subtitle: const Text("Switch Dark / Light mode"),
                  onTap: () {
                    Navigator.pop(context);
                    _showThemePicker(context, ref);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text("Privacy Policy"),
                  subtitle: const Text("Open online policy"),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () {
                    Navigator.pop(context);
                    _launchPrivacyPolicy();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text("About App"),
                  subtitle: const Text("Developer: Ankit"),
                  onTap: () {
                    Navigator.pop(context);
                    _showAboutDialog(context);
                  },
                ),
              ],
            ),
          ),

          // Drawer Footer
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Text(
              "Developed by Ankit • DB Lite v2.0.0",
              style: GoogleFonts.outfit(
                fontSize: 11.sp,
                color: isDark ? Colors.grey[500] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ),

        ],
      ),
    );
  }
}
