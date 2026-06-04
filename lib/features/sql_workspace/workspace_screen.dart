import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../shared/database/db_service.dart';
import 'package:dblite/theme/theme.dart';
import 'autocomplete_overlay.dart';
import 'workspace_state.dart';

class WorkspaceScreen extends ConsumerStatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  ConsumerState<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends ConsumerState<WorkspaceScreen> {
  final _queryController = TextEditingController();
  int _currentPage = 1;
  static const int _rowsPerPage = 25;
  String _gridSearchQuery = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  // Format SQL helper (converts common keywords to uppercase)
  void _formatSql() {
    final text = _queryController.text;
    if (text.isEmpty) return;

    final keywords = [
      'select',
      'insert',
      'update',
      'delete',
      'from',
      'where',
      'join',
      'on',
      'inner',
      'left',
      'outer',
      'create',
      'table',
      'drop',
      'alter',
      'order',
      'by',
      'group',
      'having',
      'limit',
      'offset',
      'and',
      'or',
      'like',
      'in',
      'is',
      'null',
      'not',
      'index',
      'view',
      'transaction',
      'commit',
      'rollback',
      'values',
      'into',
      'set',
      'default',
      'primary',
      'key',
      'autoincrement',
      'count',
      'sum',
      'avg',
      'min',
      'max',
    ];

    var formatted = text;
    for (final keyword in keywords) {
      // Replace only complete words, case-insensitive
      final regExp = RegExp('\\b$keyword\\b', caseSensitive: false);
      formatted = formatted.replaceAllMapped(regExp, (match) {
        return match.group(0)!.toUpperCase();
      });
    }

    setState(() {
      _queryController.text = formatted;
    });
  }

  // Clear workspace
  void _clearWorkspace() {
    _queryController.clear();
  }

  // Run the query
  Future<void> _executeQuery() async {
    final query = _queryController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an SQL query first.')),
      );
      return;
    }

    FocusScope.of(context).unfocus(); // Close keyboard

    final workspace = ref.read(workspaceProvider.notifier);
    await workspace.runQuery(query);

    setState(() {
      _currentPage = 1; // Reset grid page
      _gridSearchQuery = ''; // Reset grid search filter
    });
  }

  // Show Query History Bottom Sheet
  void _showHistorySheet(BuildContext context, WorkspaceState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            ),
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Query History',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(fontSize: 18.sp),
                    ),
                    if (state.history.isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Clear'),
                        onPressed: () {
                          ref.read(workspaceProvider.notifier).clearHistory();
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
                SizedBox(height: 12.h),
                Expanded(
                  child: state.history.isEmpty
                      ? Center(
                          child: Text(
                            'No query history yet.',
                            style: TextStyle(
                              color: isDark ? Colors.white30 : Colors.black38,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: state.history.length,
                          itemBuilder: (context, index) {
                            final h = state.history[index];
                            final timeStr = DateFormat(
                              'HH:mm:ss · MMM dd',
                            ).format(h.timestamp);
                            return Card(
                              margin: EdgeInsets.only(bottom: 10.h),
                              color: isDark
                                  ? AppTheme.darkSurface
                                  : Colors.white,
                              child: InkWell(
                                onTap: () {
                                  _queryController.text = h.sql;
                                  Navigator.pop(context);
                                },
                                borderRadius: BorderRadius.circular(12.r),
                                child: Padding(
                                  padding: EdgeInsets.all(12.r),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: h.isSuccess
                                                  ? AppTheme.accentColor
                                                        .withValues(alpha: 0.1)
                                                  : AppTheme.errorColor
                                                        .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(6.r),
                                            ),
                                            child: Text(
                                              h.isSuccess ? 'SUCCESS' : 'ERROR',
                                              style: TextStyle(
                                                fontSize: 9.sp,
                                                fontWeight: FontWeight.bold,
                                                color: h.isSuccess
                                                    ? AppTheme.accentColor
                                                    : AppTheme.errorColor,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            timeStr,
                                            style: TextStyle(
                                              fontSize: 10.sp,
                                              color: isDark
                                                  ? Colors.white38
                                                  : Colors.black38,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8.h),
                                      Text(
                                        h.sql,
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12.sp,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.black87,
                                        ),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 6.h),
                                      Text(
                                        h.isSuccess
                                            ? '${h.rowsCount} records · ${h.executionTimeMs}ms'
                                            : h.errorMessage ?? 'Unknown error',
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          color: h.isSuccess
                                              ? (isDark
                                                    ? Colors.white54
                                                    : Colors.black54)
                                              : AppTheme.errorColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dbName = ref.watch(dbNameProvider) ?? 'No Database';
    final state = ref.watch(workspaceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              'SQL Workspace',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
            ),
            Text(
              dbName,
              style: TextStyle(
                fontSize: 11.sp,
                color: isDark ? Colors.white38 : Colors.black38,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            onPressed: () => _showHistorySheet(context, state),
            tooltip: 'Query History',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Query Editor Area
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            color: isDark
                ? const Color(0xFF0B132B)
                : const Color(0xFFF1F5F9), // Slate 900 / Slate 100
            child: Column(
              children: [
                // Editor Actions Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _formatSql,
                          icon: const Icon(Icons.auto_awesome, size: 16),
                          label: const Text('Format'),
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        TextButton.icon(
                          onPressed: _clearWorkspace,
                          icon: const Icon(Icons.clear, size: 16),
                          label: const Text('Clear'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            minimumSize: Size.zero,
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: state.isLoading ? null : _executeQuery,
                      icon: state.isLoading
                          ? SizedBox(
                              width: 14.r,
                              height: 14.r,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.play_arrow, size: 16),
                      label: const Text('Run SQL'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 8.h,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),

                // Main SQL Input Field
                Container(
                  height: 140.h,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF020617) : Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.black12,
                    ),
                  ),
                  child: TextField(
                    controller: _queryController,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.sp,
                      color: isDark
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: 'SELECT * FROM tables...',
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.all(12.r),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Autocomplete suggestions
          AutocompleteOverlay(
            controller: _queryController,
            suggestions: state.allSuggestions,
            onSuggestionSelected: () {
              setState(() {}); // refresh text selection
            },
          ),

          // Results Section
          Expanded(child: _buildResultsSection(context, state, isDark)),
        ],
      ),
    );
  }

  Widget _buildResultsSection(
    BuildContext context,
    WorkspaceState state,
    bool isDark,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final result = state.lastResult;
    if (result == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.terminal_outlined,
              size: 48.r,
              color: isDark ? Colors.white24 : Colors.black12,
            ),
            SizedBox(height: 12.h),
            Text(
              'Workspace Empty',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.sp,
                color: isDark ? Colors.white54 : Colors.black54,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              'Enter query and tap Run SQL to view results.',
              style: TextStyle(
                fontSize: 12.sp,
                color: isDark ? Colors.white30 : Colors.black38,
              ),
            ),
          ],
        ),
      );
    }

    if (!result.isSuccess) {
      return _buildErrorResult(
        result.errorMessage ?? 'An error occurred during query execution.',
        result.executionTimeMs,
        isDark,
      );
    }

    // Success state - split by query type (tabular vs affected rows)
    if (result.columns.isEmpty) {
      // Non-tabular (Insert, update, delete, create, drop, alter)
      return _buildSuccessMessageResult(
        result.affectedRows,
        result.executionTimeMs,
        isDark,
      );
    }

    // Tabular query results (SELECT etc.)
    return _buildTabularResultGrid(result, isDark);
  }

  Widget _buildErrorResult(String error, int timeMs, bool isDark) {
    return Container(
      padding: EdgeInsets.all(20.r),
      color: AppTheme.errorColor.withValues(alpha: 0.02),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: AppTheme.errorColor),
              SizedBox(width: 10.w),
              Text(
                'Execution Failed (${timeMs}ms)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.errorColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : Colors.white,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: AppTheme.errorColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  error,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.sp,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessMessageResult(int affectedRows, int timeMs, bool isDark) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                color: AppTheme.accentColor,
                size: 40,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'Query Executed Successfully',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp),
            ),
            SizedBox(height: 8.h),
            Text(
              'Rows affected: $affectedRows\nExecution time: ${timeMs}ms',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black54,
                fontSize: 13.sp,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabularResultGrid(QueryResult result, bool isDark) {
    // Apply local search filtering on the memory list
    var filteredRows = result.rows;
    if (_gridSearchQuery.isNotEmpty) {
      final q = _gridSearchQuery.toLowerCase();
      filteredRows = result.rows.where((row) {
        return row.values.any(
          (val) => val.toString().toLowerCase().contains(q),
        );
      }).toList();
    }

    final totalRows = filteredRows.length;
    final totalPages = (totalRows / _rowsPerPage).ceil();
    final maxPage = totalPages == 0 ? 1 : totalPages;

    // Safety check for page bounds
    if (_currentPage > maxPage) {
      _currentPage = maxPage;
    }

    final startIdx = (_currentPage - 1) * _rowsPerPage;
    final endIdx = (startIdx + _rowsPerPage) > totalRows
        ? totalRows
        : (startIdx + _rowsPerPage);
    final pageRows = totalRows == 0
        ? <Map<String, Object?>>[]
        : filteredRows.sublist(startIdx, endIdx);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Grid Info & Inner Search Box
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${result.rows.length} rows · ${result.columns.length} columns · ${result.executionTimeMs}ms',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: isDark ? Colors.white54 : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              // Tiny Search inside results
              SizedBox(
                width: 140.w,
                height: 30.h,
                child: TextField(
                  onChanged: (val) {
                    setState(() {
                      _gridSearchQuery = val;
                      _currentPage = 1;
                    });
                  },
                  style: TextStyle(fontSize: 11.sp),
                  decoration: InputDecoration(
                    hintText: 'Filter results...',
                    prefixIcon: const Icon(Icons.filter_list, size: 14),
                    contentPadding: EdgeInsets.zero,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.02)
                        : Colors.black.withValues(alpha: 0.02),
                  ),
                ),
              ),
            ],
          ),
        ),

        const Divider(),

        // Horizontal Data Grid scroll view
        Expanded(
          child: totalRows == 0
              ? Center(
                  child: Text(
                    'No matching rows found in results.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: isDark ? Colors.white30 : Colors.black38,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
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
                        columns: result.columns.map((col) {
                          return DataColumn(
                            label: Text(
                              col,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12.sp,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          );
                        }).toList(),
                        rows: pageRows.map((row) {
                          return DataRow(
                            cells: result.columns.map((col) {
                              final value = row[col];
                              return DataCell(
                                Text(
                                  value == null ? 'NULL' : value.toString(),
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: value == null
                                        ? Colors.grey
                                        : (isDark
                                              ? Colors.white70
                                              : Colors.black87),
                                    fontStyle: value == null
                                        ? FontStyle.italic
                                        : FontStyle.normal,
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
                'Showing ${totalRows == 0 ? 0 : startIdx + 1} - $endIdx of $totalRows rows',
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
                        ? () => setState(() => _currentPage--)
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
                        ? () => setState(() => _currentPage++)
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
}
