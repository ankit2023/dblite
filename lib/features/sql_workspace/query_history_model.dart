class QueryHistoryModel {
  final String sql;
  final DateTime timestamp;
  final bool isSuccess;
  final int executionTimeMs;
  final int rowsCount;
  final String? errorMessage;

  const QueryHistoryModel({
    required this.sql,
    required this.timestamp,
    required this.isSuccess,
    required this.executionTimeMs,
    required this.rowsCount,
    this.errorMessage,
  });

  Map<String, dynamic> toJson() {
    return {
      'sql': sql,
      'timestamp': timestamp.toIso8601String(),
      'isSuccess': isSuccess,
      'executionTimeMs': executionTimeMs,
      'rowsCount': rowsCount,
      'errorMessage': errorMessage,
    };
  }

  factory QueryHistoryModel.fromJson(Map<String, dynamic> json) {
    return QueryHistoryModel(
      sql: json['sql'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      isSuccess: json['isSuccess'] as bool,
      executionTimeMs: json['executionTimeMs'] as int,
      rowsCount: json['rowsCount'] as int,
      errorMessage: json['errorMessage'] as String?,
    );
  }
}
