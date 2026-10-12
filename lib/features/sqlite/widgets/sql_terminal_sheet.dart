import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:dblite/features/sqlite/screens/sql_logs_screen.dart';
import 'package:dblite/features/sqlite/widgets/sql_text_editing_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class SqlTerminalSheet extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SqlTerminalSheet({super.key, this.initialQuery});

  static Future<void> show(BuildContext context, {String? initialQuery}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SqlTerminalSheet(initialQuery: initialQuery),
    );
  }

  @override
  ConsumerState<SqlTerminalSheet> createState() => _SqlTerminalSheetState();
}

class _SqlTerminalSheetState extends ConsumerState<SqlTerminalSheet> {
  late SqlTextEditingController _sqlController;
  final FocusNode _sqlFocusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _suggestionOverlay;
  bool _hasText = false;

  static const _sqlKeywords = <String>[
    'SELECT',
    'FROM',
    'WHERE',
    'INSERT INTO',
    'UPDATE',
    'DELETE FROM',
    'VALUES',
    'SET',
    'JOIN',
    'LEFT JOIN',
    'INNER JOIN',
    'GROUP BY',
    'ORDER BY',
    'HAVING',
    'LIMIT',
    'OFFSET',
    'CREATE TABLE',
    'DROP TABLE',
    'ALTER TABLE',
    'PRIMARY KEY',
    'AUTOINCREMENT',
    'NOT NULL',
    'UNIQUE',
    'DEFAULT',
    'DISTINCT',
    'AND',
    'OR',
    'NOT',
    'IN',
    'LIKE',
    'BETWEEN',
    'IS NULL',
    'IS NOT NULL',
    'AS',
    'COUNT',
    'SUM',
    'AVG',
    'MIN',
    'MAX',
    'PRAGMA',
  ];

  @override
  void initState() {
    super.initState();
    final dbState = ref.read(sqliteDbProvider);
    _sqlController = SqlTextEditingController(
      text: widget.initialQuery ?? '',
      tableNames: dbState.tableNames.toSet(),
    );
    _hasText = _sqlController.text.trim().isNotEmpty;

    _sqlController.addListener(_onTextChanged);
    _sqlFocusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _removeSuggestionOverlay();
    _sqlController.removeListener(_onTextChanged);
    _sqlFocusNode.removeListener(_onFocusChanged);
    _sqlFocusNode.dispose();
    _sqlController.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_sqlFocusNode.hasFocus) {
      _removeSuggestionOverlay();
    }
  }

  void _onTextChanged() {
    final hasTxt = _sqlController.text.trim().isNotEmpty;
    if (hasTxt != _hasText) {
      setState(() => _hasText = hasTxt);
    }
    _checkAutocomplete();
  }

  void _checkAutocomplete() {
    if (!_sqlFocusNode.hasFocus) {
      _removeSuggestionOverlay();
      return;
    }

    final text = _sqlController.text;
    final selection = _sqlController.selection;
    if (selection.baseOffset < 0 ||
        selection.baseOffset != selection.extentOffset) {
      _removeSuggestionOverlay();
      return;
    }

    final cursorPos = selection.baseOffset;
    if (cursorPos == 0) {
      _removeSuggestionOverlay();
      return;
    }

    int wordStart = cursorPos - 1;
    while (wordStart >= 0 &&
        RegExp(r'[a-zA-Z0-9_]').hasMatch(text[wordStart])) {
      wordStart--;
    }
    wordStart++;

    int wordEnd = cursorPos;
    while (wordEnd < text.length &&
        RegExp(r'[a-zA-Z0-9_]').hasMatch(text[wordEnd])) {
      wordEnd++;
    }

    final word = text.substring(wordStart, cursorPos);
    if (word.length < 2) {
      _removeSuggestionOverlay();
      return;
    }

    final dbState = ref.read(sqliteDbProvider);
    final List<_SuggestionItem> pool = [];

    // Keywords
    for (final kw in _sqlKeywords) {
      pool.add(_SuggestionItem(text: kw, type: _SuggestionType.keyword));
    }

    // Tables
    for (final tbl in dbState.tableNames) {
      pool.add(_SuggestionItem(text: tbl, type: _SuggestionType.table));
    }

    // Columns
    final activeTable = dbState.activeTable;
    if (activeTable != null && dbState.tableFields.containsKey(activeTable)) {
      for (final col in dbState.tableFields[activeTable]!) {
        if (col != '_rowid_') {
          pool.add(_SuggestionItem(text: col, type: _SuggestionType.column));
        }
      }
    } else {
      for (final cols in dbState.tableFields.values) {
        for (final col in cols) {
          if (col != '_rowid_') {
            pool.add(_SuggestionItem(text: col, type: _SuggestionType.column));
          }
        }
      }
    }

    final qLower = word.toLowerCase();
    final matches = pool
        .where((item) => item.text.toLowerCase().contains(qLower))
        .toList();

    matches.sort((a, b) {
      final aStarts = a.text.toLowerCase().startsWith(qLower);
      final bStarts = b.text.toLowerCase().startsWith(qLower);
      if (aStarts && !bStarts) return -1;
      if (!aStarts && bStarts) return 1;
      return a.text.length.compareTo(b.text.length);
    });

    final suggestions = matches.take(6).toList();
    if (suggestions.isEmpty ||
        (suggestions.length == 1 &&
            suggestions.first.text.toLowerCase() == qLower)) {
      _removeSuggestionOverlay();
    } else {
      _showSuggestionOverlay(suggestions, wordStart, wordEnd);
    }
  }

  void _removeSuggestionOverlay() {
    _suggestionOverlay?.remove();
    _suggestionOverlay = null;
  }

  void _showSuggestionOverlay(
    List<_SuggestionItem> suggestions,
    int wordStart,
    int wordEnd,
  ) {
    _removeSuggestionOverlay();
    if (!mounted || suggestions.isEmpty) return;

    final overlayState = Overlay.of(context);
    _suggestionOverlay = OverlayEntry(
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        return Positioned(
          width: MediaQuery.of(context).size.width - 24.w,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.bottomLeft,
            offset: Offset(0, -6.h),
            child: Material(
              elevation: 12,
              borderRadius: BorderRadius.circular(12.r),
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              shadowColor: Colors.black45,
              child: Container(
                constraints: BoxConstraints(maxHeight: 180.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: theme.primaryColor.withValues(alpha: 0.35),
                    width: 1.r,
                  ),
                ),
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  shrinkWrap: true,
                  itemCount: suggestions.length,
                  separatorBuilder: (context, index) => Divider(
                    height: 1,
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                  itemBuilder: (ctx, i) {
                    final item = suggestions[i];
                    return InkWell(
                      onTap: () =>
                          _applySuggestion(item.text, wordStart, wordEnd),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: item.badgeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Text(
                                item.typeLabel,
                                style: GoogleFonts.outfit(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.bold,
                                  color: item.badgeColor,
                                ),
                              ),
                            ),
                            Gap(10.w),
                            Expanded(
                              child: Text(
                                item.text,
                                style: TextStyle(
                                  fontFamily: "monospace",
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_return_rounded,
                              size: 14.sp,
                              color: Colors.grey,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(_suggestionOverlay!);
  }

  void _applySuggestion(String replacement, int wordStart, int wordEnd) {
    final text = _sqlController.text;
    final newText = text.replaceRange(wordStart, wordEnd, replacement);
    final newCursor = wordStart + replacement.length;

    _sqlController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    _removeSuggestionOverlay();
  }

  Future<void> _runQuery() async {
    _removeSuggestionOverlay();
    final query = _sqlController.text.trim();
    if (query.isEmpty) {
      MyToast.info("Please enter a SQL query");
      return;
    }

    FocusScope.of(context).unfocus();
    await ref.read(sqliteDbProvider.notifier).executeSql(query);
  }

  void _clearQuery() {
    _removeSuggestionOverlay();
    _sqlController.clear();
    setState(() => _hasText = false);
    MyToast.info("Query cleared");
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(sqliteDbProvider);
    final isExecuting = state.isQueryExecuting;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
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
            // Drag Handle
            Center(
              child: Container(
                margin: EdgeInsets.only(top: 10.h, bottom: 8.h),
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),

            // Main Editor Body (Seamless text field without outline)
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Query TextField without outline - feels part of the bottomsheet container
                    CompositedTransformTarget(
                      link: _layerLink,
                      child: TextField(
                        controller: _sqlController,
                        focusNode: _sqlFocusNode,
                        minLines: 4,
                        maxLines: 8,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontFamily: "monospace",
                          height: 1.4,
                          color: isDark
                              ? const Color(0xFFE2E8F0)
                              : const Color(0xFF1E293B),
                        ),
                        decoration: InputDecoration(
                          hintText:
                              "Enter SQL query...\n(e.g. SELECT * FROM users WHERE active = 1;)",
                          hintStyle: GoogleFonts.outfit(
                            color: Colors.grey[500],
                            fontSize: 13.5.sp,
                          ),
                          // border: InputBorder.none,
                          // enabledBorder: InputBorder.none,
                          // focusedBorder: InputBorder.none,
                          // disabledBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 6.h,
                            horizontal: 4.w,
                          ),
                        ),
                      ),
                    ),

                    // Compact Result Banners (Success / Error)
                    if (state.queryError != null) ...[
                      Gap(10.h),
                      _buildCompactErrorOutput(
                        state.queryError!,
                        theme,
                        isDark,
                      ),
                    ] else if (state.queryResult != null) ...[
                      Gap(10.h),
                      _buildCompactSuccessOutput(
                        state.queryResult!,
                        theme,
                        isDark,
                      ),
                    ],

                    Gap(12.h),

                    // Action Row: Below on right Run Query button & just beside it Logs icon button
                    Row(
                      children: [
                        if (_hasText)
                          IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            iconSize: 18.sp,
                            color: Colors.grey,
                            tooltip: "Clear Text",
                            padding: EdgeInsets.all(6.r),
                            constraints: const BoxConstraints(),
                            onPressed: _clearQuery,
                          ),
                        const Spacer(),
                        // Logs icon button just beside Run Query button
                        IconButton(
                          icon: Badge(
                            isLabelVisible: state.queryLogs.isNotEmpty,
                            label: Text(
                              "${state.queryLogs.length}",
                              style: TextStyle(fontSize: 9.sp),
                            ),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          iconSize: 20.sp,
                          tooltip: "Query Logs",
                          padding: EdgeInsets.all(8.r),
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            _removeSuggestionOverlay();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SqlLogsScreen(),
                              ),
                            );
                          },
                        ),
                        Gap(10.w),
                        // Run Query button on right
                        FilledButton.icon(
                          onPressed: isExecuting ? null : _runQuery,
                          icon: isExecuting
                              ? SizedBox(
                                  width: 14.r,
                                  height: 14.r,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            isExecuting ? "Executing..." : "Run Query",
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 8.h,
                            ),
                            textStyle: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactSuccessOutput(
    dynamic result,
    ThemeData theme,
    bool isDark,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: Colors.green.withValues(alpha: 0.3),
          width: 0.8.r,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.green, size: 15),
          Gap(6.w),
          Expanded(
            child: Text(
              "OK (${result.executionTimeMs}ms) • ${result.message}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.green[300] : Colors.green[800],
              ),
            ),
          ),
          Gap(4.w),
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            iconSize: 14.sp,
            padding: EdgeInsets.all(4.r),
            constraints: const BoxConstraints(),
            tooltip: "Copy Output",
            onPressed: () {
              Clipboard.setData(ClipboardData(text: result.message));
              MyToast.success("Copied output");
            },
          ),
          Gap(4.w),
          InkWell(
            onTap: () {
              _removeSuggestionOverlay();
              Navigator.pop(context);
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Text(
                "Grid",
                style: GoogleFonts.outfit(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.green[200] : Colors.green[900],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactErrorOutput(String error, ThemeData theme, bool isDark) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: Colors.redAccent.withValues(alpha: 0.3),
          width: 0.8.r,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 15,
            ),
          ),
          Gap(6.w),
          Expanded(
            child: Text(
              error,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: "monospace",
                fontSize: 11.sp,
                color: isDark ? Colors.red[300] : Colors.red[800],
              ),
            ),
          ),
          Gap(4.w),
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            iconSize: 14.sp,
            padding: EdgeInsets.all(4.r),
            constraints: const BoxConstraints(),
            tooltip: "Copy Error",
            onPressed: () {
              Clipboard.setData(ClipboardData(text: error));
              MyToast.success("Copied error log");
            },
          ),
        ],
      ),
    );
  }
}

enum _SuggestionType { keyword, table, column }

class _SuggestionItem {
  final String text;
  final _SuggestionType type;

  const _SuggestionItem({required this.text, required this.type});

  String get typeLabel {
    switch (type) {
      case _SuggestionType.keyword:
        return 'KEY';
      case _SuggestionType.table:
        return 'TBL';
      case _SuggestionType.column:
        return 'COL';
    }
  }

  Color get badgeColor {
    switch (type) {
      case _SuggestionType.keyword:
        return const Color(0xFF3B82F6);
      case _SuggestionType.table:
        return const Color(0xFF10B981);
      case _SuggestionType.column:
        return const Color(0xFFF59E0B);
    }
  }
}
