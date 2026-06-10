import 'package:equatable/equatable.dart';

class QueryResult extends Equatable {
  final List<String> columns;
  final List<Map<String, Object?>> rows;
  final int affectedRows;
  final String message;
  final int executionTimeMs;
  final bool isSelectQuery;

  const QueryResult({
    required this.columns,
    required this.rows,
    required this.affectedRows,
    required this.message,
    required this.executionTimeMs,
    required this.isSelectQuery,
  });

  factory QueryResult.empty() {
    return const QueryResult(
      columns: [],
      rows: [],
      affectedRows: 0,
      message: '',
      executionTimeMs: 0,
      isSelectQuery: false,
    );
  }

  @override
  List<Object?> get props => [
    columns,
    rows,
    affectedRows,
    message,
    executionTimeMs,
    isSelectQuery,
  ];
}
