import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:dblite/features/sqlite/widgets/record_detail_sheet.dart';
import 'package:dblite/features/sqlite/widgets/record_form_sheet.dart';
import 'package:dblite/features/sqlite/widgets/sql_text_editing_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';


class SqliteScreen extends ConsumerStatefulWidget {
  const SqliteScreen({super.key});

  @override
  ConsumerState<SqliteScreen> createState() => _SqliteScreenState();
}

class _SqliteScreenState extends ConsumerState<SqliteScreen> {
  late SqlTextEditingController _sqlController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _errorScrollController = ScrollController();

  bool _isSqlConsoleOpen = false;
  String _currentSearch = '';

  static const _sqlKeywords = <String>[
    'SELECT',
    'INSERT',
    'UPDATE',
    'DELETE',
    'FROM',
    'WHERE',
    'JOIN',
    'LIMIT',
    'ORDER BY',
    'GROUP BY',
    'VALUES',
    'SET',
    'AND',
    'OR',
    'NOT',
    'LIKE',
    'PRIMARY KEY',
    'AUTOINCREMENT',
  ];

  @override
  void initState() {
    super.initState();
    final dbState = ref.read(sqliteDbProvider);
    _sqlController = SqlTextEditingController(
      text: '',
      tableNames: dbState.tableNames.toSet(),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(sqliteDbProvider);
      if (state.config != null) {
        ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
      }
    });
  }

  @override
  void dispose() {
    _sqlController.dispose();
    _searchController.dispose();
    _verticalController.dispose();
    _horizontalController.dispose();
    _errorScrollController.dispose();
    super.dispose();
  }

  void _executeCustomQuery() {
    final sql = _sqlController.text.trim();
    if (sql.isEmpty) {
      MyToast.error("Please enter a SQL query");
      return;
    }
    FocusScope.of(context).unfocus();
    ref.read(sqliteDbProvider.notifier).executeSql(sql);
  }

  void _onSearchChanged(String val) {
    setState(() => _currentSearch = val.trim());
    final activeTable = ref.read(sqliteDbProvider).activeTable;
    if (activeTable != null) {
      ref.read(sqliteDbProvider.notifier).fetchTableData(
            tableName: activeTable,
            searchQuery: _currentSearch,
            offset: 0,
          );
    }
  }

  void _openInsertModal(SqliteDbState state) {
    final activeTable = state.activeTable;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols = state.tableFields[activeTable] ??
        (state.queryResult?.columns ?? []);
    if (cols.isEmpty) {
      MyToast.error("Table has no columns");
      return;
    }

    RecordFormSheet.show(
      context: context,
      tableName: activeTable,
      columns: cols,
      isEdit: false,
      onSave: (values) =>
          ref.read(sqliteDbProvider.notifier).insertRecord(activeTable, values),
    );
  }

  void _openEditModal(String tableName, Map<String, Object?> row, List<String> columns) {
    final rowid = row['_rowid_'] as int?;
    RecordFormSheet.show(
      context: context,
      tableName: tableName,
      columns: columns,
      initialValues: row,
      isEdit: true,
      onSave: (values) => ref.read(sqliteDbProvider.notifier).updateRecord(
            tableName,
            rowid: rowid,
            values: values,
            originalRow: row,
          ),
    );
  }

  void _confirmDelete(String tableName, Map<String, Object?> row) {
    final rowid = row['_rowid_'] as int?;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Record?"),
        content: const Text(
            "Are you sure you want to delete this row? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(sqliteDbProvider.notifier).deleteRecord(
                    tableName,
                    rowid: rowid,
                    originalRow: row,
                  );
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sqliteState = ref.watch(sqliteDbProvider);

    _sqlController.tableNames.clear();
    _sqlController.tableNames.addAll(sqliteState.tableNames);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            isDark ? AppColors.darkBackground : AppColors.lightBackground,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sqliteState.config?.name ?? "Database Studio",
                style: GoogleFonts.outfit(fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
              if (sqliteState.config?.path != null)
                Text(
                  sqliteState.config!.path,
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    color: isDark ? Colors.white60 : Colors.black54,
                    fontWeight: FontWeight.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

            ],
          ),
          actions: [
            // SQL Console toggle button
            IconButton(
              icon: Icon(
                _isSqlConsoleOpen
                    ? Icons.terminal_rounded
                    : Icons.terminal_outlined,
                color: _isSqlConsoleOpen ? theme.primaryColor : null,
              ),
              tooltip: _isSqlConsoleOpen ? "Hide SQL Console" : "Open SQL Console",
              onPressed: () {
                setState(() => _isSqlConsoleOpen = !_isSqlConsoleOpen);
              },
            ),
            // Refresh button
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh Table",
              onPressed: () {
                FocusScope.of(context).unfocus();
                ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
              },
            ),
          ],
        ),

        body: Column(
          children: [
            // Top Table Selector Bar
            _buildTableSelector(sqliteState),

            // Main Content Area
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Column(
                  children: [
                    // Visual Control Toolbar (Search & Actions)
                    if (sqliteState.activeTable != null)
                      _buildVisualToolbar(sqliteState),

                    // Table View or Custom Query Results
                    Expanded(child: _buildResultsView(sqliteState)),

                    // Collapsible SQL Query Console at bottom
                    if (_isSqlConsoleOpen) _buildSqlConsole(sqliteState),
                  ],
                ),
              ),
            ),

            const BannerAdWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildTableSelector(SqliteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (state.tableNames.isEmpty) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF131B2E) : Colors.grey[100],
          border: Border(
            bottom: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.5),
              width: 1.r,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded,
                size: 16.sp, color: Colors.grey[500]),
            Gap(8.w),
            Expanded(
              child: Text(
                "No tables yet in this database",
                style: GoogleFonts.outfit(fontSize: 12.sp, color: Colors.grey[600]),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() => _isSqlConsoleOpen = true);
                _sqlController.text =
                    "CREATE TABLE users (\n  id INTEGER PRIMARY KEY AUTOINCREMENT,\n  name TEXT NOT NULL,\n  email TEXT UNIQUE,\n  created_at DATETIME DEFAULT CURRENT_TIMESTAMP\n);";
              },
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text("Create Table"),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 48.h,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.5),
            width: 1.r,
          ),
        ),
      ),
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        scrollDirection: Axis.horizontal,
        itemCount: state.tableNames.length,
        separatorBuilder: (context, index) => Gap(8.w),
        itemBuilder: (context, index) {
          final table = state.tableNames[index];
          final isSelected = state.activeTable == table;

          return ChoiceChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.table_chart_rounded,
                  size: 14.sp,
                  color: isSelected ? Colors.white : theme.primaryColor,
                ),
                Gap(6.w),
                Text(table),
                if (isSelected && state.activeTableRowCount != null) ...[
                  Gap(6.w),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      "${state.activeTableRowCount}",
                      style: GoogleFonts.outfit(fontSize: 10.sp, color: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
            selected: isSelected,
            selectedColor: theme.primaryColor,
            labelStyle: GoogleFonts.outfit(
              fontSize: 12.sp,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.white70 : Colors.black87),
            ),

            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
              side: BorderSide(
                color: isSelected
                    ? theme.primaryColor
                    : theme.dividerColor.withValues(alpha: 0.6),
              ),
            ),
            onSelected: (_) {
              ref.read(sqliteDbProvider.notifier).setActiveTable(table);
            },
          );
        },
      ),
    );
  }

  Widget _buildVisualToolbar(SqliteDbState state) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
      child: Row(
        children: [
          // Search & Filter
          Expanded(
            child: SizedBox(
              height: 38.h,
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Filter ${state.activeTable ?? 'records'}...",
                  hintStyle: GoogleFonts.outfit(fontSize: 12.sp),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: _currentSearch.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),
          ),
          Gap(8.w),

          // Add Row Button
          FilledButton.icon(
            onPressed: () => _openInsertModal(state),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text("Add Row"),
            style: FilledButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
              textStyle: GoogleFonts.outfit(fontSize: 12.sp, fontWeight: FontWeight.bold),
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildResultsView(SqliteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (state.isQueryExecuting) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            Gap(12),
            Text("Loading records..."),
          ],
        ),
      );
    }

    // Display formatted SQL errors if any
    if (state.queryError != null) {
      return Scrollbar(
        controller: _errorScrollController,
        child: SingleChildScrollView(
          controller: _errorScrollController,
          padding: EdgeInsets.all(16.r),
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: isDark ? 0.15 : 0.08),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: Colors.red.withValues(alpha: 0.3),
                width: 1.r,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: Colors.redAccent, size: 20),
                    Gap(8.w),
                    Expanded(
                      child: Text(
                        "Execution Error",
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          color: Colors.redAccent,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded,
                          size: 16, color: Colors.redAccent),
                      tooltip: "Copy Error Log",
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: state.queryError!));
                        MyToast.success("Copied error log");
                      },
                    ),
                  ],
                ),
                Gap(8.h),
                Text(
                  state.queryError!,
                  style: TextStyle(
                    fontFamily: "monospace",
                    color: isDark ? Colors.red[300] : Colors.red[800],
                    fontSize: 12.sp,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final result = state.queryResult;
    if (result == null) {
      return const Center(child: Text("Select a table or run a query"));
    }

    if (!result.isSelectQuery) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Colors.green, size: 48),
              Gap(12.h),
              Text(
                "Query Executed",
                style: GoogleFonts.outfit(fontSize: 16.sp, fontWeight: FontWeight.bold),
              ),
              Gap(6.h),
              Text(
                result.message,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (result.rows.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_rounded, size: 48.sp, color: Colors.grey[400]),
              Gap(12.h),
              Text(
                _currentSearch.isNotEmpty
                    ? "No matching records found"
                    : "Table is empty (0 rows)",
                style: GoogleFonts.outfit(fontSize: 15.sp, fontWeight: FontWeight.w600),
              ),

              Gap(6.h),
              if (_currentSearch.isNotEmpty)
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                  child: const Text("Clear filter"),
                )
              else if (state.activeTable != null)
                FilledButton.icon(
                  onPressed: () => _openInsertModal(state),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text("Insert First Row"),
                ),
            ],
          ),
        ),
      );
    }

    final columns = result.columns;
    final rows = result.rows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Metrics & Safety Limit Banner
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111827) : const Color(0xFFF1F5F9),
            border: Border(
              bottom: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.4),
                width: 1.r,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 14.sp, color: Colors.grey[500]),
              Gap(6.w),
              Expanded(
                child: Text(
                  "${rows.length} rows displayed (Safety limit: 100 max)",
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ),
              Text(
                "${result.executionTimeMs} ms",
                style: GoogleFonts.outfit(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),

        // Interactive Data Grid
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
                  child: DataTable(
                    headingRowHeight: 40.h,
                    dataRowMinHeight: 44.h,
                    dataRowMaxHeight: 52.h,
                    horizontalMargin: 12.w,
                    columnSpacing: 18.w,
                    headingRowColor: WidgetStateProperty.all(
                      theme.primaryColor.withValues(alpha: isDark ? 0.12 : 0.06),
                    ),
                    columns: [
                      DataColumn(
                        label: Text("#",
                            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                      ),
                      ...columns.map((col) {
                        return DataColumn(
                          label: Text(
                            col,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.sp,
                              color: theme.primaryColor,
                            ),
                          ),
                        );
                      }),
                      DataColumn(
                        label: Text(
                          "Actions",
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],

                    rows: List.generate(rows.length, (index) {
                      final row = rows[index];
                      final rowNumber = (state.tableOffset + index + 1);

                      return DataRow(
                        onSelectChanged: (_) {
                          if (state.activeTable != null) {
                            RecordDetailSheet.show(
                              context: context,
                              tableName: state.activeTable!,
                              row: row,
                              onEdit: () => _openEditModal(
                                  state.activeTable!, row, columns),
                              onDelete: () =>
                                  _confirmDelete(state.activeTable!, row),
                            );
                          }
                        },
                        cells: [
                          DataCell(
                            Text(
                              "$rowNumber",
                              style: GoogleFonts.outfit(
                                fontSize: 11.sp,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                          ...columns.map((col) {
                            final val = row[col];
                            final isNull = val == null;
                            return DataCell(
                              ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: 180.w),
                                child: Text(
                                  isNull ? "NULL" : val.toString(),
                                  style: isNull
                                      ? GoogleFonts.outfit(
                                          color: Colors.red[300],
                                          fontStyle: FontStyle.italic,
                                          fontSize: 12.sp,
                                        )
                                      : TextStyle(
                                          fontFamily: "monospace",
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87,
                                          fontSize: 12.sp,
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            );
                          }),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, size: 16),
                                  tooltip: "Edit Row",
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  color: theme.primaryColor,
                                  onPressed: () {
                                    if (state.activeTable != null) {
                                      _openEditModal(
                                          state.activeTable!, row, columns);
                                    }
                                  },
                                ),
                                Gap(10.w),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 16),
                                  tooltip: "Delete Row",
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  color: Colors.redAccent,
                                  onPressed: () {
                                    if (state.activeTable != null) {
                                      _confirmDelete(state.activeTable!, row);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Pagination Bar
        if (state.activeTable != null) _buildPaginationBar(state),
      ],
    );
  }

  Widget _buildPaginationBar(SqliteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final total = state.activeTableRowCount ?? 0;
    final offset = state.tableOffset;
    final limit = state.tableLimit;
    final hasPrev = offset > 0;
    final hasNext = (offset + limit) < total;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131B2E) : Colors.white,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.5),
            width: 1.r,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            total > 0
                ? "Page ${(offset / limit).floor() + 1} of ${((total - 1) / limit).floor() + 1}"
                : "0 records",
            style: GoogleFonts.outfit(
              fontSize: 12.sp,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: hasPrev
                    ? () {
                        ref.read(sqliteDbProvider.notifier).fetchTableData(
                              offset: (offset - limit).clamp(0, total),
                              searchQuery: _currentSearch,
                            );
                      }
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: hasNext
                    ? () {
                        ref.read(sqliteDbProvider.notifier).fetchTableData(
                              offset: offset + limit,
                              searchQuery: _currentSearch,
                            );
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSqlConsole(SqliteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final editorBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.6),
            width: 1.r,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header of SQL console
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 8.h, 8.w, 4.h),
            child: Row(
              children: [
                Icon(Icons.terminal_rounded,
                    size: 16.sp, color: theme.primaryColor),
                Gap(8.w),
                Text(
                  "SQL Query Terminal",
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
                Gap(8.w),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    "Auto LIMIT 100",
                    style: GoogleFonts.outfit(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w600,
                      color: theme.primaryColor,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => setState(() => _isSqlConsoleOpen = false),
                ),
              ],
            ),
          ),

          // Keyword quick chips
          SizedBox(
            height: 32.h,
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              scrollDirection: Axis.horizontal,
              itemCount: _sqlKeywords.length,
              separatorBuilder: (context, index) => Gap(6.w),
              itemBuilder: (context, index) {
                final kw = _sqlKeywords[index];
                return ActionChip(
                  label: Text(kw),
                  padding: EdgeInsets.zero,
                  labelPadding: EdgeInsets.symmetric(horizontal: 6.w),
                  labelStyle: GoogleFonts.outfit(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  onPressed: () {
                    final t = _sqlController.text;
                    _sqlController.text = t.isEmpty ? '$kw ' : '$t $kw ';
                    _sqlController.selection = TextSelection.collapsed(
                      offset: _sqlController.text.length,
                    );
                  },
                );
              },
            ),
          ),

          Gap(6.h),

          // Code text input area
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 10.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: editorBg,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.5),
                      ),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    child: TextField(
                      controller: _sqlController,
                      maxLines: 3,
                      minLines: 2,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontFamily: "monospace",
                      ),
                      decoration: InputDecoration(
                        hintText: "SELECT * FROM ...",
                        hintStyle: GoogleFonts.outfit(color: Colors.grey, fontSize: 13.sp),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
                Gap(8.w),
                IconButton.filled(
                  icon: const Icon(Icons.play_arrow_rounded),
                  tooltip: "Run Query",
                  onPressed: _executeCustomQuery,
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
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
