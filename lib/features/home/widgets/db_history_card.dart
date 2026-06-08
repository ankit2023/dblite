import 'package:dblite/core/utils/app_images.dart';
import 'package:dblite/features/home/models/db_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class DbHistoryCard extends StatelessWidget {
  const DbHistoryCard({super.key, required this.dbHistory});

  final DbHistory dbHistory;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.fromLTRB(16.w, 6.h, 0.w, 6.h),
      leading: Image.asset(AppImages.sqlite, width: 32.r, height: 32.r),
      title: Text(dbHistory.dbName),
      subtitle: Text(dbHistory.dbPath ?? 'Unknown'),
      trailing: PopupMenuButton(
        itemBuilder: _itemBuilder,
        position: PopupMenuPosition.under,
      ),
    );
  }

  List<PopupMenuEntry<dynamic>> _itemBuilder(BuildContext context) {
    return [PopupMenuItem(child: Text("Delete"))];
  }
}
