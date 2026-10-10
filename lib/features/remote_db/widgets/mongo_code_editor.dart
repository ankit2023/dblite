import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class JsonAutoIndentFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Detect when user pressed Enter (newline added)
    if (newValue.text.length == oldValue.text.length + 1 &&
        newValue.selection.isCollapsed &&
        newValue.selection.baseOffset > 0 &&
        newValue.text[newValue.selection.baseOffset - 1] == '\n') {
      final cursor = newValue.selection.baseOffset;
      final textBeforeCursor = newValue.text.substring(0, cursor - 1);
      final lines = textBeforeCursor.split('\n');
      final lastLine = lines.isNotEmpty ? lines.last : '';

      final match = RegExp(r'^(\s*)').firstMatch(lastLine);
      String indent = match != null ? match.group(1)! : '';
      final trimmed = lastLine.trim();
      if (trimmed.endsWith('{') || trimmed.endsWith('[')) {
        indent += '  ';
      }

      if (indent.isNotEmpty) {
        final newText =
            newValue.text.substring(0, cursor) +
            indent +
            newValue.text.substring(cursor);
        return TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: cursor + indent.length),
        );
      }
    }
    return newValue;
  }
}

class MongoCodeEditor extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final int minLines;
  final int? maxLines;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFormat;
  final bool fillParent;

  const MongoCodeEditor({
    super.key,
    required this.controller,
    this.focusNode,
    this.minLines = 3,
    this.maxLines,
    this.hintText,
    this.onChanged,
    this.onFormat,
    this.fillParent = false,
  });

  @override
  State<MongoCodeEditor> createState() => _MongoCodeEditorState();
}

class _MongoCodeEditorState extends State<MongoCodeEditor> {
  late final ScrollController _scrollController;
  int _lineCount = 1;
  int _currentLine = 1;

  static const double _fontSize = 12.5;
  static const double _lineHeight = 1.45;
  static const Color mongoGreen = Color(0xFF13AA52);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _updateMetrics();
    widget.controller.addListener(_updateMetrics);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateMetrics);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateMetrics() {
    final text = widget.controller.text;
    final lines = text.split('\n');
    final count = lines.isEmpty ? 1 : lines.length;

    int curLine = 1;
    final cursor = widget.controller.selection.baseOffset;
    if (cursor > 0 && cursor <= text.length) {
      curLine = text.substring(0, cursor).split('\n').length;
    }

    if (count != _lineCount || curLine != _currentLine) {
      if (mounted) {
        setState(() {
          _lineCount = count;
          _currentLine = curLine;
        });
      }
    }
  }

  void _autoFormat() {
    if (widget.onFormat != null) {
      widget.onFormat!();
      return;
    }

    try {
      final decoded = jsonDecode(widget.controller.text.trim());
      const encoder = JsonEncoder.withIndent('  ');
      final formatted = encoder.convert(decoded);
      widget.controller.text = formatted;
      widget.onChanged?.call(formatted);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final editorTextStyle = GoogleFonts.firaCode(
      fontSize: _fontSize.sp,
      height: _lineHeight,
      color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A),
    );

    final totalLines = _lineCount < widget.minLines
        ? widget.minLines
        : _lineCount;
    final lineNumbers = List.generate(totalLines, (i) => i + 1);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        border: widget.fillParent
            ? null
            : Border.all(
                color:
                    isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar with Line Stats & Format
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131B2E) : const Color(0xFFF1F5F9),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: mongoGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    "JSON",
                    style: GoogleFonts.firaCode(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                      color: mongoGreen,
                    ),
                  ),
                ),
                Gap(8.w),
                Text(
                  "Line $_currentLine of $_lineCount",
                  style: GoogleFonts.firaCode(
                    fontSize: 11.sp,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: _autoFormat,
                  borderRadius: BorderRadius.circular(6.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 2.h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_fix_high_rounded,
                          size: 14.sp,
                          color: mongoGreen,
                        ),
                        Gap(4.w),
                        Text(
                          "Format",
                          style: GoogleFonts.outfit(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w600,
                            color: mongoGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Code Field with Line Numbers Gutter
          if (widget.fillParent)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildLineNumbersColumn(isDark, lineNumbers),
                            _buildTextFieldArea(editorTextStyle, isDark),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLineNumbersColumn(isDark, lineNumbers),
                  _buildTextFieldArea(editorTextStyle, isDark),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLineNumbersColumn(bool isDark, List<int> lineNumbers) {
    return Container(
      padding: EdgeInsets.only(
        top: 12.h,
        bottom: 12.h,
        left: 10.w,
        right: 8.w,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2E) : const Color(0xFFF1F5F9),
        border: Border(
          right: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: lineNumbers.map((lineNo) {
          final isSelectedLine = lineNo == _currentLine;
          return SizedBox(
            height: (_fontSize.sp * _lineHeight),
            child: Text(
              "$lineNo",
              style: GoogleFonts.firaCode(
                fontSize: (_fontSize - 1).sp,
                height: _lineHeight,
                fontWeight: isSelectedLine ? FontWeight.bold : FontWeight.normal,
                color: isSelectedLine
                    ? mongoGreen
                    : (isDark ? Colors.grey[600] : Colors.grey[400]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTextFieldArea(TextStyle editorTextStyle, bool isDark) {
    return Expanded(
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        minLines: widget.fillParent ? null : widget.minLines,
        maxLines: widget.maxLines,
        keyboardType: TextInputType.multiline,
        inputFormatters: [JsonAutoIndentFormatter()],
        style: editorTextStyle,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          contentPadding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 12.h),
          hintText: widget.hintText ?? '{\n  \n}',
          hintStyle: GoogleFonts.firaCode(
            fontSize: _fontSize.sp,
            height: _lineHeight,
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
      ),
    );
  }
}
