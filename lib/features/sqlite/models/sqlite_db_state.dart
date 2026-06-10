import 'package:equatable/equatable.dart';

import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:dblite/features/sqlite/models/query_result.dart';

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
  final bool isQueryExecuting;
  final String? queryError;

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
    this.isQueryExecuting = false,
    this.queryError,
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
    bool? isQueryExecuting,
    String? queryError,
    bool clearQueryError = false,
    bool clearQueryResult = false,
    int? historyId,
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
      isQueryExecuting: isQueryExecuting ?? this.isQueryExecuting,
      queryError: clearQueryError ? null : (queryError ?? this.queryError),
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
      isQueryExecuting,
      queryError,
    ];
  }
}
