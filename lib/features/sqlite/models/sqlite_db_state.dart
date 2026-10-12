import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:dblite/features/sqlite/models/query_result.dart';
import 'package:dblite/features/sqlite/models/sql_query_log.dart';
import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:equatable/equatable.dart';

class SqliteDbState extends Equatable {
  final SqliteConfig? config;
  final String? success;
  final String? error;
  final bool isLoading;
  final bool isDbLoading;
  final bool openSqlEditor;
  final QueryResult? queryResult;
  final List<String> tableNames;
  final Map<String, List<String>> tableFields;
  final Map<String, List<ColumnInfo>> tableColumnDetails;
  final bool isQueryExecuting;
  final String? queryError;
  final String? activeTable;
  final int tableOffset;
  final int tableLimit;
  final int? activeTableRowCount;
  final List<SqlQueryLog> queryLogs;

  const SqliteDbState({
    this.config,
    this.success,
    this.error,
    this.isLoading = false,
    this.isDbLoading = false,
    this.openSqlEditor = false,
    this.queryResult,
    this.tableNames = const [],
    this.tableFields = const {},
    this.tableColumnDetails = const {},
    this.isQueryExecuting = false,
    this.queryError,
    this.activeTable,
    this.tableOffset = 0,
    this.tableLimit = 50,
    this.activeTableRowCount,
    this.queryLogs = const [],
  });

  SqliteDbState copyWith({
    SqliteConfig? config,
    String? success,
    String? error,
    bool? isLoading,
    bool? isDbLoading,
    bool? openSqlEditor,
    QueryResult? queryResult,
    List<String>? tableNames,
    Map<String, List<String>>? tableFields,
    Map<String, List<ColumnInfo>>? tableColumnDetails,
    bool? isQueryExecuting,
    String? queryError,
    bool clearQueryError = false,
    bool clearQueryResult = false,
    String? activeTable,
    bool clearActiveTable = false,
    int? tableOffset,
    int? tableLimit,
    int? activeTableRowCount,
    bool clearRowCount = false,
    int? historyId,
    List<SqlQueryLog>? queryLogs,
    bool clearQueryLogs = false,
  }) {
    return SqliteDbState(
      config: config ?? this.config,
      success: success,
      error: error,
      isLoading: isLoading ?? this.isLoading,
      isDbLoading: isDbLoading ?? this.isDbLoading,
      openSqlEditor: openSqlEditor ?? false,
      queryResult: clearQueryResult ? null : (queryResult ?? this.queryResult),
      tableNames: tableNames ?? this.tableNames,
      tableFields: tableFields ?? this.tableFields,
      tableColumnDetails: tableColumnDetails ?? this.tableColumnDetails,
      isQueryExecuting: isQueryExecuting ?? this.isQueryExecuting,
      queryError: clearQueryError ? null : (queryError ?? this.queryError),
      activeTable: clearActiveTable ? null : (activeTable ?? this.activeTable),
      tableOffset: tableOffset ?? this.tableOffset,
      tableLimit: tableLimit ?? this.tableLimit,
      activeTableRowCount: clearRowCount ? null : (activeTableRowCount ?? this.activeTableRowCount),
      queryLogs: clearQueryLogs ? const [] : (queryLogs ?? this.queryLogs),
    );
  }

  @override
  List<Object?> get props {
    return [
      config,
      success,
      error,
      isDbLoading,
      isLoading,
      openSqlEditor,
      queryResult,
      tableNames,
      tableFields,
      tableColumnDetails,
      isQueryExecuting,
      queryError,
      activeTable,
      tableOffset,
      tableLimit,
      activeTableRowCount,
      queryLogs,
    ];
  }
}
