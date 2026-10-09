import 'dart:async';
import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:dblite/features/sqlite/widgets/advanced_filter_sheet.dart';
import 'package:dblite/features/sqlite/widgets/delete_confirmation_sheet.dart';
import 'package:dblite/features/sqlite/widgets/record_detail_sheet.dart';
import 'package:dblite/features/sqlite/widgets/record_form_sheet.dart';
import 'package:dblite/features/sqlite/widgets/sql_terminal_sheet.dart';
import 'package:dblite/features/sqlite/widgets/table_structure_sheet.dart';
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
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _errorScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  AdvancedFilterCriteria? _filterCriteria;
  bool _isHeaderVisible = true;
  bool _isSearching = false;
  String _currentSearchText = "";
  Timer? _searchDebounceTimer;

  final Set<int> _selectedRowIndices = {};
  bool get _isMultiSelectMode => _selectedRowIndices.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(sqliteDbProvider);
      if (state.config != null) {
        ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _verticalController.dispose();
    _horizontalController.dispose();
    _errorScrollController.dispose();
    super.dispose();
  }

  void _confirmBulkDelete(String tableName, List<Map<String, Object?>> rows) {
    final selectedRows = _selectedRowIndices
        .where((i) => i < rows.length)
        .map((i) => rows[i])
        .toList();

    if (selectedRows.isEmpty) {
      MyToast.info("No records selected");
      return;
    }

    DeleteConfirmationSheet.show(
      context,
      title: "Delete ${selectedRows.length} Records?",
      message:
          "Are you sure you want to delete ${selectedRows.length} selected record(s) from \"$tableName\"? This action cannot be undone.",
      confirmText: "Delete (${selectedRows.length})",
      onConfirm: () async {
        final success = await ref
            .read(sqliteDbProvider.notifier)
            .deleteMultipleRecords(tableName, selectedRows);

        if (success && mounted) {
          setState(() => _selectedRowIndices.clear());
        }
      },
    );
  }

  void _confirmDelete(String tableName, Map<String, Object?> row) {
    final rowid = row['_rowid_'] as int?;
    DeleteConfirmationSheet.show(
      context,
      title: "Delete Record?",
      message:
          "Are you sure you want to delete this row from \"$tableName\"? This action cannot be undone.",
      confirmText: "Delete",
      onConfirm: () {
        ref
            .read(sqliteDbProvider.notifier)
            .deleteRecord(tableName, rowid: rowid, originalRow: row);
      },
    );
  }

  void _openInsertModal(SqliteDbState state) {
    final activeTable = state.activeTable;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols =
        state.tableFields[activeTable] ?? (state.queryResult?.columns ?? []);
    if (cols.isEmpty) {
      MyToast.error("Table has no columns");
      return;
    }
    final colDetails = state.tableColumnDetails[activeTable] ?? [];

    RecordFormSheet.show(
      context: context,
      tableName: activeTable,
      columns: cols,
      columnDetails: colDetails,
      isEdit: false,
      onSave: (values) =>
          ref.read(sqliteDbProvider.notifier).insertRecord(activeTable, values),
    );
  }

  Future<void> _openTableStructure(SqliteDbState state) async {
    final activeTable = state.activeTable;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols = state.tableColumnDetails[activeTable] ?? [];
    final ddlSql = await ref
        .read(sqliteDbProvider.notifier)
        .getTableSchemaSql(activeTable);
    if (!mounted) return;
    TableStructureSheet.show(
      context,
      tableName: activeTable,
      ddlSql: ddlSql,
      columns: cols,
    );
  }

  void _openAdvancedFilter(SqliteDbState state) {
    final activeTable = state.activeTable;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols =
        state.tableFields[activeTable] ?? (state.queryResult?.columns ?? []);
    if (cols.isEmpty) {
      MyToast.error("Table has no columns");
      return;
    }

    AdvancedFilterSheet.show(
      context,
      columns: cols,
      initialCriteria: _filterCriteria,
      onApply: (criteria) {
        setState(() => _filterCriteria = criteria);
        ref
            .read(sqliteDbProvider.notifier)
            .fetchTableData(
              tableName: activeTable,
              customWhereClause: criteria.buildWhereClause(),
              orderBy: criteria.buildOrderByClause(),
              limit: criteria.limit,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
              offset: 0,
            );
      },
      onReset: () {
        setState(() => _filterCriteria = null);
        ref
            .read(sqliteDbProvider.notifier)
            .fetchTableData(
              tableName: activeTable,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
              offset: 0,
            );
      },
    );
  }

  void _onSearchChanged(String query, SqliteDbState state) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _currentSearchText = query.trim();
      });
      final activeTable = state.activeTable;
      if (activeTable != null) {
        ref
            .read(sqliteDbProvider.notifier)
            .fetchTableData(
              tableName: activeTable,
              offset: 0,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
              customWhereClause: _filterCriteria?.buildWhereClause(),
              orderBy: _filterCriteria?.buildOrderByClause(),
              limit: _filterCriteria?.limit,
            );
      }
    });
  }

  void _openEditModal(
    String tableName,
    Map<String, Object?> row,
    List<String> columns,
  ) {
    final rowid = row['_rowid_'] as int?;
    final colDetails =
        ref.read(sqliteDbProvider).tableColumnDetails[tableName] ?? [];
    RecordFormSheet.show(
      context: context,
      tableName: tableName,
      columns: columns,
      columnDetails: colDetails,
      initialValues: row,
      isEdit: true,
      onSave: (values) => ref
          .read(sqliteDbProvider.notifier)
          .updateRecord(
            tableName,
            rowid: rowid,
            values: values,
            originalRow: row,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sqliteState = ref.watch(sqliteDbProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDark
            ? AppColors.darkBackground
            : AppColors.lightBackground,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sqliteState.config?.name ?? "Database Studio",
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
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
            // Query Logs button with badge
            IconButton(
              icon: Badge(
                isLabelVisible: sqliteState.queryLogs.isNotEmpty,
                label: Text("${sqliteState.queryLogs.length}"),
                child: const Icon(Icons.receipt_long_outlined),
              ),
              tooltip: "Query Logs",
              onPressed: () => context.goToSqlLogs(),
            ),
            // SQL Terminal Sheet button
            IconButton(
              icon: const Icon(Icons.terminal_rounded),
              tooltip: "Open SQL Terminal",
              onPressed: () {
                SqlTerminalSheet.show(context);
              },
            ),
            // Refresh button
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh Database",
              onPressed: () {
                FocusScope.of(context).unfocus();
                ref.read(sqliteDbProvider.notifier).fetchDatabaseMetadata();
              },
            ),
          ],
        ),

        body: Column(
          children: [
            // Top Table Selector Bar (Toggleable)
            if (_isHeaderVisible) _buildTableSelector(sqliteState),

            // Main Content Area
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  FocusScope.of(context).unfocus();
                },
                child: Column(
                  children: [
                    // Visual Control Toolbar (Actions & Advanced Filter) (Toggleable)
                    if (_isHeaderVisible && sqliteState.activeTable != null)
                      _buildVisualToolbar(sqliteState),

                    // Table View or Custom Query Results
                    Expanded(child: _buildResultsView(sqliteState)),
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
            Icon(
              Icons.info_outline_rounded,
              size: 16.sp,
              color: Colors.grey[500],
            ),
            Gap(8.w),
            Expanded(
              child: Text(
                "No tables yet in this database",
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  color: Colors.grey[600],
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                SqlTerminalSheet.show(
                  context,
                  initialQuery:
                      "CREATE TABLE users (\n  id INTEGER PRIMARY KEY AUTOINCREMENT,\n  name TEXT NOT NULL,\n  email TEXT UNIQUE,\n  created_at DATETIME DEFAULT CURRENT_TIMESTAMP\n);",
                );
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
            checkmarkColor: AppColors.white,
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
                    padding: EdgeInsets.symmetric(
                      horizontal: 5.w,
                      vertical: 1.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      "${state.activeTableRowCount}",
                      style: GoogleFonts.outfit(
                        fontSize: 10.sp,
                        color: Colors.white,
                      ),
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
              setState(() {
                _selectedRowIndices.clear();
                _filterCriteria = null;
                _isSearching = false;
                _searchController.clear();
                _currentSearchText = "";
              });
              ref.read(sqliteDbProvider.notifier).setActiveTable(table);
            },
          );
        },
      ),
    );
  }

  Widget _buildVisualToolbar(SqliteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isFiltered =
        _filterCriteria != null && _filterCriteria!.hasActiveFilters;

    if (_isSearching) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 6.h),
        child: Container(
          height: 38.h,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            children: [
              Gap(10.w),
              Icon(
                Icons.search_rounded,
                size: 18.sp,
                color: theme.primaryColor,
              ),
              Gap(8.w),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  autofocus: true,
                  style: GoogleFonts.outfit(fontSize: 13.sp),
                  decoration: InputDecoration(
                    hintText: "Search in ${state.activeTable ?? 'table'}...",
                    hintStyle: GoogleFonts.outfit(
                      fontSize: 12.5.sp,
                      color: isDark ? Colors.grey[400] : Colors.grey[500],
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                  ),
                  onChanged: (val) => _onSearchChanged(val, state),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: "Close Search",
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                constraints: const BoxConstraints(),
                onPressed: () {
                  setState(() {
                    _isSearching = false;
                    _searchController.clear();
                  });
                  _onSearchChanged("", state);
                },
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 6.h, 12.w, 6.h),
      child: Row(
        children: [
          // Search Icon Button (primary color background, white icon)
          IconButton(
            onPressed: () {
              setState(() => _isSearching = true);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _searchFocusNode.requestFocus();
              });
            },
            icon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: Colors.white,
            ),
            tooltip: "Search table",
            style: IconButton.styleFrom(
              backgroundColor: theme.primaryColor,
              padding: EdgeInsets.all(8.r),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
          Gap(8.w),

          // Advanced Filter Button (Equally expanded)
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => _openAdvancedFilter(state),
              icon: Badge(
                isLabelVisible: isFiltered,
                label: Text("${_filterCriteria?.activeCount ?? 0}"),
                child: const Icon(Icons.filter_list_rounded, size: 15),
              ),
              label: Text(
                isFiltered ? "Filtered" : "Filter",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Gap(8.w),

          // Add Row Button (Equally expanded)
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _openInsertModal(state),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text(
                "Add Row",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Gap(8.w),

          // Table Structure / Code Button (Equally expanded)
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => _openTableStructure(state),
              icon: const Icon(Icons.schema_outlined, size: 15),
              label: const Text(
                "Structure",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
                textStyle: GoogleFonts.outfit(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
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

    // Only display full-screen error if there is NO query result to display!
    if (state.queryError != null && state.queryResult == null) {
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
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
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
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: Colors.redAccent,
                      ),
                      tooltip: "Copy Error Log",
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: state.queryError!),
                        );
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
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 48,
              ),
              Gap(12.h),
              Text(
                "Query Executed",
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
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

    final isFiltered =
        _filterCriteria != null && _filterCriteria!.hasActiveFilters;
    final isSearching = _currentSearchText.isNotEmpty;
    final hasFilterOrSearch = isFiltered || isSearching;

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
                hasFilterOrSearch
                    ? "No matching records found"
                    : "Table is empty (0 rows)",
                style: GoogleFonts.outfit(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),

              Gap(6.h),
              if (hasFilterOrSearch)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _filterCriteria = null;
                      _currentSearchText = "";
                      _searchController.clear();
                      _isSearching = false;
                    });
                    if (state.activeTable != null) {
                      ref
                          .read(sqliteDbProvider.notifier)
                          .fetchTableData(
                            tableName: state.activeTable,
                            offset: 0,
                          );
                    }
                  },
                  child: const Text("Clear filter / search"),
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
        // Multi-Selection Action Bar OR Metrics & Safety Limit Banner
        if (_isMultiSelectMode)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: isDark ? 0.2 : 0.1),
              border: Border(
                bottom: BorderSide(
                  color: theme.primaryColor.withValues(alpha: 0.4),
                  width: 1.r,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18.sp,
                  color: theme.primaryColor,
                ),
                Gap(8.w),
                Text(
                  "${_selectedRowIndices.length} selected",
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    if (_selectedRowIndices.length == rows.length) {
                      setState(() => _selectedRowIndices.clear());
                    } else {
                      setState(() {
                        _selectedRowIndices.clear();
                        _selectedRowIndices.addAll(
                          List.generate(rows.length, (i) => i),
                        );
                      });
                    }
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    _selectedRowIndices.length == rows.length
                        ? "Deselect All"
                        : "Select All",
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Gap(4.w),
                if (state.activeTable != null)
                  FilledButton.icon(
                    onPressed: () =>
                        _confirmBulkDelete(state.activeTable!, rows),
                    icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                    label: Text("Delete (${_selectedRowIndices.length})"),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      textStyle: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Gap(4.w),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: "Cancel Selection",
                  onPressed: () => setState(() => _selectedRowIndices.clear()),
                ),
              ],
            ),
          )
        else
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
                Icon(
                  Icons.info_outline_rounded,
                  size: 14.sp,
                  color: Colors.grey[500],
                ),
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
                if (state.activeTable != null && rows.isNotEmpty) ...[
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedRowIndices.clear();
                        _selectedRowIndices.add(0);
                      });
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.w),
                      child: Text(
                        "Select rows",
                        style: GoogleFonts.outfit(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                    ),
                  ),
                  Gap(8.w),
                ],
                Text(
                  "${result.executionTimeMs} ms",
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                Gap(6.w),
                // Compact icon button at the far right corner to toggle header
                IconButton(
                  icon: Icon(
                    _isHeaderVisible
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20.sp,
                    color: theme.primaryColor,
                  ),
                  tooltip: _isHeaderVisible ? "Hide Header" : "Show Header",
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => _isHeaderVisible = !_isHeaderVisible),
                ),
              ],
            ),
          ),

        // Interactive Data Grid (With bottom padding so last row is never hidden by scrollbar)
        Expanded(
          child: Scrollbar(
            controller: _verticalController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _verticalController,
              scrollDirection: Axis.vertical,
              padding: EdgeInsets.only(bottom: 24.h),
              child: Scrollbar(
                controller: _horizontalController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 32.h),
                    child: DataTable(
                      showCheckboxColumn: _isMultiSelectMode,
                      headingRowHeight: 40.h,
                      dataRowMinHeight: 48.h,
                      dataRowMaxHeight: 56.h,
                      horizontalMargin: 12.w,
                      columnSpacing: 18.w,
                      headingRowColor: WidgetStateProperty.all(
                        theme.primaryColor.withValues(
                          alpha: isDark ? 0.12 : 0.06,
                        ),
                      ),
                      columns: [
                        DataColumn(
                          label: Text(
                            "#",
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],

                      rows: List.generate(rows.length, (index) {
                        final row = rows[index];
                        final rowNumber = (state.tableOffset + index + 1);

                        return DataRow(
                          selected: _selectedRowIndices.contains(index),
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            setState(() {
                              if (_selectedRowIndices.contains(index)) {
                                _selectedRowIndices.remove(index);
                              } else {
                                _selectedRowIndices.add(index);
                              }
                            });
                          },
                          onSelectChanged: (isSelected) {
                            if (_isMultiSelectMode) {
                              setState(() {
                                if (_selectedRowIndices.contains(index)) {
                                  _selectedRowIndices.remove(index);
                                } else {
                                  _selectedRowIndices.add(index);
                                }
                              });
                            } else {
                              // Only show record details when row is clicked, never during multiple selection
                              if (state.activeTable != null) {
                                RecordDetailSheet.show(
                                  context: context,
                                  tableName: state.activeTable!,
                                  row: row,
                                  onEdit: () => _openEditModal(
                                    state.activeTable!,
                                    row,
                                    columns,
                                  ),
                                  onDelete: () =>
                                      _confirmDelete(state.activeTable!, row),
                                );
                              }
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
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  size: 18,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: "Row Actions",
                                onSelected: (value) {
                                  if (state.activeTable == null) return;
                                  final tableName = state.activeTable!;
                                  if (value == 'details') {
                                    RecordDetailSheet.show(
                                      context: context,
                                      tableName: tableName,
                                      row: row,
                                      onEdit: () => _openEditModal(
                                        tableName,
                                        row,
                                        columns,
                                      ),
                                      onDelete: () =>
                                          _confirmDelete(tableName, row),
                                    );
                                  } else if (value == 'edit') {
                                    _openEditModal(tableName, row, columns);
                                  } else if (value == 'select') {
                                    setState(
                                      () => _selectedRowIndices.add(index),
                                    );
                                  } else if (value == 'delete') {
                                    _confirmDelete(tableName, row);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  PopupMenuItem(
                                    value: 'details',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.visibility_outlined,
                                          size: 18.sp,
                                        ),
                                        Gap(10.w),
                                        Text(
                                          "View Details",
                                          style: GoogleFonts.outfit(
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit_outlined,
                                          size: 18.sp,
                                          color: theme.primaryColor,
                                        ),
                                        Gap(10.w),
                                        Text(
                                          "Edit Record",
                                          style: GoogleFonts.outfit(
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'select',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.checklist_rounded,
                                          size: 18.sp,
                                          color: Colors.blueAccent,
                                        ),
                                        Gap(10.w),
                                        Text(
                                          "Select Row",
                                          style: GoogleFonts.outfit(
                                            fontSize: 13.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuDivider(),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18.sp,
                                          color: Colors.redAccent,
                                        ),
                                        Gap(10.w),
                                        Text(
                                          "Delete Record",
                                          style: GoogleFonts.outfit(
                                            fontSize: 13.sp,
                                            color: Colors.redAccent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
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
                        ref
                            .read(sqliteDbProvider.notifier)
                            .fetchTableData(
                              offset: (offset - limit).clamp(0, total),
                              searchQuery: _currentSearchText.isEmpty
                                  ? null
                                  : _currentSearchText,
                              customWhereClause: _filterCriteria
                                  ?.buildWhereClause(),
                              orderBy: _filterCriteria?.buildOrderByClause(),
                            );
                      }
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: hasNext
                    ? () {
                        ref
                            .read(sqliteDbProvider.notifier)
                            .fetchTableData(
                              offset: offset + limit,
                              searchQuery: _currentSearchText.isEmpty
                                  ? null
                                  : _currentSearchText,
                              customWhereClause: _filterCriteria
                                  ?.buildWhereClause(),
                              orderBy: _filterCriteria?.buildOrderByClause(),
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
}
