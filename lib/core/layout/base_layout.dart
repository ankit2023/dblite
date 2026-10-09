import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/layout/custom_bottom_navbar.dart';
import 'package:dblite/core/layout/theme_appearance_sheet.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/core/services/file_intent_service.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class BaseLayout extends ConsumerStatefulWidget {
  const BaseLayout({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BaseLayout> createState() => _BaseLayoutState();
}

class _BaseLayoutState extends ConsumerState<BaseLayout> {
  final currentIndexNotifier = ValueNotifier<int>(0);

  static const String _privacyPolicyUrl =
      'https://sites.google.com/view/dbliteprivacypolicy/home';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dbHistoryProvider.notifier).getDbHistories();
      FileIntentService.instance.initialize(
        onFileReceived: (dbName, dbPath) {
          ref
              .read(sqliteDbProvider.notifier)
              .openDatabaseWithNameAndPath(dbName: dbName, dbPath: dbPath);
        },
      );
    });
  }

  void _onBottomNavTap(int index) {
    currentIndexNotifier.value = index;
    if (index == 0) context.goToHome();
    if (index == 1) context.goToDocs();
  }

  Future<void> _launchPrivacyPolicy() async {
    final uri = Uri.parse(_privacyPolicyUrl);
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
                  Icon(
                    Icons.person_outline_rounded,
                    size: 18.sp,
                    color: theme.primaryColor,
                  ),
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
                  Icon(
                    Icons.code_rounded,
                    size: 18.sp,
                    color: theme.primaryColor,
                  ),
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

  void _showThemePicker(BuildContext context) {
    ThemeAppearanceSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sqliteDbProvider, (previous, next) {
      if (next.openSqlEditor && !(previous?.openSqlEditor ?? false)) {
        context.goToSqlite();
      }
    });

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: ValueListenableBuilder<int>(
          valueListenable: currentIndexNotifier,
          builder: (context, currentIndex, child) {
            final isDocs = currentIndex == 1;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(5.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Image.asset(
                    AppImages.dbliteIcon,
                    width: 22.r,
                    height: 22.r,
                  ),
                ),
                Gap(8.w),
                Text(
                  isDocs ? "SQL Reference" : "DB Lite",
                  style: GoogleFonts.outfit(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: "More Options",
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r),
            ),
            onSelected: (value) {
              if (value == 'theme') {
                _showThemePicker(context);
              } else if (value == 'privacy') {
                _launchPrivacyPolicy();
              } else if (value == 'about') {
                _showAboutDialog(context);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      size: 20.sp,
                      color: theme.primaryColor,
                    ),
                    Gap(12.w),
                    Text(
                      "Theme & Appearance",
                      style: GoogleFonts.outfit(fontSize: 13.sp),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'privacy',
                child: Row(
                  children: [
                    Icon(
                      Icons.privacy_tip_outlined,
                      size: 20.sp,
                      color: theme.primaryColor,
                    ),
                    Gap(12.w),
                    Text(
                      "Privacy Policy",
                      style: GoogleFonts.outfit(fontSize: 13.sp),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'about',
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 20.sp,
                      color: theme.primaryColor,
                    ),
                    Gap(12.w),
                    Text(
                      "About App",
                      style: GoogleFonts.outfit(fontSize: 13.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap(6.w),
        ],
      ),
      body: widget.child,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<int>(
              valueListenable: currentIndexNotifier,
              builder: (context, currentIndex, child) {
                return CustomBottomNavbar(
                  currentIndex: currentIndex,
                  onTap: _onBottomNavTap,
                );
              },
            ),
            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }
}
