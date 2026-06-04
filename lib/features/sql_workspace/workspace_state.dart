import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/database/db_service.dart';
import '../../shared/providers/shared_prefs.dart';
import 'query_history_model.dart';

class WorkspaceState {
  final QueryResult? lastResult;
  final List<QueryHistoryModel> history;
  final bool isLoading;
  final List<String> autocompleteKeywords;
  final List<String> schemaSuggestions;

  WorkspaceState({
    this.lastResult,
    required this.history,
    this.isLoading = false,
    required this.autocompleteKeywords,
    required this.schemaSuggestions,
  });

  List<String> get allSuggestions => [...schemaSuggestions, ...autocompleteKeywords];

  WorkspaceState copyWith({
    QueryResult? lastResult,
    List<QueryHistoryModel>? history,
    bool? isLoading,
    List<String>? autocompleteKeywords,
    List<String>? schemaSuggestions,
    bool clearLastResult = false,
  }) {
    return WorkspaceState(
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
      autocompleteKeywords: autocompleteKeywords ?? this.autocompleteKeywords,
      schemaSuggestions: schemaSuggestions ?? this.schemaSuggestions,
    );
  }
}

// SQL editor suggestions list
const List<String> _sqlKeywords = [
  'SELECT', 'INSERT', 'UPDATE', 'DELETE', 'FROM', 'WHERE', 'JOIN', 'ON', 
  'INNER JOIN', 'LEFT JOIN', 'CREATE TABLE', 'DROP TABLE', 'ALTER TABLE', 
  'ORDER BY', 'GROUP BY', 'HAVING', 'LIMIT', 'OFFSET', 'AND', 'OR', 'LIKE', 
  'IN', 'IS NULL', 'NOT', 'INDEX', 'VIEW', 'TRANSACTION', 'COMMIT', 'ROLLBACK',
  'VALUES', 'INTO', 'SET', 'DEFAULT', 'PRIMARY KEY', 'AUTOINCREMENT',
  'COUNT', 'SUM', 'AVG', 'MIN', 'MAX', 'COALESCE', 'CASE', 'WHEN', 'THEN', 'ELSE', 'END'
];

class WorkspaceNotifier extends StateNotifier<WorkspaceState> {
  final Ref _ref;

  WorkspaceNotifier(this._ref)
      : super(WorkspaceState(
          history: [],
          autocompleteKeywords: _sqlKeywords,
          schemaSuggestions: [],
        )) {
    // Listen for database changes to load schemas and history
    _ref.listen<String?>(activeDbPathProvider, (previous, next) {
      if (next != null) {
        _loadHistoryForDb(next);
        scanDbSchema();
      } else {
        state = state.copyWith(
          clearLastResult: true,
          history: [],
          schemaSuggestions: [],
        );
      }
    });

    // Initial load if database already open
    final activePath = _ref.read(activeDbPathProvider);
    if (activePath != null) {
      _loadHistoryForDb(activePath);
      scanDbSchema();
    }
  }

  DbService get _dbService => _ref.read(dbServiceProvider);
  SharedPreferences get _prefs => _ref.read(sharedPreferencesProvider);

  String _getHistoryKey(String dbPath) {
    return 'dblite_history_${dbPath.hashCode}';
  }

  // Load query history for the active database
  void _loadHistoryForDb(String dbPath) {
    try {
      final key = _getHistoryKey(dbPath);
      final jsonString = _prefs.getString(key);
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        state = state.copyWith(
          history: jsonList
              .map((item) => QueryHistoryModel.fromJson(item as Map<String, dynamic>))
              .toList(),
        );
      } else {
        state = state.copyWith(history: []);
      }
    } catch (_) {
      state = state.copyWith(history: []);
    }
  }

  // Save history to SharedPreferences
  Future<void> _saveHistoryForDb(String dbPath) async {
    try {
      final key = _getHistoryKey(dbPath);
      final jsonString = jsonEncode(state.history.map((h) => h.toJson()).toList());
      await _prefs.setString(key, jsonString);
    } catch (_) {}
  }

  // Scan tables and columns dynamically to populate auto-suggestions
  Future<void> scanDbSchema() async {
    if (!_dbService.isOpen) return;

    try {
      final tables = await _dbService.getTables();
      final views = await _dbService.getViews();
      final allSchemaElements = <String>[];

      // Add tables and views names
      allSchemaElements.addAll(tables);
      allSchemaElements.addAll(views);

      // Add columns of each table
      for (final table in tables) {
        final columnsInfo = await _dbService.getTableColumns(table);
        for (final col in columnsInfo) {
          final columnName = col['name'] as String? ?? '';
          if (columnName.isNotEmpty && !allSchemaElements.contains(columnName)) {
            allSchemaElements.add(columnName);
          }
        }
      }

      state = state.copyWith(
        schemaSuggestions: allSchemaElements,
      );
    } catch (_) {}
  }

  // Execute SQL statement
  Future<QueryResult> runQuery(String sql) async {
    final activePath = _ref.read(activeDbPathProvider);
    if (activePath == null) {
      final err = QueryResult.error('No open database.', 0);
      state = state.copyWith(lastResult: err);
      return err;
    }

    state = state.copyWith(isLoading: true);
    
    final result = await _dbService.executeSql(sql);

    // Save history item
    final historyItem = QueryHistoryModel(
      sql: sql,
      timestamp: DateTime.now(),
      isSuccess: result.isSuccess,
      executionTimeMs: result.executionTimeMs,
      rowsCount: result.isSuccess 
          ? (result.rows.isNotEmpty ? result.rows.length : result.affectedRows)
          : 0,
      errorMessage: result.errorMessage,
    );

    state = state.copyWith(
      lastResult: result,
      history: [historyItem, ...state.history],
      isLoading: false,
    );

    await _saveHistoryForDb(activePath);

    // If query modified schemas, re-scan
    final upperSql = sql.trim().toUpperCase();
    if (upperSql.contains('CREATE') || 
        upperSql.contains('DROP') || 
        upperSql.contains('ALTER')) {
      await scanDbSchema();
    }

    return result;
  }

  // Clear query history
  Future<void> clearHistory() async {
    final activePath = _ref.read(activeDbPathProvider);
    if (activePath == null) return;
    
    state = state.copyWith(history: []);
    await _prefs.remove(_getHistoryKey(activePath));
  }
}

// Provider
final workspaceProvider = StateNotifierProvider<WorkspaceNotifier, WorkspaceState>((ref) {
  return WorkspaceNotifier(ref);
});
