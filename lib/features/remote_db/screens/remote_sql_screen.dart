import 'dart:async';
import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/config/theme/app_colors.dart';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/services/ad_service.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/banner_ad_widget.dart';
import 'package:dblite/features/remote_db/models/remote_db_state.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:dblite/features/remote_db/widgets/remote_sql_terminal_sheet.dart';
import 'package:dblite/features/sqlite/widgets/advanced_filter_sheet.dart';
import 'package:dblite/features/sqlite/widgets/delete_confirmation_sheet.dart';
import 'package:dblite/features/sqlite/widgets/record_detail_sheet.dart';
import 'package:dblite/features/remote_db/widgets/remote_record_form_sheet.dart';
import 'package:dblite/features/sqlite/widgets/table_structure_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class RemoteSqlScreen extends ConsumerStatefulWidget {
  const RemoteSqlScreen({super.key});

  @override
  ConsumerState<RemoteSqlScreen> createState() => _RemoteSqlScreenState();
}

class _RemoteSqlScreenState extends ConsumerState<RemoteSqlScreen> {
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

  late final RemoteDbNotifier _remoteDbNotifier;

  @override
  void initState() {
    super.initState();
    AdService.trackEditorOpen();
    _remoteDbNotifier = ref.read(remoteDbProvider.notifier);
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _verticalController.dispose();
    _horizontalController.dispose();
    _errorScrollController.dispose();
    _remoteDbNotifier.disconnect();
    super.dispose();
  }

  String _buildWhereClauseForRow(
    String tableName,
    Map<String, dynamic> row,
    RemoteDbState state,
  ) {
    final engineType = state.config?.engineType ?? DatabaseEngineType.mysql;
    final quote = engineType == DatabaseEngineType.postgresql ? '"' : '`';
    final colDetails = state.tableColumnDetails[tableName] ?? [];

    // 1. Check primary key columns
    final pkCols = colDetails.where((c) => c.isPrimaryKey).toList();
    if (pkCols.isNotEmpty) {
      return pkCols
          .map((pk) {
            final val = row[pk.name];
            if (val == null) return '$quote${pk.name}$quote IS NULL';
            return val is String
                ? '$quote${pk.name}$quote = '
                      "'$val'"
                : '$quote${pk.name}$quote = $val';
          })
          .join(' AND ');
    }

    // 2. Check for common id fields
    for (final idKey in ['id', 'ID', 'Id', '_id']) {
      if (row.containsKey(idKey) && row[idKey] != null) {
        final val = row[idKey];
        return val is String
            ? '$quote$idKey$quote = '
                  "'$val'"
            : '$quote$idKey$quote = $val';
      }
    }

    // 3. Fallback: match first 2-3 non-null entries
    final nonNullEntries = row.entries
        .where((e) => e.value != null)
        .take(3)
        .toList();
    if (nonNullEntries.isNotEmpty) {
      return nonNullEntries
          .map((e) {
            final val = e.value;
            return val is String
                ? '$quote${e.key}$quote = '
                      "'$val'"
                : '$quote${e.key}$quote = $val';
          })
          .join(' AND ');
    }

    return '1=1';
  }

  void _confirmBulkDelete(String tableName, List<Map<String, dynamic>> rows) {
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
            .read(remoteDbProvider.notifier)
            .deleteMultipleRecords(tableName, selectedRows);

        if (success && mounted) {
          setState(() => _selectedRowIndices.clear());
          MyToast.success("Selected records deleted");
        }
      },
    );
  }

  void _confirmDelete(
    String tableName,
    Map<String, dynamic> row,
    RemoteDbState state,
  ) {
    final whereClause = _buildWhereClauseForRow(tableName, row, state);

    DeleteConfirmationSheet.show(
      context,
      title: "Delete Record?",
      message:
          "Are you sure you want to delete this row from \"$tableName\"? This action cannot be undone.",
      confirmText: "Delete",
      onConfirm: () async {
        final ok = await ref
            .read(remoteDbProvider.notifier)
            .deleteRecord(whereClause);
        if (ok) {
          MyToast.success("Record deleted");
        }
      },
    );
  }

  Future<void> _openInsertModal(RemoteDbState state) async {
    final activeTable = state.activeTableOrCollection;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols = state.tableFields[activeTable] ?? state.columns;
    if (cols.isEmpty) {
      MyToast.error("Table has no columns");
      return;
    }
    var colDetails = state.tableColumnDetails[activeTable] ?? [];
    if (colDetails.isEmpty) {
      colDetails = await ref
          .read(remoteDbProvider.notifier)
          .fetchColumnsForTable(activeTable);
    }
    if (!mounted) return;

    RemoteRecordFormSheet.show(
      context: context,
      tableName: activeTable,
      columns: cols,
      columnDetails: colDetails,
      isEdit: false,
      onSave: (values) =>
          ref.read(remoteDbProvider.notifier).insertRecord(values),
    );
  }

  Future<void> _openTableStructure(RemoteDbState state) async {
    final activeTable = state.activeTableOrCollection;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols = state.tableColumnDetails[activeTable] ?? [];
    final ddlSql = await ref
        .read(remoteDbProvider.notifier)
        .getTableSchemaSql(activeTable);
    if (!mounted) return;
    TableStructureSheet.show(
      context,
      tableName: activeTable,
      ddlSql: ddlSql,
      columns: cols,
    );
  }

  void _openAdvancedFilter(RemoteDbState state) {
    final activeTable = state.activeTableOrCollection;
    if (activeTable == null) {
      MyToast.error("Please select a table first");
      return;
    }
    final cols = state.tableFields[activeTable] ?? state.columns;
    if (cols.isEmpty) {
      MyToast.error("Table has no columns");
      return;
    }

    AdvancedFilterSheet.show(
      context,
      columns: cols,
      initialCriteria: _filterCriteria,
      engineType: state.config?.engineType,
      onApply: (criteria) {
        setState(() => _filterCriteria = criteria);
        ref
            .read(remoteDbProvider.notifier)
            .loadData(
              offset: 0,
              customWhereClause: criteria.buildWhereClause(
                engineType: state.config?.engineType,
              ),
              orderBy: criteria.buildOrderByClause(
                engineType: state.config?.engineType,
              ),
              limit: criteria.limit,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
            );
      },
      onReset: () {
        setState(() => _filterCriteria = null);
        ref
            .read(remoteDbProvider.notifier)
            .loadData(
              offset: 0,
              clearWhereClause: true,
              clearOrderBy: true,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
            );
      },
    );
  }

  void _onSearchChanged(String query, RemoteDbState state) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _currentSearchText = query.trim();
      });
      if (state.activeTableOrCollection != null) {
        ref
            .read(remoteDbProvider.notifier)
            .loadData(
              offset: 0,
              searchQuery: _currentSearchText.isEmpty
                  ? null
                  : _currentSearchText,
              clearSearch: _currentSearchText.isEmpty,
              customWhereClause: _filterCriteria?.buildWhereClause(
                engineType: state.config?.engineType,
              ),
              orderBy: _filterCriteria?.buildOrderByClause(
                engineType: state.config?.engineType,
              ),
              limit: _filterCriteria?.limit,
            );
      }
    });
  }

  Future<void> _openEditModal(
    String tableName,
    Map<String, dynamic> row,
    List<String> columns,
    RemoteDbState state,
  ) async {
    final whereClause = _buildWhereClauseForRow(tableName, row, state);
    var colDetails = state.tableColumnDetails[tableName] ?? [];
    if (colDetails.isEmpty) {
      colDetails = await ref
          .read(remoteDbProvider.notifier)
          .fetchColumnsForTable(tableName);
    }
    if (!mounted) return;

    RemoteRecordFormSheet.show(
      context: context,
      tableName: tableName,
      columns: columns,
      columnDetails: colDetails,
      initialValues: row,
      isEdit: true,
      onSave: (values) =>
          ref.read(remoteDbProvider.notifier).updateRecord(values, whereClause),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(remoteDbProvider);
    final engineType = state.config?.engineType ?? DatabaseEngineType.mysql;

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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              ref.read(remoteDbProvider.notifier).disconnect();
              Navigator.of(context).pop();
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.config?.name ?? "${engineType.name} Studio",
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "${state.config?.host ?? 'localhost'}:${state.config?.port ?? engineType.defaultPort} • ${state.config?.databaseName ?? ''}",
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
                isLabelVisible: state.queryLogs.isNotEmpty,
                label: Text("${state.queryLogs.length}"),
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
                RemoteSqlTerminalSheet.show(context);
              },
            ),
            // Refresh button
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh Database",
              onPressed: () {
                FocusScope.of(context).unfocus();
                ref.read(remoteDbProvider.notifier).loadData();
              },
            ),
          ],
        ),

        body: state.isConnecting
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: theme.primaryColor),
                    Gap(16.h),
                    Text(
                      "Connecting to ${engineType.name}...",
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            : state.error != null && !state.isConnected
            ? Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48.sp,
                        color: Colors.redAccent,
                      ),
                      Gap(16.h),
                      Text(
                        "Connection Error",
                        style: GoogleFonts.outfit(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Gap(8.h),
                      Text(
                        state.error!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.firaCode(
                          fontSize: 12.sp,
                          color: Colors.redAccent,
                        ),
                      ),
                      Gap(20.h),
                      FilledButton.icon(
                        onPressed: () {
                          if (state.config != null) {
                            ref
                                .read(remoteDbProvider.notifier)
                                .connectAndOpen(state.config!);
                          }
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text("Retry Connection"),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  // Top Table Selector Bar (Toggleable)
                  if (_isHeaderVisible) _buildTableSelector(state),

                  // Main Content Area
                  Expanded(
                    child: Column(
                      children: [
                        // Visual Control Toolbar (Actions & Advanced Filter) (Toggleable)
                        if (_isHeaderVisible &&
                            state.tablesOrCollections.isNotEmpty &&
                            state.activeTableOrCollection != null)
                          _buildVisualToolbar(state),

                        // Table View or Custom Query Results
                        Expanded(child: _buildResultsView(state)),
                      ],
                    ),
                  ),

                  const BannerAdWidget(),
                ],
              ),
      ),
    );
  }

  Widget _buildTableSelector(RemoteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (state.tablesOrCollections.isEmpty) {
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
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              tooltip: "Refresh Tables",
              onPressed: () =>
                  ref.read(remoteDbProvider.notifier).refreshTables(),
            ),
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
      child: Row(
        children: [
          // Refresh Button
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            tooltip: "Refresh Tables",
            constraints: const BoxConstraints(),
            onPressed: () =>
                ref.read(remoteDbProvider.notifier).refreshTables(),
          ),
          VerticalDivider(
            width: 1,
            indent: 10,
            endIndent: 10,
            color: theme.dividerColor.withValues(alpha: 0.4),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              scrollDirection: Axis.horizontal,
              itemCount: state.tablesOrCollections.length,
              separatorBuilder: (context, index) => Gap(8.w),
              itemBuilder: (context, index) {
                final table = state.tablesOrCollections[index];
                final isSelected = state.activeTableOrCollection == table;

                return ChoiceChip(
                    checkmarkColor: AppColors.white,
                    showCheckmark: false,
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
                        if (isSelected &&
                            state.activeTableRowCount != null) ...[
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
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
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
                      ref
                          .read(remoteDbProvider.notifier)
                          .selectTableOrCollection(table);
                    },
                  );
                },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualToolbar(RemoteDbState state) {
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
                    hintText:
                        "Search in ${state.activeTableOrCollection ?? 'table'}...",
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
                  _searchDebounceTimer?.cancel();
                  setState(() {
                    _isSearching = false;
                    _searchController.clear();
                    _currentSearchText = "";
                  });
                  if (state.activeTableOrCollection != null) {
                    ref
                        .read(remoteDbProvider.notifier)
                        .loadData(
                          offset: 0,
                          clearSearch: true,
                          customWhereClause: _filterCriteria?.buildWhereClause(
                            engineType: state.config?.engineType,
                          ),
                          orderBy: _filterCriteria?.buildOrderByClause(
                            engineType: state.config?.engineType,
                          ),
                          limit: _filterCriteria?.limit,
                        );
                  }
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

          // Table Structure Button
          IconButton(
            onPressed: state.activeTableOrCollection != null
                ? () => _openTableStructure(state)
                : null,
            icon: const Icon(
              Icons.schema_outlined,
              size: 18,
              color: Colors.white,
            ),
            tooltip: "Table Structure",
            style: IconButton.styleFrom(
              backgroundColor: theme.primaryColor,
              padding: EdgeInsets.all(8.r),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),

          Gap(4.w),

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
        ],
      ),
    );
  }

  Widget _buildResultsView(RemoteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (state.isLoadingData) {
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

    if (state.error != null && state.rows.isEmpty) {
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
                        Clipboard.setData(ClipboardData(text: state.error!));
                        MyToast.success("Copied error log");
                      },
                    ),
                  ],
                ),
                Gap(8.h),
                Text(
                  state.error!,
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

    final columns = state.columns;
    final rows = state.rows;

    if (state.tablesOrCollections.isEmpty ||
        state.activeTableOrCollection == null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.table_chart_outlined,
                size: 52.sp,
                color: Colors.grey[400],
              ),
              Gap(12.h),
              Text(
                "No tables in database",
                style: GoogleFonts.outfit(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
              Gap(6.h),
              Text(
                "Use the SQL terminal to execute CREATE TABLE statements",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 12.sp,
                  color: Colors.grey[500],
                ),
              ),
              Gap(16.h),
              FilledButton.icon(
                onPressed: () => RemoteSqlTerminalSheet.show(context),
                icon: const Icon(Icons.terminal_rounded, size: 18),
                label: const Text("Open SQL Terminal"),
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

    if (rows.isEmpty) {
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
                    _searchDebounceTimer?.cancel();
                    setState(() {
                      _filterCriteria = null;
                      _currentSearchText = "";
                      _searchController.clear();
                      _isSearching = false;
                    });
                    ref
                        .read(remoteDbProvider.notifier)
                        .loadData(
                          offset: 0,
                          clearSearch: true,
                          clearWhereClause: true,
                          clearOrderBy: true,
                        );
                  },
                  child: const Text("Clear filter / search"),
                )
              else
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

    final baseHeaderStyle = GoogleFonts.outfit(fontWeight: FontWeight.bold);
    final headerStyle = GoogleFonts.outfit(
      fontWeight: FontWeight.bold,
      fontSize: 12.sp,
      color: theme.primaryColor,
    );
    final rowNumberStyle = GoogleFonts.outfit(
      fontSize: 11.sp,
      color: Colors.grey,
    );
    final nullStyle = GoogleFonts.outfit(
      color: Colors.red[300],
      fontStyle: FontStyle.italic,
      fontSize: 12.sp,
    );
    final cellStyle = TextStyle(
      fontFamily: "monospace",
      color: isDark ? Colors.white : Colors.black87,
      fontSize: 12.sp,
    );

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
                if (state.activeTableOrCollection != null)
                  FilledButton.icon(
                    onPressed: () => _confirmBulkDelete(
                      state.activeTableOrCollection!,
                      rows,
                    ),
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
                    "${rows.length} rows displayed (Safety limit: ${state.limit} max)",
                    style: GoogleFonts.outfit(
                      fontSize: 11.sp,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ),
                if (rows.isNotEmpty) ...[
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
                  "${state.lastQueryResult?.executionTimeMs ?? 0} ms",
                  style: GoogleFonts.outfit(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                Gap(6.w),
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

        // Interactive Data Grid
        Expanded(
          child: Scrollbar(
            controller: _verticalController,
            interactive: false,
            notificationPredicate: (notif) =>
                notif.metrics.axis == Axis.vertical,
            child: Scrollbar(
              controller: _horizontalController,
              interactive: false,
              notificationPredicate: (notif) =>
                  notif.metrics.axis == Axis.horizontal,
              child: SingleChildScrollView(
                controller: _verticalController,
                scrollDirection: Axis.vertical,
                physics: const ClampingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.only(bottom: 24.h),
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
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
                        DataColumn(label: Text("#", style: baseHeaderStyle)),
                        ...columns.map((col) {
                          return DataColumn(
                            label: Text(col, style: headerStyle),
                          );
                        }),
                        DataColumn(
                          label: Text("Actions", style: baseHeaderStyle),
                        ),
                      ],
                      rows: List.generate(rows.length, (index) {
                        final row = rows[index];
                        final rowNumber = (state.offset + index + 1);

                        return DataRow(
                          selected: _selectedRowIndices.contains(index),
                          onSelectChanged: _isMultiSelectMode
                              ? (isSelected) {
                                  setState(() {
                                    if (_selectedRowIndices.contains(index)) {
                                      _selectedRowIndices.remove(index);
                                    } else {
                                      _selectedRowIndices.add(index);
                                    }
                                  });
                                }
                              : null,
                          cells: [
                            DataCell(
                              Text("$rowNumber", style: rowNumberStyle),
                              onTap: () {
                                if (state.activeTableOrCollection != null) {
                                  RecordDetailSheet.show(
                                    context: context,
                                    tableName: state.activeTableOrCollection!,
                                    row: row,
                                    onEdit: () => _openEditModal(
                                      state.activeTableOrCollection!,
                                      row,
                                      columns,
                                      state,
                                    ),
                                    onDelete: () => _confirmDelete(
                                      state.activeTableOrCollection!,
                                      row,
                                      state,
                                    ),
                                  );
                                }
                              },
                            ),
                            ...columns.map((col) {
                              final val = row[col];
                              final isNull = val == null;
                              return DataCell(
                                ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: 180.w),
                                  child: Text(
                                    isNull ? "NULL" : val.toString(),
                                    style: isNull ? nullStyle : cellStyle,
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
                                  if (state.activeTableOrCollection == null) {
                                    return;
                                  }
                                  final tableName =
                                      state.activeTableOrCollection!;
                                  if (value == 'details') {
                                    RecordDetailSheet.show(
                                      context: context,
                                      tableName: tableName,
                                      row: row,
                                      onEdit: () => _openEditModal(
                                        tableName,
                                        row,
                                        columns,
                                        state,
                                      ),
                                      onDelete: () =>
                                          _confirmDelete(tableName, row, state),
                                    );
                                  } else if (value == 'edit') {
                                    _openEditModal(
                                      tableName,
                                      row,
                                      columns,
                                      state,
                                    );
                                  } else if (value == 'select') {
                                    setState(
                                      () => _selectedRowIndices.add(index),
                                    );
                                  } else if (value == 'delete') {
                                    _confirmDelete(tableName, row, state);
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
        if (state.activeTableOrCollection != null) _buildPaginationBar(state),
      ],
    );
  }

  Widget _buildPaginationBar(RemoteDbState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final total = state.activeTableRowCount ?? 0;
    final offset = state.offset;
    final limit = state.limit;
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
                            .read(remoteDbProvider.notifier)
                            .loadData(
                              offset: (offset - limit).clamp(0, total),
                              searchQuery: _currentSearchText.isEmpty
                                  ? null
                                  : _currentSearchText,
                              customWhereClause: _filterCriteria
                                  ?.buildWhereClause(
                                    engineType: state.config?.engineType,
                                  ),
                              orderBy: _filterCriteria?.buildOrderByClause(
                                engineType: state.config?.engineType,
                              ),
                            );
                      }
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: hasNext
                    ? () {
                        ref
                            .read(remoteDbProvider.notifier)
                            .loadData(
                              offset: offset + limit,
                              searchQuery: _currentSearchText.isEmpty
                                  ? null
                                  : _currentSearchText,
                              customWhereClause: _filterCriteria
                                  ?.buildWhereClause(
                                    engineType: state.config?.engineType,
                                  ),
                              orderBy: _filterCriteria?.buildOrderByClause(
                                engineType: state.config?.engineType,
                              ),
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
