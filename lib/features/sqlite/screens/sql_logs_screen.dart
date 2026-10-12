import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:dblite/features/sqlite/models/sql_query_log.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:dblite/features/sqlite/widgets/clear_logs_confirmation_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

enum _LogFilter { all, success, error }

class SqlLogsScreen extends ConsumerStatefulWidget {
  const SqlLogsScreen({super.key});

  @override
  ConsumerState<SqlLogsScreen> createState() => _SqlLogsScreenState();
}

class _SqlLogsScreenState extends ConsumerState<SqlLogsScreen> {
  _LogFilter _currentFilter = _LogFilter.all;

  void _copyAllLogs(List<SqlQueryLog> logs) {
    if (logs.isEmpty) {
      MyToast.info("No logs to copy");
      return;
    }

    final buffer = StringBuffer();
    for (int i = 0; i < logs.length; i++) {
      final log = logs[i];
      final status = log.isSuccess ? 'SUCCESS' : 'ERROR';
      buffer.writeln('----------------------------------------');
      buffer.writeln('[${log.formattedDateTime}] [$status] (${log.executionTimeMs} ms)');
      buffer.writeln('Query: ${log.query}');
      if (log.isSuccess) {
        buffer.writeln('Output: ${log.output}');
      } else {
        buffer.writeln('Error: ${log.error ?? log.output}');
      }
    }
    buffer.writeln('----------------------------------------');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    MyToast.success("All ${logs.length} logs copied to clipboard");
  }

  void _copySingleLog(SqlQueryLog log) {
    final status = log.isSuccess ? 'SUCCESS' : 'ERROR';
    final outputText = log.isSuccess ? 'Output: ${log.output}' : 'Error: ${log.error ?? log.output}';
    final text = '[${log.formattedDateTime}] [$status] (${log.executionTimeMs} ms)\n'
        'Query: ${log.query}\n'
        '$outputText';
    Clipboard.setData(ClipboardData(text: text));
    MyToast.success("Copied log entry");
  }

  void _copyQuery(String query) {
    Clipboard.setData(ClipboardData(text: query));
    MyToast.success("Copied SQL query");
  }

  void _confirmClearAll(BuildContext context, bool isRemote) {
    ClearLogsConfirmationSheet.show(
      context,
      title: "Clear All Logs?",
      message:
          "Are you sure you want to clear all query logs and execution history? This cannot be undone.",
      confirmText: "Clear All",
      onConfirm: () {
        if (isRemote) {
          ref.read(remoteDbProvider.notifier).clearLogs();
        } else {
          ref.read(sqliteDbProvider.notifier).clearQueryLogs();
        }
        MyToast.success("All logs cleared");
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sqliteState = ref.watch(sqliteDbProvider);
    final remoteState = ref.watch(remoteDbProvider);
    final isRemote = sqliteState.config == null && remoteState.isConnected;
    final allLogs = isRemote ? remoteState.queryLogs : sqliteState.queryLogs;

    final filteredLogs = allLogs.where((log) {
      switch (_currentFilter) {
        case _LogFilter.all:
          return true;
        case _LogFilter.success:
          return log.isSuccess;
        case _LogFilter.error:
          return !log.isSuccess;
      }
    }).toList();

    final successCount = allLogs.where((l) => l.isSuccess).length;
    final errorCount = allLogs.where((l) => !l.isSuccess).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Query Logs",
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            Text(
              "${allLogs.length} total logged queries",
              style: GoogleFonts.outfit(
                fontSize: 11.sp,
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_all_rounded),
            tooltip: "Copy All Logs",
            onPressed: allLogs.isEmpty ? null : () => _copyAllLogs(allLogs),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: "Clear All Logs",
            onPressed:
                allLogs.isEmpty ? null : () => _confirmClearAll(context, isRemote),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Bar (Compact)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
            child: Row(
              children: [
                _buildFilterChip(
                  label: "All (${allLogs.length})",
                  selected: _currentFilter == _LogFilter.all,
                  onSelected: () => setState(() => _currentFilter = _LogFilter.all),
                ),
                Gap(8.w),
                _buildFilterChip(
                  label: "Success ($successCount)",
                  selected: _currentFilter == _LogFilter.success,
                  selectedColor: Colors.green,
                  onSelected: () => setState(() => _currentFilter = _LogFilter.success),
                ),
                Gap(8.w),
                _buildFilterChip(
                  label: "Errors ($errorCount)",
                  selected: _currentFilter == _LogFilter.error,
                  selectedColor: Colors.redAccent,
                  onSelected: () => setState(() => _currentFilter = _LogFilter.error),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Logs List (Full screen widget, compact, simple)
          Expanded(
            child: filteredLogs.isEmpty
                ? _buildEmptyState(theme, isDark)
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: filteredLogs.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      thickness: 0.8,
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                    itemBuilder: (context, index) {
                      final log = filteredLogs[index];
                      return _buildCompactLogItem(context, log, theme, isDark);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    Color? selectedColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = selectedColor ?? theme.primaryColor;

    return InkWell(
      onTap: onSelected,
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: isDark ? 0.25 : 0.12)
              : (isDark ? const Color(0xFF1E293B) : Colors.grey[200]),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? activeColor : Colors.transparent,
            width: 1.r,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11.5.sp,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected
                ? activeColor
                : (isDark ? Colors.grey[300] : Colors.grey[700]),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, bool isDark) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48.sp,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            Gap(12.h),
            Text(
              "No Logs Found",
              style: GoogleFonts.outfit(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            Gap(4.h),
            Text(
              _currentFilter == _LogFilter.all
                  ? "Queries executed by system and editor will appear here."
                  : "No queries match the selected filter.",
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 12.sp,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactLogItem(
    BuildContext context,
    SqlQueryLog log,
    ThemeData theme,
    bool isDark,
  ) {
    final statusColor = log.isSuccess ? Colors.green : Colors.redAccent;

    return InkWell(
      onTap: () => _copyQuery(log.query),
      onLongPress: () => _copySingleLog(log),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Icon / Dot
            Padding(
              padding: EdgeInsets.only(top: 2.h),
              child: Icon(
                log.isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 15.sp,
                color: statusColor,
              ),
            ),
            Gap(10.w),

            // Main Info: Meta header, SQL Query, Output
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Meta Row: Time, ms, rows
                  Row(
                    children: [
                      Text(
                        log.isSuccess ? "SUCCESS" : "ERROR",
                        style: GoogleFonts.outfit(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      Gap(6.w),
                      Text(
                        "${log.executionTimeMs}ms",
                        style: GoogleFonts.outfit(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      if (log.rowsReturned != null) ...[
                        Gap(6.w),
                        Text(
                          "• ${log.rowsReturned} rows",
                          style: GoogleFonts.outfit(
                            fontSize: 10.5.sp,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                      if (log.affectedRows > 0) ...[
                        Gap(6.w),
                        Text(
                          "• ${log.affectedRows} affected",
                          style: GoogleFonts.outfit(
                            fontSize: 10.5.sp,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                      const Spacer(),
                      Text(
                        log.formattedDateTime,
                        style: GoogleFonts.outfit(
                          fontSize: 10.5.sp,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  Gap(3.h),

                  // Query Text (Simple monospace)
                  Text(
                    log.query,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: "monospace",
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B),
                    ),
                  ),
                  Gap(2.h),

                  // Output / Error snippet
                  Text(
                    log.isSuccess ? log.output : (log.error ?? log.output),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: log.isSuccess ? null : "monospace",
                      fontSize: 11.sp,
                      color: isDark
                          ? (log.isSuccess ? Colors.grey[400] : Colors.red[300])
                          : (log.isSuccess ? Colors.grey[600] : Colors.red[700]),
                    ),
                  ),
                ],
              ),
            ),
            Gap(6.w),

            // Action Icon: Only Copy Button
            IconButton(
              icon: const Icon(Icons.copy_rounded),
              iconSize: 16.sp,
              padding: EdgeInsets.all(4.r),
              constraints: const BoxConstraints(),
              tooltip: "Copy SQL",
              onPressed: () => _copyQuery(log.query),
            ),
          ],
        ),
      ),
    );
  }
}
