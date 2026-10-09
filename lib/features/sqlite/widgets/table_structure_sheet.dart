import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class TableStructureSheet extends StatelessWidget {
  final String tableName;
  final String? ddlSql;
  final List<ColumnInfo> columns;

  const TableStructureSheet({
    super.key,
    required this.tableName,
    this.ddlSql,
    required this.columns,
  });

  static Future<void> show(
    BuildContext context, {
    required String tableName,
    String? ddlSql,
    required List<ColumnInfo> columns,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TableStructureSheet(
        tableName: tableName,
        ddlSql: ddlSql,
        columns: columns,
      ),
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    MyToast.success("Copied $label to clipboard");
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final generatedSql = ddlSql ?? _generateFallbackDdl();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 20.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36.w,
              height: 4.h,
              margin: EdgeInsets.only(bottom: 12.h),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(7.r),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.schema_outlined,
                  size: 20.sp,
                  color: theme.primaryColor,
                ),
              ),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tableName,
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Table Structure & DDL (${columns.length} columns)",
                      style: GoogleFonts.outfit(
                        fontSize: 11.5.sp,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded),
                iconSize: 18.sp,
                tooltip: "Copy SQL DDL",
                onPressed: () => _copyToClipboard(generatedSql, "Table Schema SQL"),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                iconSize: 20.sp,
                tooltip: "Close",
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          Gap(12.h),
          const Divider(height: 1),

          // Scrollable Body
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: 14.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Section: SQL Definition Code Block
                  Row(
                    children: [
                      Text(
                        "CREATE TABLE Statement",
                        style: GoogleFonts.outfit(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[500],
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _copyToClipboard(generatedSql, "Schema SQL"),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                          child: Row(
                            children: [
                              Icon(Icons.copy_rounded, size: 12.sp, color: theme.primaryColor),
                              Gap(4.w),
                              Text(
                                "Copy",
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Gap(6.h),

                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.3),
                        width: 0.8.r,
                      ),
                    ),
                    child: SelectableText(
                      generatedSql,
                      style: TextStyle(
                        fontFamily: "monospace",
                        fontSize: 12.5.sp,
                        height: 1.4,
                        color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B),
                      ),
                    ),
                  ),

                  Gap(16.h),

                  // Section: Columns Breakdown
                  Text(
                    "Columns (${columns.length})",
                    style: GoogleFonts.outfit(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[500],
                    ),
                  ),
                  Gap(8.h),

                  ...columns.map((col) => _buildColumnTile(col, theme, isDark)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnTile(ColumnInfo col, ThemeData theme, bool isDark) {
    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.6) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.25),
          width: 0.8.r,
        ),
      ),
      child: Row(
        children: [
          // Column Name
          Expanded(
            child: Row(
              children: [
                Text(
                  col.name,
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (col.isPrimaryKey) ...[
                  Gap(6.w),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                    child: Text(
                      "PK",
                      style: GoogleFonts.outfit(
                        fontSize: 9.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber[800],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Badges: Type & Constraints
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5.r),
            ),
            child: Text(
              col.type,
              style: TextStyle(
                fontFamily: "monospace",
                fontSize: 10.5.sp,
                fontWeight: FontWeight.bold,
                color: theme.primaryColor,
              ),
            ),
          ),

          if (col.notNull) ...[
            Gap(6.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Text(
                "NOT NULL",
                style: GoogleFonts.outfit(
                  fontSize: 9.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange[800],
                ),
              ),
            ),
          ],

          if (col.defaultValue != null) ...[
            Gap(6.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 80.w),
              child: Text(
                "def: ${col.defaultValue}",
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 10.sp,
                  color: Colors.grey[500],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _generateFallbackDdl() {
    final buffer = StringBuffer();
    buffer.writeln('CREATE TABLE "$tableName" (');
    for (int i = 0; i < columns.length; i++) {
      final col = columns[i];
      buffer.write('  "${col.name}" ${col.type}');
      if (col.isPrimaryKey) buffer.write(' PRIMARY KEY');
      if (col.notNull) buffer.write(' NOT NULL');
      if (col.defaultValue != null) buffer.write(' DEFAULT ${col.defaultValue}');
      if (i < columns.length - 1) buffer.write(',');
      buffer.writeln();
    }
    buffer.write(');');
    return buffer.toString();
  }
}
