import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/layout/theme_config_button.dart';
import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/core/widgets/custom_menu_item_tile.dart';
import 'package:dblite/features/database/widgets/create_database_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(AppImages.dbliteIcon, width: 32.r, height: 32.r),
            Gap(12.w),
            Expanded(child: const Text("DB Lite")),
          ],
        ),
        actions: [ThemeConfigButton()],
      ),

      floatingActionButton: PopupMenuButton(
        itemBuilder: _itemBuilder,
        tooltip: "Menu",
        offset: Offset(-28.w, -130.h),
        icon: Icon(Icons.add, size: 28.sp),
        style: IconButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: AppColors.white,
          fixedSize: Size(56.r, 56.r),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
      ),
    );
  }

  List<PopupMenuEntry<dynamic>> _itemBuilder(BuildContext context) {
    return [
      PopupMenuItem(
        onTap: () {
          showCreateDatabaseSheet(context);
        },
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        child: CustomMenuItemTile(
          title: "New DB",
          subtitle: "Create a new database",
          iconData: Icons.add_circle_outline_rounded,
        ),
      ),
      const PopupMenuDivider(height: 1),
      PopupMenuItem(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        child: CustomMenuItemTile(
          title: "Open DB",
          subtitle: "Open an existing database",
          iconData: Icons.folder_open_rounded,
        ),
      ),
    ];
  }
}
