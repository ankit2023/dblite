import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:dblite/features/sqlite/widgets/sql_text_editing_controller.dart';
import 'package:dblite/core/utils/my_toast.dart';

class SqliteScreen extends ConsumerStatefulWidget {
  const SqliteScreen({super.key});

  @override
  ConsumerState<SqliteScreen> createState() => _SqliteScreenState();
}

class _SqliteScreenState extends ConsumerState<SqliteScreen> {
  late SqlTextEditingController _controller;
  String _currentWord = '';
  final GlobalKey _editorKey = GlobalKey();
  double _editorHeight = 150.0;
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _errorScrollController = ScrollController();

  // Standard SQL keywords list for suggestions
  static const _sqlKeywords = <String>[
    'SELECT',
    'INSERT',
    'UPDATE',
    'DELETE',
    'FROM',
    'WHERE',
    'JOIN',
    'LEFT',
    'RIGHT',
    'INNER',
    'ON',
    'GROUP BY',
    'ORDER BY',
    'LIMIT',
    'CREATE TABLE',
    'DROP TABLE',
    'ALTER TABLE',
    'INTO',
    'VALUES',
    'SET',
    'AND',
    'OR',
    'NOT',
    'IN',
    'LIKE',
    'IS NULL',
    'PRIMARY KEY',
    'AUTOINCREMENT',
    'PRAGMA',
    'UNIQUE',
    'DEFAULT',
    'CHECK',
    'FOREIGN KEY',
    'REFERENCES',
    'NOT NULL',
    'NULL',
  ];

  // Standard SQLite data types list for suggestions
  static const _sqlDataTypes = <String>[
    'INTEGER',
    'TEXT',
    'REAL',
    'BLOB',
    'NUMERIC',
    'INT',
    'VARCHAR',
    'BOOLEAN',
    'DATE',
    'DATETIME',
    'DOUBLE',
    'FLOAT',
    'DECIMAL',
    'TIMESTAMP',
    'CHAR',
    'TINYINT',
    'SMALLINT',
    'BIGINT',
  ];

  @override
  void initState() {
    super.initState();
    final dbState = ref.read(sqliteDbProvider);
    final tableNamesSet = dbState.tableNames.toSet();

    _controller = SqlTextEditingController(text: '', tableNames: tableNamesSet);

    _controller.addListener(_onTextChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(sqliteDbProvider);
      if (state.queryResult == null && state.config != null) {
        ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
        ref
            .read(sqliteDbProvider.notifier)
            .executeSql(
              "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
            );
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _verticalController.dispose();
    _horizontalController.dispose();
    _errorScrollController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final word = _getCurrentWord();
    if (word != _currentWord) {
      setState(() {
        _currentWord = word;
      });
    }
  }

  String _getCurrentWord() {
    final text = _controller.text;
    final selection = _controller.selection;
    if (!selection.isValid || selection.baseOffset < 0) return '';
    final cursorPosition = selection.baseOffset;
    if (cursorPosition <= 0 || cursorPosition > text.length) return '';

    int start = cursorPosition;
    while (start > 0) {
      final char = text[start - 1];
      if (RegExp(r'[a-zA-Z0-9_.]').hasMatch(char)) {
        start--;
      } else {
        break;
      }
    }
    return text.substring(start, cursorPosition);
  }

  List<String> _getSuggestions(
    List<String> tableNames,
    Map<String, List<String>> tableFields,
  ) {
    if (_currentWord.isEmpty) return const [];

    final wordLower = _currentWord.toLowerCase();

    // Handle dotted syntax (e.g., users.id)
    if (_currentWord.contains('.')) {
      final parts = _currentWord.split('.');
      final tableName = parts[0];
      final columnPrefix = parts.sublist(1).join('.');
      final columns = tableFields[tableName] ?? [];
      return columns
          .where(
            (col) => col.toLowerCase().startsWith(columnPrefix.toLowerCase()),
          )
          .map((col) => '$tableName.$col')
          .toList();
    }

    final List<String> suggestions = [];

    // Match table names
    for (final table in tableNames) {
      if (table.toLowerCase().contains(wordLower)) {
        suggestions.add(table);
      }
    }

    // Match column names
    tableFields.forEach((table, cols) {
      for (final col in cols) {
        if (col.toLowerCase().contains(wordLower)) {
          if (!suggestions.contains(col)) suggestions.add(col);
          suggestions.add('$table.$col');
        }
      }
    });

    // Match SQL keywords
    for (final keyword in _sqlKeywords) {
      if (keyword.toLowerCase().contains(wordLower)) {
        suggestions.add(keyword);
      }
    }

    // Match SQL data types
    for (final dataType in _sqlDataTypes) {
      if (dataType.toLowerCase().contains(wordLower)) {
        suggestions.add(dataType);
      }
    }

    return suggestions.toSet().take(15).toList();
  }

  void _applySuggestion(String suggestion) {
    final text = _controller.text;
    final selection = _controller.selection;
    if (!selection.isValid || selection.baseOffset < 0) return;

    final cursor = selection.baseOffset;
    int start = cursor;
    while (start > 0) {
      final char = text[start - 1];
      if (RegExp(r'[a-zA-Z0-9_.]').hasMatch(char)) {
        start--;
      } else {
        break;
      }
    }

    final newText =
        text.substring(0, start) + suggestion + text.substring(cursor);
    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + suggestion.length),
    );

    setState(() {
      _currentWord = '';
    });
  }

  void _executeCurrentQuery() {
    final sql = _controller.text.trim();
    if (sql.isEmpty) {
      MyToast.error("Please enter a SQL query first");
      return;
    }
    FocusScope.of(context).unfocus();
    ref.read(sqliteDbProvider.notifier).executeSql(sql);
  }

  void _measureEditor() {
    if (!mounted) return;
    final context = _editorKey.currentContext;
    if (context != null) {
      final renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        final height = renderBox.size.height;
        if (height != _editorHeight) {
          setState(() {
            _editorHeight = height;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Schedule size measurement pass
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureEditor());

    final sqliteState = ref.watch(sqliteDbProvider);
    final suggestions = _getSuggestions(
      sqliteState.tableNames,
      sqliteState.tableFields,
    );

    // Keep syntax highlighter table names sync with database state
    _controller.tableNames.clear();
    _controller.tableNames.addAll(sqliteState.tableNames);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sqliteState.config?.name ?? "SQLite Database",
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
            ),
            if (sqliteState.config?.path != null)
              Text(
                sqliteState.config!.path,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.black54,
                  fontWeight: FontWeight.normal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              _controller.clear();
              FocusScope.of(context).unfocus();
              ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
              ref
                  .read(sqliteDbProvider.notifier)
                  .executeSql(
                    "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
                  );
            },
            tooltip: "Refresh Tables",
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Stack(
                children: [
                  Column(
                    children: [
                      // Visual Results Panel
                      Expanded(child: _buildResultsView(sqliteState)),

                      // Bottom SQL Editor Panel
                      _buildEditorPanel(sqliteState),
                    ],
                  ),

                  // Floating Autocomplete Suggestions Overlay Panel
                  if (suggestions.isNotEmpty)
                    Positioned(
                      bottom: _editorHeight + 4.h,
                      left: 16.w,
                      right: 16.w,
                      child: Card(
                        elevation: 8,
                        shadowColor: Colors.black.withValues(alpha: 0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          side: BorderSide(
                            color: Colors.grey.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Container(
                          constraints: BoxConstraints(maxHeight: 180.h),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              itemCount: suggestions.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final suggestion = suggestions[index];
                                IconData icon = Icons.code_rounded;
                                Color iconColor = Theme.of(
                                  context,
                                ).primaryColor;

                                if (_sqlKeywords.contains(suggestion)) {
                                  icon = Icons.terminal_rounded;
                                  iconColor = Colors.orangeAccent;
                                } else if (_sqlDataTypes.contains(suggestion)) {
                                  icon = Icons.data_object_rounded;
                                  iconColor = Colors.purpleAccent;
                                } else if (sqliteState.tableNames.contains(
                                  suggestion,
                                )) {
                                  icon = Icons.table_chart_rounded;
                                  iconColor = Colors.pinkAccent;
                                } else {
                                  icon = Icons.view_column_rounded;
                                  iconColor = Colors.teal;
                                }

                                return ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  leading: Icon(
                                    icon,
                                    size: 18.sp,
                                    color: iconColor,
                                  ),
                                  title: Text(
                                    suggestion,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  onTap: () => _applySuggestion(suggestion),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const BannerAdWidget(),
        ],
      ),
    );
  }

  Widget _buildResultsView(SqliteDbState state) {
    if (state.isQueryExecuting) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            Gap(12),
            Text("Executing query..."),
          ],
        ),
      );
    }

    // Display inline SQL errors in body
    if (state.queryError != null) {
      return Scrollbar(
        controller: _errorScrollController,
        child: SingleChildScrollView(
          controller: _errorScrollController,
          padding: EdgeInsets.all(16.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.red,
                    size: 20,
                  ),
                  Gap(8.w),
                  Text(
                    "Error executing query",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                      fontSize: 15.sp,
                    ),
                  ),
                ],
              ),
              Gap(12.h),
              Text(
                state.queryError!,
                style: TextStyle(
                  fontFamily: "monospace",
                  color: Colors.red[700],
                  fontSize: 13.sp,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final result = state.queryResult;
    if (result == null) {
      return const Center(child: Text("No queries executed yet"));
    }

    // Visual metrics banner showing affected rows or rows returned
    final metricsRow = Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16.sp, color: Colors.grey),
          Gap(6.w),
          Expanded(
            child: Text(
              result.message,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (result.columns.isEmpty && result.affectedRows > 0) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                "Affected: ${result.affectedRows}",
                style: TextStyle(
                  fontSize: 11.sp,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Gap(8.w),
          ],
          if (result.columns.isNotEmpty) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                "Rows: ${result.rows.length}",
                style: TextStyle(
                  fontSize: 11.sp,
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Gap(8.w),
          ],
          Icon(Icons.timer_outlined, size: 16.sp, color: Colors.grey),
          Gap(4.w),
          Text(
            "${result.executionTimeMs} ms",
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );

    if (!result.isSelectQuery) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          metricsRow,
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.green,
                        size: 20,
                      ),
                      Gap(8.w),
                      Text(
                        "Query OK",
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.green[800],
                        ),
                      ),
                    ],
                  ),
                  Gap(12.h),
                  Text(
                    result.message,
                    style: TextStyle(
                      fontFamily: "monospace",
                      fontSize: 14.sp,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (result.rows.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          metricsRow,
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Empty set (0 rows)",
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (result.columns.isNotEmpty) ...[
                    Gap(12.h),
                    Text(
                      "Columns: ${result.columns.join(', ')}",
                      style: TextStyle(
                        fontFamily: "monospace",
                        fontSize: 13.sp,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Scrollable data table display
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        metricsRow,
        const Divider(height: 1),
        Expanded(
          child: Scrollbar(
            controller: _verticalController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _verticalController,
              scrollDirection: Axis.vertical,
              child: Scrollbar(
                controller: _horizontalController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.grey[300]),
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        Theme.of(context).primaryColor.withValues(alpha: 0.08),
                      ),
                      headingTextStyle: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                      columns: result.columns.map((col) {
                        return DataColumn(
                          label: Text(col, style: TextStyle(fontSize: 13.sp)),
                        );
                      }).toList(),
                      rows: result.rows.map((row) {
                        return DataRow(
                          cells: result.columns.map((col) {
                            final val = row[col];
                            return DataCell(
                              Text(
                                val == null ? "NULL" : val.toString(),
                                style: TextStyle(
                                  fontFamily: val == null ? null : "monospace",
                                  color: val == null ? Colors.red[300] : null,
                                  fontStyle: val == null
                                      ? FontStyle.italic
                                      : null,
                                  fontSize: 13.sp,
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditorPanel(SqliteDbState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final editorBg = isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5);
    final editorTextColor = isDark
        ? const Color(0xFFD4D4D4)
        : const Color(0xFF1E1E1E);
    final cursorColor = isDark
        ? const Color(0xFF569CD6)
        : Theme.of(context).primaryColor;

    return Card(
      key: _editorKey,
      margin: EdgeInsets.only(
        left: 12.w,
        right: 12.w,
        bottom: 12.h, // Fixed margin. Resizing scaffold handles keyb insets.
        top: 8.h,
      ),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Code text input area
          Padding(
            padding: EdgeInsets.all(12.r),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: editorBg,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    child: TextField(
                      controller: _controller,
                      maxLines: 4,
                      minLines: 2,
                      cursorColor: cursorColor,
                      style: TextStyle(fontSize: 14.sp, color: editorTextColor),
                      decoration: const InputDecoration(
                        hintText: "Enter SQL query...",
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
                Gap(10.w),
                IconButton.filled(
                  icon: const Icon(Icons.play_arrow_rounded),
                  onPressed: _executeCurrentQuery,
                  color: AppColors.white,
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
