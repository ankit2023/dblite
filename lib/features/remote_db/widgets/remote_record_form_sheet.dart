import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class RemoteRecordFormSheet extends StatefulWidget {
  final String tableName;
  final List<String> columns;
  final List<ColumnInfo> columnDetails;
  final Map<String, dynamic>? initialValues;
  final bool isEdit;
  final Future<bool> Function(Map<String, dynamic> values) onSave;

  const RemoteRecordFormSheet({
    super.key,
    required this.tableName,
    required this.columns,
    this.columnDetails = const [],
    this.initialValues,
    this.isEdit = false,
    required this.onSave,
  });

  static Future<void> show({
    required BuildContext context,
    required String tableName,
    required List<String> columns,
    List<ColumnInfo> columnDetails = const [],
    Map<String, dynamic>? initialValues,
    bool isEdit = false,
    required Future<bool> Function(Map<String, dynamic> values) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => RemoteRecordFormSheet(
        tableName: tableName,
        columns: columns,
        columnDetails: columnDetails,
        initialValues: initialValues,
        onSave: onSave,
        isEdit: isEdit,
      ),
    );
  }

  @override
  State<RemoteRecordFormSheet> createState() => _RemoteRecordFormSheetState();
}

class _RemoteRecordFormSheetState extends State<RemoteRecordFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  bool _isLoading = false;
  late final Map<String, ColumnInfo> _colInfoMap;

  @override
  void initState() {
    super.initState();
    _colInfoMap = {
      for (final info in widget.columnDetails) info.name.toLowerCase(): info,
    };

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

  ColumnInfo _getInfoForCol(String col) {
    final lower = col.toLowerCase();
    if (_colInfoMap.containsKey(lower)) {
      return _colInfoMap[lower]!;
    }
    // Infer if column detail is missing
    if (lower == 'id' || lower.endsWith('_id')) {
      return ColumnInfo(
        name: col,
        type: 'INTEGER',
        isPrimaryKey: lower == 'id',
      );
    }
    if (lower.contains('date') ||
        lower.contains('time') ||
        lower.contains('created_at') ||
        lower.endsWith('_at')) {
      return ColumnInfo(name: col, type: 'DATETIME');
    }
    if (lower.contains('is_') ||
        lower.contains('has_') ||
        lower.contains('active')) {
      return ColumnInfo(name: col, type: 'BOOLEAN');
    }
    return ColumnInfo(name: col, type: 'TEXT');
  }

  Future<void> _pickDateTime(String col, ColumnInfo info) async {
    final controller = _controllers[col];
    if (controller == null) return;

    final now = DateTime.now();
    DateTime initialDate = now;
    TimeOfDay initialTime = TimeOfDay.fromDateTime(now);

    if (controller.text.isNotEmpty) {
      final parsed = DateTime.tryParse(controller.text);
      if (parsed != null) {
        initialDate = parsed;
        initialTime = TimeOfDay.fromDateTime(parsed);
      }
    }

    if (info.isTimeOnly) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: initialTime,
      );
      if (pickedTime != null && mounted) {
        final h = pickedTime.hour.toString().padLeft(2, '0');
        final m = pickedTime.minute.toString().padLeft(2, '0');
        controller.text = '$h:$m:00';
      }
      return;
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null || !mounted) return;

    if (info.isDateOnly) {
      final y = pickedDate.year.toString();
      final m = pickedDate.month.toString().padLeft(2, '0');
      final d = pickedDate.day.toString().padLeft(2, '0');
      controller.text = '$y-$m-$d';
      return;
    }

    // Otherwise Pick Date & Time
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (!mounted) return;

    final y = pickedDate.year.toString();
    final m = pickedDate.month.toString().padLeft(2, '0');
    final d = pickedDate.day.toString().padLeft(2, '0');

    if (pickedTime != null) {
      final hh = pickedTime.hour.toString().padLeft(2, '0');
      final mm = pickedTime.minute.toString().padLeft(2, '0');
      controller.text = '$y-$m-$d $hh:$mm:00';
    } else {
      controller.text = '$y-$m-$d 00:00:00';
    }
  }

  Color _getTypeBadgeColor(ColumnInfo info, ThemeData theme) {
    if (info.isInteger) return Colors.blueAccent;
    if (info.isReal) return Colors.orangeAccent;
    if (info.isBoolean) return Colors.tealAccent.shade700;
    if (info.isDateTime) return Colors.purpleAccent;
    return theme.primaryColor;
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    final values = <String, dynamic>{};

    _controllers.forEach((col, controller) {
      final text = controller.text.trim();
      final info = _getInfoForCol(col);
      final isAutoPk = !widget.isEdit && info.isPrimaryKey && info.isInteger;

      if (text.isEmpty) {
        if (!widget.isEdit) {
          // On insert: if column is left blank, omit it so database default or auto_increment applies
          if (isAutoPk || info.defaultValue != null) {
            return;
          }
          return;
        } else {
          // On update: blank means set to null
          values[col] = null;
        }
      } else {
        if (info.isInteger) {
          final asInt = int.tryParse(text);
          values[col] = asInt ?? text;
        } else if (info.isReal) {
          final asNum = num.tryParse(text);
          values[col] = asNum ?? text;
        } else if (info.isBoolean) {
          if (text == '1' || text.toLowerCase() == 'true') {
            values[col] = true;
          } else if (text == '0' || text.toLowerCase() == 'false') {
            values[col] = false;
          } else {
            values[col] = text;
          }
        } else {
          values[col] = text;
        }
      }
    });

    try {
      final success = await widget.onSave(values);
      if (mounted) {
        setState(() => _isLoading = false);
        if (success) {
          MyToast.success(
            widget.isEdit
                ? "Record updated successfully"
                : "Record inserted successfully",
          );
          Navigator.pop(context);
        } else {
          MyToast.error("Failed to save record");
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        MyToast.error("Error saving record: $e");
      }
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final editableCols = widget.columns.where((c) => c != '_rowid_').toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.w,
        0,
        16.w,
        MediaQuery.of(context).viewInsets.bottom + 16.h,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sheet Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    widget.isEdit
                        ? Icons.edit_note_rounded
                        : Icons.add_circle_outline_rounded,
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
                separatorBuilder: (context, index) => Gap(14.h),
                itemBuilder: (context, index) {
                  final col = editableCols[index];
                  final controller = _controllers[col]!;
                  final info = _getInfoForCol(col);
                  final badgeColor = _getTypeBadgeColor(info, theme);

                  TextInputType keyboardType;
                  if (info.isInteger) {
                    keyboardType = const TextInputType.numberWithOptions(
                      signed: true,
                    );
                  } else if (info.isReal) {
                    keyboardType = const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    );
                  } else if (info.isDateTime) {
                    keyboardType = TextInputType.datetime;
                  } else {
                    keyboardType = TextInputType.text;
                  }

                  String hintText;
                  final isAutoPk =
                      !widget.isEdit && info.isPrimaryKey && info.isInteger;
                  if (isAutoPk) {
                    final isDbSeq =
                        info.isAutoIncrement ||
                        (info.defaultValue != null &&
                            info.defaultValue.toString().toLowerCase().contains(
                              'nextval',
                            ));
                    hintText = isDbSeq
                        ? "Auto-generated by DB (leave blank or enter ID)"
                        : "Auto-generates next ID if blank (or enter ID)";
                  } else if (info.isDateTime) {
                    hintText = info.isDateOnly
                        ? "YYYY-MM-DD"
                        : (info.isTimeOnly
                              ? "HH:MM:SS"
                              : "YYYY-MM-DD HH:MM:SS");
                  } else if (info.isBoolean) {
                    hintText = "1 (true), 0 (false) or NULL";
                  } else if (info.isInteger) {
                    hintText = "Enter integer number (e.g. 10)";
                  } else if (info.isReal) {
                    hintText = "Enter decimal number (e.g. 19.99)";
                  } else {
                    hintText = "Enter ${info.type.toLowerCase()} value...";
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Column Name & Metadata Tags
                      Row(
                        children: [
                          Text(
                            col,
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          Gap(6.w),
                          // Type Badge
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 1.5.h,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(5.r),
                            ),
                            child: Text(
                              info.type,
                              style: GoogleFonts.outfit(
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w700,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          if (info.isPrimaryKey) ...[
                            Gap(4.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 5.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(5.r),
                              ),
                              child: Text(
                                "PK",
                                style: GoogleFonts.outfit(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.amber[800],
                                ),
                              ),
                            ),
                          ],
                          if (info.isAutoIncrement) ...[
                            Gap(4.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 5.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.greenAccent.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: BorderRadius.circular(5.r),
                              ),
                              child: Text(
                                "AUTO",
                                style: GoogleFonts.outfit(
                                  fontSize: 8.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.green[800],
                                ),
                              ),
                            ),
                          ],
                          if (info.notNull) ...[
                            Gap(4.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 5.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(5.r),
                              ),
                              child: Text(
                                "NOT NULL",
                                style: GoogleFonts.outfit(
                                  fontSize: 8.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                          if (info.defaultValue != null) ...[
                            Gap(6.w),
                            Expanded(
                              child: Text(
                                "default: ${info.defaultValue}",
                                style: GoogleFonts.outfit(
                                  fontSize: 10.sp,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Gap(6.h),

                      // Input Field with type validation & picker
                      TextFormField(
                        controller: controller,
                        keyboardType: keyboardType,
                        style: GoogleFonts.outfit(fontSize: 13.sp),
                        decoration: InputDecoration(
                          hintText: hintText,
                          hintStyle: GoogleFonts.outfit(
                            fontSize: 12.sp,
                            color: Colors.grey,
                          ),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 11.h,
                          ),
                          suffixIcon: info.isDateTime
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 18,
                                  ),
                                  tooltip: "Pick Date & Time",
                                  onPressed: () => _pickDateTime(col, info),
                                )
                              : (info.isBoolean
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextButton(
                                            onPressed: () =>
                                                controller.text = '1',
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 6.w,
                                              ),
                                            ),
                                            child: const Text("TRUE"),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                controller.text = '0',
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 6.w,
                                              ),
                                            ),
                                            child: const Text("FALSE"),
                                          ),
                                        ],
                                      )
                                    : (controller.text.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.clear_rounded,
                                                size: 16,
                                              ),
                                              onPressed: () =>
                                                  controller.clear(),
                                            )
                                          : (isAutoPk
                                                ? const Padding(
                                                    padding: EdgeInsets.all(12),
                                                    child: Tooltip(
                                                      message:
                                                          "Auto-handled primary key",
                                                      child: Icon(
                                                        Icons
                                                            .auto_awesome_rounded,
                                                        size: 16,
                                                        color: Colors.amber,
                                                      ),
                                                    ),
                                                  )
                                                : null))),
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          final isAutoPk =
                              !widget.isEdit &&
                              info.isPrimaryKey &&
                              info.isInteger;

                          if (info.notNull && text.isEmpty) {
                            if (!widget.isEdit) {
                              if (!isAutoPk && info.defaultValue == null) {
                                return "This field is required (NOT NULL)";
                              }
                            } else {
                              return "This field cannot be empty (NOT NULL)";
                            }
                          }

                          if (text.isEmpty) {
                            return null;
                          }

                          if (info.isInteger) {
                            if (int.tryParse(text) == null) {
                              return "Must be a valid integer (e.g. 10)";
                            }
                          } else if (info.isReal) {
                            if (num.tryParse(text) == null) {
                              return "Must be a valid number (e.g. 10.5)";
                            }
                          } else if (info.isBoolean) {
                            final lower = text.toLowerCase();
                            if (lower != '1' &&
                                lower != '0' &&
                                lower != 'true' &&
                                lower != 'false') {
                              return "Must be 1, 0, true, or false";
                            }
                          }
                          return null;
                        },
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
      ),
    );
  }
}
