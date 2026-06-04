import 'package:dblite/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../database_explorer/schema_models.dart';

class CrudFormFields extends StatelessWidget {
  final List<ColumnSchemaModel> columns;
  final Map<String, Object?>? initialRow;
  final Map<String, TextEditingController> controllers;
  final Map<String, bool> nullFlags;
  final void Function(String colName, bool isNull) onNullToggle;

  const CrudFormFields({
    super.key,
    required this.columns,
    required this.initialRow,
    required this.controllers,
    required this.nullFlags,
    required this.onNullToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: columns.map((col) {
        final isEditMode = initialRow != null;
        final isAutoIncrementPk =
            col.isPrimaryKey &&
            col.type.contains('INT') &&
            !isEditMode; // typical SQLite autoincrement pattern on inserts

        final controller = controllers[col.name];
        final isNull = nullFlags[col.name] ?? false;

        if (controller == null) return const SizedBox.shrink();

        return Padding(
          padding: EdgeInsets.only(bottom: 18.h),
          child: Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.01)
                  : Colors.black.withValues(alpha: 0.01),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.04),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Field Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          col.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.sp,
                            color: col.isPrimaryKey
                                ? AppTheme.primaryColor
                                : null,
                          ),
                        ),
                        if (col.isPrimaryKey) ...[
                          SizedBox(width: 4.w),
                          Icon(
                            Icons.key,
                            size: 12.r,
                            color: AppTheme.warningColor,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      col.type,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.sp,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),

                // Auto-increment placeholder
                if (isAutoIncrementPk)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.02)
                          : Colors.black.withValues(alpha: 0.02),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    child: Text(
                      'Auto-incrementing ID (Integer PRIMARY KEY)',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 12.sp,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Form Input field
                      Expanded(
                        child: TextFormField(
                          controller: controller,
                          enabled: !isNull,
                          keyboardType: _getKeyboardType(col.type),
                          maxLines: col.type.contains('TEXT') ? null : 1,
                          decoration: InputDecoration(
                            hintText: isNull
                                ? 'NULL'
                                : (col.defaultValue != null
                                      ? 'Default: ${col.defaultValue}'
                                      : 'Enter ${col.type.toLowerCase()}'),
                            fillColor: isNull
                                ? (isDark
                                      ? Colors.white10
                                      : Colors.black.withValues(alpha: 0.04))
                                : null,
                          ),
                          validator: (value) {
                            if (isNull) return null;
                            if (col.notNull &&
                                (value == null || value.trim().isEmpty) &&
                                col.defaultValue == null) {
                              return 'Field cannot be empty (NOT NULL constraint)';
                            }
                            if (value != null && value.isNotEmpty) {
                              if (col.type.contains('INT') &&
                                  int.tryParse(value) == null) {
                                return 'Must be a valid integer';
                              }
                              if ((col.type.contains('REAL') ||
                                      col.type.contains('NUM')) &&
                                  double.tryParse(value) == null) {
                                return 'Must be a valid numeric/real';
                              }
                            }
                            return null;
                          },
                        ),
                      ),

                      // Null toggle checkbox
                      if (!col.notNull) ...[
                        SizedBox(width: 12.w),
                        Column(
                          children: [
                            Text(
                              'Set NULL',
                              style: TextStyle(
                                fontSize: 9.sp,
                                color: isDark ? Colors.white38 : Colors.black45,
                              ),
                            ),
                            SizedBox(
                              height: 24.r,
                              width: 24.r,
                              child: Checkbox(
                                value: isNull,
                                onChanged: (val) {
                                  if (val != null) {
                                    onNullToggle(col.name, val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  TextInputType _getKeyboardType(String sqliteType) {
    final t = sqliteType.toUpperCase();
    if (t.contains('INT')) {
      return TextInputType.number;
    }
    if (t.contains('REAL') ||
        t.contains('NUM') ||
        t.contains('DOUBLE') ||
        t.contains('FLOAT')) {
      return const TextInputType.numberWithOptions(decimal: true, signed: true);
    }
    return TextInputType.multiline;
  }
}
