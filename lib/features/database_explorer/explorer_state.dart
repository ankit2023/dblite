import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/database/db_service.dart';
import 'schema_models.dart';

class ExplorerState {
  final List<String> tables;
  final List<String> views;
  final List<Map<String, String>> indexes;
  final Map<String, int> tableCounts;
  final Map<String, List<ColumnSchemaModel>> tableSchemas;
  final Map<String, String> objectSqls;
  final bool isLoading;

  ExplorerState({
    required this.tables,
    required this.views,
    required this.indexes,
    required this.tableCounts,
    required this.tableSchemas,
    required this.objectSqls,
    this.isLoading = false,
  });

  ExplorerState copyWith({
    List<String>? tables,
    List<String>? views,
    List<Map<String, String>>? indexes,
    Map<String, int>? tableCounts,
    Map<String, List<ColumnSchemaModel>>? tableSchemas,
    Map<String, String>? objectSqls,
    bool? isLoading,
  }) {
    return ExplorerState(
      tables: tables ?? this.tables,
      views: views ?? this.views,
      indexes: indexes ?? this.indexes,
      tableCounts: tableCounts ?? this.tableCounts,
      tableSchemas: tableSchemas ?? this.tableSchemas,
      objectSqls: objectSqls ?? this.objectSqls,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ExplorerNotifier extends StateNotifier<ExplorerState> {
  final Ref _ref;

  ExplorerNotifier(this._ref)
      : super(ExplorerState(
          tables: [],
          views: [],
          indexes: [],
          tableCounts: {},
          tableSchemas: {},
          objectSqls: {},
        )) {
    // Listen for database changes to refresh schema
    _ref.listen<String?>(activeDbPathProvider, (previous, next) {
      if (next != null) {
        refreshSchema();
      } else {
        state = ExplorerState(
          tables: [],
          views: [],
          indexes: [],
          tableCounts: {},
          tableSchemas: {},
          objectSqls: {},
        );
      }
    });

    final activePath = _ref.read(activeDbPathProvider);
    if (activePath != null) {
      refreshSchema();
    }
  }

  DbService get _dbService => _ref.read(dbServiceProvider);

  // Scan database and populate all schema details
  Future<void> refreshSchema() async {
    if (!_dbService.isOpen) return;

    state = state.copyWith(isLoading: true);
    
    try {
      final tables = await _dbService.getTables();
      final views = await _dbService.getViews();
      final indexes = await _dbService.getIndexes();

      final tableCounts = <String, int>{};
      final tableSchemas = <String, List<ColumnSchemaModel>>{};
      final objectSqls = <String, String>{};

      // Load metadata for tables
      for (final table in tables) {
        final count = await _dbService.getRecordCount(table);
        tableCounts[table] = count;

        final rawCols = await _dbService.getTableColumns(table);
        tableSchemas[table] = rawCols.map((c) => ColumnSchemaModel.fromMap(c)).toList();

        final sql = await _dbService.getSchemaSql(table);
        objectSqls[table] = sql;
      }

      // Load SQL definitions for views
      for (final view in views) {
        final sql = await _dbService.getSchemaSql(view);
        objectSqls[view] = sql;
      }

      // Load SQL definitions for indexes
      for (final idx in indexes) {
        final idxName = idx['name']!;
        final sql = await _dbService.getSchemaSql(idxName);
        objectSqls[idxName] = sql;
      }

      state = ExplorerState(
        tables: tables,
        views: views,
        indexes: indexes,
        tableCounts: tableCounts,
        tableSchemas: tableSchemas,
        objectSqls: objectSqls,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  // Rename a table
  Future<void> renameTable(String oldName, String newName) async {
    if (!_dbService.isOpen) return;
    
    final sql = "ALTER TABLE '$oldName' RENAME TO '$newName';";
    final result = await _dbService.executeSql(sql);
    if (!result.isSuccess) {
      throw Exception(result.errorMessage ?? 'Failed to rename table.');
    }
    await refreshSchema();
  }

  // Drop a table
  Future<void> dropTable(String tableName) async {
    if (!_dbService.isOpen) return;

    final sql = "DROP TABLE '$tableName';";
    final result = await _dbService.executeSql(sql);
    if (!result.isSuccess) {
      throw Exception(result.errorMessage ?? 'Failed to drop table.');
    }
    await refreshSchema();
  }

  // Drop a view
  Future<void> dropView(String viewName) async {
    if (!_dbService.isOpen) return;

    final sql = "DROP VIEW '$viewName';";
    final result = await _dbService.executeSql(sql);
    if (!result.isSuccess) {
      throw Exception(result.errorMessage ?? 'Failed to drop view.');
    }
    await refreshSchema();
  }

  // Drop an index
  Future<void> dropIndex(String indexName) async {
    if (!_dbService.isOpen) return;

    final sql = "DROP INDEX '$indexName';";
    final result = await _dbService.executeSql(sql);
    if (!result.isSuccess) {
      throw Exception(result.errorMessage ?? 'Failed to drop index.');
    }
    await refreshSchema();
  }
}

// Provider
final explorerProvider = StateNotifierProvider<ExplorerNotifier, ExplorerState>((ref) {
  return ExplorerNotifier(ref);
});
