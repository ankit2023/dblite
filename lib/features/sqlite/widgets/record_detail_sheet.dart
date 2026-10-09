import 'package:dblite/core/utils/my_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class RecordDetailSheet extends StatelessWidget {
  final String tableName;
  final Map<String, Object?> row;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const RecordDetailSheet({
    super.key,
    required this.tableName,
    required this.row,
    required this.onEdit,
    required this.onDelete,
  });

  static Future<void> show({
    required BuildContext context,
    required String tableName,
    required Map<String, Object?> row,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => RecordDetailSheet(
        tableName: tableName,
        row: row,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayEntries =
        row.entries.where((e) => e.key != '_rowid_').toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16.w,
          0,
          16.w,
          MediaQuery.of(context).viewInsets.bottom + 16.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(Icons.table_rows_rounded,
                      color: theme.primaryColor, size: 20.sp),
                ),
                Gap(10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Record Details",
                        style: GoogleFonts.outfit(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Table: $tableName",
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Gap(12.h),
            Divider(height: 1, color: theme.dividerColor),
            Gap(12.h),

            // Scrollable fields list
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: displayEntries.length,
                separatorBuilder: (context, index) => Gap(8.h),
                itemBuilder: (context, index) {
                  final entry = displayEntries[index];
                  final valStr = entry.value == null
                      ? "NULL"
                      : entry.value.toString();
                  final isNull = entry.value == null;

                  return Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF131B2E)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.5),
                        width: 1.r,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            entry.key,
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: theme.primaryColor,
                            ),
                          ),
                        ),
                        Gap(8.w),
                        Expanded(
                          flex: 5,
                          child: SelectableText(
                            valStr,
                            style: isNull
                                ? GoogleFonts.outfit(
                                    fontSize: 13.sp,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.red[300],
                                  )
                                : TextStyle(
                                    fontSize: 13.sp,
                                    color: isDark ? Colors.white : Colors.black87,
                                    fontFamily: "monospace",
                                  ),
                          ),
                        ),

                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: "Copy value",
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: valStr));
                            MyToast.success("Copied ${entry.key}");
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            Gap(16.h),
            // Action buttons: Edit & Delete
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent),
                    label: Text("Delete",
                        style: GoogleFonts.outfit(color: Colors.redAccent)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
                Gap(12.w),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onEdit();
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text("Edit Record"),
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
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
}
