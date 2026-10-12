import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:dblite/features/sqlite/models/sql_query_log.dart';
import 'package:equatable/equatable.dart';

class RemoteDbState extends Equatable {
  final DatabaseConnectionConfig? config;
  final bool isConnecting;
  final bool isConnected;
  final String? error;
  final List<String> tablesOrCollections;
  final String? activeTableOrCollection;
  final int? activeTableRowCount;
  final List<String> columns;
  final List<Map<String, dynamic>> rows;
  final Map<String, List<String>> tableFields;
  final Map<String, List<ColumnInfo>> tableColumnDetails;
  final bool isLoadingData;
  final int offset;
  final int limit;
  final String? searchQuery;
  final String? customWhereClause;
  final String? orderBy;
  final List<SqlQueryLog> queryLogs;
  final bool isExecutingQuery;
  final UniversalQueryResult? lastQueryResult;

  const RemoteDbState({
    this.config,
    this.isConnecting = false,
    this.isConnected = false,
    this.error,
    this.tablesOrCollections = const [],
    this.activeTableOrCollection,
    this.activeTableRowCount,
    this.columns = const [],
    this.rows = const [],
    this.tableFields = const {},
    this.tableColumnDetails = const {},
    this.isLoadingData = false,
    this.offset = 0,
    this.limit = 50,
    this.searchQuery,
    this.customWhereClause,
    this.orderBy,
    this.queryLogs = const [],
    this.isExecutingQuery = false,
    this.lastQueryResult,
  });

  RemoteDbState copyWith({
    DatabaseConnectionConfig? config,
    bool? isConnecting,
    bool? isConnected,
    String? error,
    bool clearError = false,
    List<String>? tablesOrCollections,
    String? activeTableOrCollection,
    bool clearActiveTable = false,
    int? activeTableRowCount,
    bool clearRowCount = false,
    List<String>? columns,
    List<Map<String, dynamic>>? rows,
    Map<String, List<String>>? tableFields,
    Map<String, List<ColumnInfo>>? tableColumnDetails,
    bool? isLoadingData,
    int? offset,
    int? limit,
    String? searchQuery,
    bool clearSearch = false,
    String? customWhereClause,
    bool clearWhereClause = false,
    String? orderBy,
    bool clearOrderBy = false,
    List<SqlQueryLog>? queryLogs,
    bool clearLogs = false,
    bool? isExecutingQuery,
    UniversalQueryResult? lastQueryResult,
    bool clearLastQueryResult = false,
  }) {
    return RemoteDbState(
      config: config ?? this.config,
      isConnecting: isConnecting ?? this.isConnecting,
      isConnected: isConnected ?? this.isConnected,
      error: clearError ? null : (error ?? this.error),
      tablesOrCollections: tablesOrCollections ?? this.tablesOrCollections,
      activeTableOrCollection: clearActiveTable
          ? null
          : (activeTableOrCollection ?? this.activeTableOrCollection),
      activeTableRowCount: clearRowCount
          ? null
          : (activeTableRowCount ?? this.activeTableRowCount),
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      tableFields: tableFields ?? this.tableFields,
      tableColumnDetails: tableColumnDetails ?? this.tableColumnDetails,
      isLoadingData: isLoadingData ?? this.isLoadingData,
      offset: offset ?? this.offset,
      limit: limit ?? this.limit,
      searchQuery: clearSearch ? null : (searchQuery ?? this.searchQuery),
      customWhereClause: clearWhereClause
          ? null
          : (customWhereClause ?? this.customWhereClause),
      orderBy: clearOrderBy ? null : (orderBy ?? this.orderBy),
      queryLogs: clearLogs ? const [] : (queryLogs ?? this.queryLogs),
      isExecutingQuery: isExecutingQuery ?? this.isExecutingQuery,
      lastQueryResult: clearLastQueryResult
          ? null
          : (lastQueryResult ?? this.lastQueryResult),
    );
  }

  @override
  List<Object?> get props => [
        config,
        isConnecting,
        isConnected,
        error,
        tablesOrCollections,
        activeTableOrCollection,
        activeTableRowCount,
        columns,
        rows,
        tableFields,
        tableColumnDetails,
        isLoadingData,
        offset,
        limit,
        searchQuery,
        customWhereClause,
        orderBy,
        queryLogs,
        isExecutingQuery,
        lastQueryResult,
      ];
}
