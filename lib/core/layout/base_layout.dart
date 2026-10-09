import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/layout/app_drawer.dart';
import 'package:dblite/core/layout/custom_bottom_navbar.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/core/services/file_intent_service.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import 'package:google_fonts/google_fonts.dart';

class BaseLayout extends ConsumerStatefulWidget {
  const BaseLayout({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BaseLayout> createState() => _BaseLayoutState();
}

class _BaseLayoutState extends ConsumerState<BaseLayout> {
  final currentIndexNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dbHistoryProvider.notifier).getDbHistories();
      FileIntentService.instance.initialize(
        onFileReceived: (dbName, dbPath) {
          ref.read(sqliteDbProvider.notifier).openDatabaseWithNameAndPath(
                dbName: dbName,
                dbPath: dbPath,
              );
        },
      );
    });
  }

  void _onBottomNavTap(int index) {
    currentIndexNotifier.value = index;
    if (index == 0) context.goToHome();
    if (index == 1) context.goToDocs();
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
      drawer: const AppDrawer(),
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
                  child: Image.asset(AppImages.dbliteIcon,
                      width: 22.r, height: 22.r),
                ),
                Gap(8.w),
                Text(
                  isDocs ? "SQL Reference" : "DB Lite Studio",
                  style: GoogleFonts.outfit(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (!isDocs) ...[
                  Gap(6.w),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Text(
                      "v2.0",
                      style: GoogleFonts.outfit(
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w700,
                        color: theme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: "Open Menu",
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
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

