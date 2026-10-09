import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class RecordFormSheet extends StatefulWidget {

  final String tableName;
  final List<String> columns;
  final Map<String, Object?>? initialValues;
  final Future<bool> Function(Map<String, Object?> values) onSave;
  final bool isEdit;

  const RecordFormSheet({
    super.key,
    required this.tableName,
    required this.columns,
    this.initialValues,
    required this.onSave,
    this.isEdit = false,
  });

  static Future<void> show({
    required BuildContext context,
    required String tableName,
    required List<String> columns,
    Map<String, Object?>? initialValues,
    required Future<bool> Function(Map<String, Object?> values) onSave,
    bool isEdit = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => RecordFormSheet(
        tableName: tableName,
        columns: columns,
        initialValues: initialValues,
        onSave: onSave,
        isEdit: isEdit,
      ),
    );
  }

  @override
  State<RecordFormSheet> createState() => _RecordFormSheetState();
}

class _RecordFormSheetState extends State<RecordFormSheet> {
  final Map<String, TextEditingController> _controllers = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    for (final col in widget.columns) {
      if (col == '_rowid_') continue;
      final val = widget.initialValues?[col];
      _controllers[col] = TextEditingController(
        text: val == null ? '' : val.toString(),
      );
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => _isLoading = true);
    final values = <String, Object?>{};
    _controllers.forEach((col, controller) {
      final text = controller.text.trim();
      if (text.isEmpty) {
        values[col] = null;
      } else {
        // Auto convert numbers or booleans if applicable
        final asNum = num.tryParse(text);
        if (asNum != null) {
          values[col] = asNum;
        } else if (text.toLowerCase() == 'true') {
          values[col] = 1;
        } else if (text.toLowerCase() == 'false') {
          values[col] = 0;
        } else {
          values[col] = text;
        }
      }
    });

    final success = await widget.onSave(values);
    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final editableCols =
        widget.columns.where((c) => c != '_rowid_').toList();

    return Padding(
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
                child: Icon(
                  widget.isEdit ? Icons.edit_note_rounded : Icons.add_circle_outline_rounded,
                  color: theme.primaryColor,
                  size: 20.sp,
                ),
              ),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isEdit ? "Edit Record" : "Insert New Record",
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Table: ${widget.tableName}",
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

          // Scrollable inputs
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: editableCols.length,
              separatorBuilder: (context, index) => Gap(12.h),
              itemBuilder: (context, index) {
                final col = editableCols[index];
                final controller = _controllers[col]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      col,
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: theme.primaryColor,
                      ),
                    ),
                    Gap(4.h),
                    TextField(
                      controller: controller,
                      style: GoogleFonts.outfit(fontSize: 13.sp),
                      decoration: InputDecoration(
                        hintText: "NULL",
                        hintStyle: GoogleFonts.outfit(
                          fontStyle: FontStyle.italic,
                          fontSize: 12.sp,
                          color: Colors.grey,
                        ),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          Gap(16.h),
          FilledButton(
            onPressed: _isLoading ? null : _handleSave,
            style: FilledButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 13.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    widget.isEdit ? "Save Changes" : "Insert Record",
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),

        ],
      ),
    );
  }
}
