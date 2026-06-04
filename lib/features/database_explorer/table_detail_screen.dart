import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../shared/database/db_service.dart';
import 'package:dblite/theme/theme.dart';
import '../../routes/app_routes.dart';
import 'explorer_state.dart';
import 'schema_models.dart';

class TableDetailScreen extends ConsumerStatefulWidget {
  const TableDetailScreen({super.key});

  @override
  ConsumerState<TableDetailScreen> createState() => _TableDetailScreenState();
}

class _TableDetailScreenState extends ConsumerState<TableDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _tableName;
  bool _isInit = false;

  // Data Viewer state
  bool _isLoadingData = false;
  List<Map<String, Object?>> _rows = [];
  List<String> _columns = [];
  int _totalRows = 0;
  int _currentPage = 1;
  static const int _rowsPerPage = 20;

  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      _tableName = GoRouterState.of(context).extra as String;
      _loadTableData();
      _isInit = true;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Load records from SQLite with pagination and search
  Future<void> _loadTableData() async {
    setState(() => _isLoadingData = true);

    final dbService = ref.read(dbServiceProvider);

    try {
      // 1. Get Columns list
      final schemaState = ref.read(explorerProvider);
      final colsList = schemaState.tableSchemas[_tableName] ?? [];
      _columns = colsList.map((c) => c.name).toList();

      // 2. Count total rows matching search query
      String countSql = "SELECT COUNT(*) as count FROM '$_tableName'";
      List<String> args = [];
      if (_searchQuery.trim().isNotEmpty) {
        final q = '%${_searchQuery.trim()}%';
        final conditions = _columns.map((c) => "\"$c\" LIKE ?").join(" OR ");
        countSql += " WHERE $conditions";
        args = List.filled(_columns.length, q);
      }

      final countResult = await dbService.db!.rawQuery(countSql, args);
      _totalRows = countResult.first['count'] as int? ?? 0;

      // 3. Load paginated rows
      String dataSql = "SELECT * FROM '$_tableName'";
      if (_searchQuery.trim().isNotEmpty) {
        final conditions = _columns.map((c) => "\"$c\" LIKE ?").join(" OR ");
        dataSql += " WHERE $conditions";
      }
      dataSql +=
          " LIMIT $_rowsPerPage OFFSET ${(_currentPage - 1) * _rowsPerPage}";

      _rows = await dbService.db!.rawQuery(dataSql, args);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load table data: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
      _rows = [];
      _totalRows = 0;
    } finally {
      if (mounted) {
        setState(() => _isLoadingData = false);
      }
    }
  }

  // Delete a record permanently
  Future<void> _deleteRecord(Map<String, Object?> row) async {
    final schemaState = ref.read(explorerProvider);
    final colsList = schemaState.tableSchemas[_tableName] ?? [];

    // Find primary key columns
    final pkCols = colsList.where((c) => c.isPrimaryKey).toList();

    // If no primary key, warn user and use all columns as identifier (composite)
    final identifyingCols = pkCols.isNotEmpty ? pkCols : colsList;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Row?'),
        content: const Text(
          'Are you sure you want to delete this row permanently?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (proceed == true) {
      final dbService = ref.read(dbServiceProvider);
      try {
        final whereClause = identifyingCols
            .map((c) => "\"${c.name}\" = ?")
            .join(" AND ");

        final sql = "DELETE FROM '$_tableName' WHERE $whereClause;";
        final result = await dbService.executeSql(sql);

        if (result.isSuccess) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Row deleted successfully'),
                backgroundColor: AppTheme.accentColor,
              ),
            );
          }
          // Refresh lists
          _loadTableData();
          ref.read(explorerProvider.notifier).refreshSchema();
        } else {
          throw Exception(result.errorMessage);
        }
      } catch (e) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Delete Failed'),
              content: Text(e.toString()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final explorerState = ref.watch(explorerProvider);
    final columnsSchema = explorerState.tableSchemas[_tableName] ?? [];
    final createTableSql = explorerState.objectSqls[_tableName] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(_tableName),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          tabs: const [
            Tab(text: 'Data'),
            Tab(text: 'Columns & Schema'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDataViewerTab(isDark),
          _buildSchemaViewerTab(columnsSchema, createTableSql, isDark),
        ],
      ),
    );
  }

  Widget _buildDataViewerTab(bool isDark) {
    final maxPage = (_totalRows / _rowsPerPage).ceil() == 0
        ? 1
        : (_totalRows / _rowsPerPage).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Table Search & Action header
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38.h,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                        _currentPage = 1;
                      });
                      _loadTableData();
                    },
                    style: TextStyle(fontSize: 12.sp),
                    decoration: InputDecoration(
                      hintText: 'Search rows...',
                      prefixIcon: const Icon(Icons.search, size: 16),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              ElevatedButton.icon(
                onPressed: () async {
                  // Navigate to Visual CRUD form screen for "Add row"
                  await context.goToCrud(tableName: _tableName, row: null);
                  _loadTableData();
                  ref.read(explorerProvider.notifier).refreshSchema();
                },
                icon: const Icon(Icons.add, size: 16),
                label: Text('Add Row', style: TextStyle(fontSize: 12.sp)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                ),
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        // Grid Viewer
        Expanded(
          child: _isLoadingData
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
              ? Center(
                  child: Text(
                    _searchQuery.isEmpty
                        ? 'Table is empty.'
                        : 'No matching records found.',
                    style: TextStyle(
                      color: isDark ? Colors.white30 : Colors.black38,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : Colors.black.withValues(alpha: 0.03),
                        ),
                        border: TableBorder.all(
                          color: isDark ? Colors.white10 : Colors.black12,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        columnSpacing: 24.w,
                        columns: [
                          ..._columns.map(
                            (col) => DataColumn(
                              label: Text(
                                col,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.sp,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                          const DataColumn(
                            label: Text(
                              'Actions',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: _rows.map((row) {
                          return DataRow(
                            cells: [
                              ..._columns.map((col) {
                                final val = row[col];
                                return DataCell(
                                  Text(
                                    val == null ? 'NULL' : val.toString(),
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: val == null
                                          ? Colors.grey
                                          : (isDark
                                                ? Colors.white70
                                                : Colors.black87),
                                      fontStyle: val == null
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                );
                              }),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        size: 16,
                                        color: Colors.blue,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () async {
                                        // Edit record using Visual CRUD Screen
                                        await context.goToCrud(
                                          tableName: _tableName,
                                          row: row,
                                        );
                                        _loadTableData();
                                        ref
                                            .read(explorerProvider.notifier)
                                            .refreshSchema();
                                      },
                                    ),
                                    SizedBox(width: 8.w),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 16,
                                        color: AppTheme.errorColor,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _deleteRecord(row),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
        ),

        // Pagination Bar
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            border: Border(
              top: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Showing ${(_currentPage - 1) * _rowsPerPage + 1} - ${_currentPage * _rowsPerPage > _totalRows ? _totalRows : _currentPage * _rowsPerPage} of $_totalRows rows',
                style: TextStyle(
                  fontSize: 11.sp,
                  color: isDark ? Colors.white38 : Colors.black54,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 20),
                    onPressed: _currentPage > 1
                        ? () {
                            setState(() => _currentPage--);
                            _loadTableData();
                          }
                        : null,
                  ),
                  Text(
                    '$_currentPage / $maxPage',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 20),
                    onPressed: _currentPage < maxPage
                        ? () {
                            setState(() => _currentPage++);
                            _loadTableData();
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSchemaViewerTab(
    List<ColumnSchemaModel> columns,
    String createSql,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Columns Table
          Text(
            'Columns Definition',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.sp,
              color: AppTheme.primaryColor,
            ),
          ),
          SizedBox(height: 8.h),

          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: columns.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final col = columns[index];
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    children: [
                      // Name & PK indicator
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                  SizedBox(width: 6.w),
                                  Icon(
                                    Icons.key,
                                    size: 12.r,
                                    color: AppTheme.warningColor,
                                  ),
                                ],
                              ],
                            ),
                            SizedBox(height: 2.h),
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
                      ),

                      // Constraints
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            col.notNull ? 'NOT NULL' : 'NULLABLE',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: col.notNull ? Colors.amber : Colors.grey,
                            ),
                          ),
                          if (col.defaultValue != null) ...[
                            SizedBox(height: 2.h),
                            Text(
                              'Default: ${col.defaultValue}',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontStyle: FontStyle.italic,
                                color: isDark ? Colors.white54 : Colors.black54,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          SizedBox(height: 24.h),

          // Raw Schema SQL
          Text(
            'Raw DDL (Create Table SQL)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.sp,
              color: AppTheme.primaryColor,
            ),
          ),
          SizedBox(height: 8.h),

          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF020617) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black12,
              ),
            ),
            child: Text(
              createSql.isEmpty ? '-- SQL Schema not available --' : createSql,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.sp,
                color: isDark ? Colors.greenAccent : Colors.indigo,
                height: 1.4,
              ),
            ),
          ),
          SizedBox(height: 20.h),
        ],
      ),
    );
  }
}
