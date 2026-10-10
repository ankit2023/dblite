import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class BottomSheetSelectItem<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;

  const BottomSheetSelectItem({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });
}

class BottomSheetSelectField<T> extends StatelessWidget {
  final String labelText;
  final String? hintText;
  final T? value;
  final List<BottomSheetSelectItem<T>> items;
  final ValueChanged<T> onChanged;
  final String? sheetTitle;
  final IconData? prefixIcon;
  final bool isDense;
  final bool enabled;

  const BottomSheetSelectField({
    super.key,
    required this.labelText,
    this.hintText,
    required this.value,
    required this.items,
    required this.onChanged,
    this.sheetTitle,
    this.prefixIcon,
    this.isDense = true,
    this.enabled = true,
  });

  BottomSheetSelectItem<T>? get _selectedItem {
    try {
      return items.firstWhere((item) => item.value == value);
    } catch (_) {
      return null;
    }
  }

  void _showPicker(BuildContext context) {
    if (!enabled || items.isEmpty) return;

    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _BottomSheetPickerModal<T>(
        title: sheetTitle ?? labelText,
        items: items,
        selectedValue: value,
      ),
    ).then((selected) {
      if (selected != null) {
        onChanged(selected);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selected = _selectedItem;

    return InkWell(
      onTap: enabled ? () => _showPicker(context) : null,
      borderRadius: BorderRadius.circular(10.r),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelText,
          hintText: hintText ?? "Select $labelText",
          isDense: isDense,
          prefixIcon: prefixIcon != null
              ? Icon(
                  prefixIcon,
                  size: 18.sp,
                  color: theme.primaryColor,
                )
              : null,
          suffixIcon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20.sp,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: isDense ? 10.h : 14.h,
          ),
        ),
        isEmpty: selected == null,
        child: Text(
          selected?.label ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _BottomSheetPickerModal<T> extends StatefulWidget {
  final String title;
  final List<BottomSheetSelectItem<T>> items;
  final T? selectedValue;

  const _BottomSheetPickerModal({
    required this.title,
    required this.items,
    this.selectedValue,
  });

  @override
  State<_BottomSheetPickerModal<T>> createState() =>
      _BottomSheetPickerModalState<T>();
}

class _BottomSheetPickerModalState<T>
    extends State<_BottomSheetPickerModal<T>> {
  late List<BottomSheetSelectItem<T>> _filtered;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filtered = widget.items;
      } else {
        _filtered = widget.items.where((i) {
          final lMatch = i.label.toLowerCase().contains(query);
          final sMatch = i.subtitle?.toLowerCase().contains(query) ?? false;
          return lMatch || sMatch;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showSearch = widget.items.length > 6;
    final viewInsets = MediaQuery.of(context).viewInsets;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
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
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 38.w,
                height: 4.h,
                margin: EdgeInsets.only(top: 10.h, bottom: 8.h),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),

            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 4.h, 12.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.outfit(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        Text(
                          "${widget.items.length} options available",
                          style: GoogleFonts.outfit(
                            fontSize: 11.5.sp,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: "Close",
                  ),
                ],
              ),
            ),

            // Search bar if items > 6
            if (showSearch)
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
                child: Container(
                  height: 38.h,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearch,
                    style: GoogleFonts.outfit(fontSize: 13.sp),
                    decoration: InputDecoration(
                      hintText: "Search option...",
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 12.5.sp,
                        color: Colors.grey[500],
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18.sp,
                        color: theme.primaryColor,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                _onSearch("");
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                    ),
                  ),
                ),
              ),

            const Divider(height: 1, thickness: 1),

            // Options List
            Flexible(
              child: _filtered.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(28.r),
                      child: Center(
                        child: Text(
                          "No options matching search",
                          style: GoogleFonts.outfit(
                            fontSize: 13.sp,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      itemCount: _filtered.length,
                      separatorBuilder: (context, index) => Gap(6.h),
                      itemBuilder: (ctx, index) {
                        final item = _filtered[index];
                        final isSelected = item.value == widget.selectedValue;

                        return InkWell(
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            Navigator.of(ctx).pop(item.value);
                          },
                          borderRadius: BorderRadius.circular(12.r),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 11.h,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.primaryColor.withValues(alpha: 0.12)
                                  : (isDark
                                      ? const Color(0xFF1E293B)
                                          .withValues(alpha: 0.5)
                                      : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: isSelected
                                    ? theme.primaryColor
                                    : theme.dividerColor.withValues(alpha: 0.3),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                if (item.icon != null) ...[
                                  Icon(
                                    item.icon,
                                    size: 18.sp,
                                    color: isSelected
                                        ? theme.primaryColor
                                        : Colors.grey[500],
                                  ),
                                  Gap(10.w),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.label,
                                        style: GoogleFonts.outfit(
                                          fontSize: 13.sp,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? theme.primaryColor
                                              : (isDark
                                                  ? Colors.white
                                                  : Colors.black87),
                                        ),
                                      ),
                                      if (item.subtitle != null) ...[
                                        Gap(2.h),
                                        Text(
                                          item.subtitle!,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11.sp,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: theme.primaryColor,
                                    size: 20.sp,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
