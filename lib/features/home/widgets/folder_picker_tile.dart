import 'package:dblite/core/widgets/custom_explorer/custom_explorer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class FolderPickerTile extends StatelessWidget {
  const FolderPickerTile({
    super.key,
    required this.onSelect,
    required this.selectedPath,
  });

  final void Function(String path) onSelect;
  final String selectedPath;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final path = await showCustomExplorer(
          context: context,
          onlyFolder: true,
          initialPath: selectedPath,
        );
        if (path != null) {
          onSelect(path);
        }
      },
      borderRadius: BorderRadius.circular(12.r),
      child: Padding(
        padding: EdgeInsets.all(8.0).r,
        child: Row(
          children: [
            Icon(
              Icons.folder,
              color: Theme.of(context).primaryColor,
              size: 38.sp,
            ),
            Gap(12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Select File Location",
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Gap(2.h),
                  Text(
                    selectedPath,
                    style: GoogleFonts.outfit(
                      fontSize: 11.sp,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Gap(12.w),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Theme.of(context).primaryColor,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }
}
