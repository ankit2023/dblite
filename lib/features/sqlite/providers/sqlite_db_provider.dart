import 'dart:async';
import 'dart:io';

import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:dblite/features/sqlite/models/query_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

final sqliteDbProvider = NotifierProvider<SqliteDbNotifier, SqliteDbState>(
  SqliteDbNotifier.new,
);

class SqliteDbNotifier extends Notifier<SqliteDbState> {
  @override
  SqliteDbState build() {
    return const SqliteDbState();
  }

  Future<void> _checkAndRequestPermission([String? path]) async {
    if (path != null &&
        (path.contains('/cache') ||
            path.contains('/app_flutter') ||
            path.contains('/imported_databases'))) {
      return;
    }
    final isGranted = await Permission.manageExternalStorage.isGranted;
    if (!isGranted) {
      final status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        final storageGranted = await Permission.storage.isGranted;
        if (!storageGranted) {
          final storageStatus = await Permission.storage.request();
          if (storageStatus != PermissionStatus.granted) {
            throw Exception('Storage permission denied');
          }
        }
      }
    }
  }

  Future<void> createDatabase({
    required String dbName,
    required String path,
  }) async {
    try {
      if (state.isDbLoading) return;
      final dbPath = join(path, '$dbName.db');
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission();
      final exists = await File(dbPath).exists();
      if (exists) {
        throw Exception('Database already exists');
      }
      final db = await openDatabase(dbPath);
      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        success: "Database created successfully",
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> openDatabaseWithNameAndPath({
    required String dbName,
    required String dbPath,
  }) async {
    try {
      if (state.isDbLoading) return;
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission(dbPath);

      final exists = await File(dbPath).exists();

      if (!exists) throw Exception('Database not found');

      final db = await openDatabase(dbPath);

      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> fetchDatabaseMetadata() async {
    final db = state.config?.database;
    if (db == null) return;

    try {
      final tablesResult = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
      );
      final List<String> tables = tablesResult
          .map((r) => r['name'] as String)
          .toList();

      final Map<String, List<String>> fields = {};
      for (final table in tables) {
        final columnsResult = await db.rawQuery('PRAGMA table_info("$table");');
        final List<String> columns = columnsResult
            .map((c) => c['name'] as String)
            .toList();
        fields[table] = columns;
      }

      final active = state.activeTable != null && tables.contains(state.activeTable)
          ? state.activeTable
          : (tables.isNotEmpty ? tables.first : null);

      state = state.copyWith(
        tableNames: tables,
        tableFields: fields,
        activeTable: active,
      );

      if (active != null) {
        await fetchTableData(tableName: active);
      }
    } catch (e) {
      state = state.copyWith(
        error: "Failed to load metadata: ${e.formattedMessage}",
      );
    }
  }

  Future<void> setActiveTable(String tableName) async {
    if (state.activeTable == tableName) return;
    state = state.copyWith(
      activeTable: tableName,
      tableOffset: 0,
      clearQueryError: true,
    );
    await fetchTableData(tableName: tableName, offset: 0);
  }

  Future<void> fetchTableData({
    String? tableName,
    int? offset,
    int? limit,
    String? searchQuery,
  }) async {
    final db = state.config?.database;
    if (db == null) return;

    final targetTable = tableName ?? state.activeTable;
    if (targetTable == null || targetTable.isEmpty) return;

    final currentOffset = offset ?? state.tableOffset;
    final currentLimit = limit ?? state.tableLimit;

    state = state.copyWith(
      activeTable: targetTable,
      tableOffset: currentOffset,
      tableLimit: currentLimit,
      isQueryExecuting: true,
      clearQueryError: true,
    );

    final stopwatch = Stopwatch()..start();

    try {
      int totalCount = 0;
      try {
        final countResult = await db.rawQuery('SELECT COUNT(*) as count FROM "$targetTable";');
        if (countResult.isNotEmpty && countResult.first['count'] != null) {
          totalCount = (countResult.first['count'] as num).toInt();
        }
      } catch (_) {}

      List<Map<String, Object?>> rows = [];
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim();
        final columns = state.tableFields[targetTable] ?? [];
        if (columns.isNotEmpty) {
          final whereParts = columns.map((col) => 'CAST("$col" AS TEXT) LIKE ?').join(' OR ');
          final whereArgs = List.filled(columns.length, '%$q%');
          try {
            rows = await db.rawQuery(
              'SELECT rowid AS _rowid_, * FROM "$targetTable" WHERE $whereParts LIMIT ? OFFSET ?;',
              [...whereArgs, currentLimit, currentOffset],
            );
          } catch (_) {
            rows = await db.rawQuery(
              'SELECT * FROM "$targetTable" WHERE $whereParts LIMIT ? OFFSET ?;',
              [...whereArgs, currentLimit, currentOffset],
            );
          }
        }
      } else {
        try {
          rows = await db.rawQuery(
            'SELECT rowid AS _rowid_, * FROM "$targetTable" LIMIT ? OFFSET ?;',
            [currentLimit, currentOffset],
          );
        } catch (_) {
          rows = await db.rawQuery(
            'SELECT * FROM "$targetTable" LIMIT ? OFFSET ?;',
            [currentLimit, currentOffset],
          );
        }
      }

      stopwatch.stop();

      List<String> columns = [];
      if (rows.isNotEmpty) {
        columns = rows.first.keys.where((k) => k != '_rowid_').toList();
      } else {
        columns = state.tableFields[targetTable] ?? [];
      }

      final result = QueryResult(
        columns: columns,
        rows: rows,
        affectedRows: rows.length,
        message: "$totalCount total rows (showing ${rows.length})",
        executionTimeMs: stopwatch.elapsedMilliseconds,
        isSelectQuery: true,
      );

      state = state.copyWith(
        queryResult: result,
        isQueryExecuting: false,
        activeTableRowCount: totalCount,
      );
    } catch (e) {
      stopwatch.stop();
      state = state.copyWith(
        isQueryExecuting: false,
        queryError: e.formattedMessage,
      );
    }
  }

  Future<bool> insertRecord(String tableName, Map<String, Object?> values) async {
    final db = state.config?.database;
    if (db == null) return false;
    try {
      final sanitized = <String, Object?>{};
      values.forEach((k, v) {
        if (v != null && v.toString().trim().isNotEmpty) {
          sanitized[k] = v;
        }
      });
      await db.insert(tableName, sanitized);
      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record inserted successfully");
      return true;
    } catch (e) {
      state = state.copyWith(error: "Insert failed: ${e.formattedMessage}");
      return false;
    }
  }

  Future<bool> updateRecord(
    String tableName, {
    int? rowid,
    required Map<String, Object?> values,
    Map<String, Object?>? originalRow,
  }) async {
    final db = state.config?.database;
    if (db == null) return false;
    try {
      if (rowid != null) {
        final cols = values.keys.map((k) => '"$k" = ?').join(', ');
        final args = [...values.values, rowid];
        await db.rawUpdate('UPDATE "$tableName" SET $cols WHERE rowid = ?;', args);
      } else if (originalRow != null && originalRow.isNotEmpty) {
        final setClause = values.keys.map((k) => '"$k" = ?').join(', ');
        final whereClause = originalRow.keys.where((k) => k != '_rowid_').map((k) {
          return originalRow[k] == null ? '"$k" IS NULL' : '"$k" = ?';
        }).join(' AND ');
        final whereArgs = originalRow.entries
            .where((e) => e.key != '_rowid_' && e.value != null)
            .map((e) => e.value)
            .toList();
        await db.rawUpdate(
          'UPDATE "$tableName" SET $setClause WHERE $whereClause;',
          [...values.values, ...whereArgs],
        );
      }
      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record updated successfully");
      return true;
    } catch (e) {
      state = state.copyWith(error: "Update failed: ${e.formattedMessage}");
      return false;
    }
  }

  Future<bool> deleteRecord(
    String tableName, {
    int? rowid,
    Map<String, Object?>? originalRow,
  }) async {
    final db = state.config?.database;
    if (db == null) return false;
    try {
      if (rowid != null) {
        await db.rawDelete('DELETE FROM "$tableName" WHERE rowid = ?;', [rowid]);
      } else if (originalRow != null && originalRow.isNotEmpty) {
        final whereClause = originalRow.keys.where((k) => k != '_rowid_').map((k) {
          return originalRow[k] == null ? '"$k" IS NULL' : '"$k" = ?';
        }).join(' AND ');
        final whereArgs = originalRow.entries
            .where((e) => e.key != '_rowid_' && e.value != null)
            .map((e) => e.value)
            .toList();
        await db.rawDelete('DELETE FROM "$tableName" WHERE $whereClause;', whereArgs);
      }
      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record deleted successfully");
      return true;
    } catch (e) {
      state = state.copyWith(error: "Delete failed: ${e.formattedMessage}");
      return false;
    }
  }

  Future<void> executeSql(String sql, {bool enforceSafetyLimit = true}) async {
    final db = state.config?.database;
    if (db == null) {
      state = state.copyWith(error: "Database is not opened");
      return;
    }

    final trimmedSql = sql.trim();
    if (trimmedSql.isEmpty) return;

    var finalSql = trimmedSql;
    final firstWord = trimmedSql.split(RegExp(r'\s+')).first.toLowerCase();

    // Auto-enforce safety limit on SELECT queries to prevent crash/freezing
    if (enforceSafetyLimit &&
        firstWord == 'select' &&
        !RegExp(r'\blimit\s+\d+', caseSensitive: false).hasMatch(trimmedSql)) {
      if (finalSql.endsWith(';')) {
        finalSql = finalSql.substring(0, finalSql.length - 1).trim();
      }
      finalSql = '$finalSql LIMIT 100;';
    }

    state = state.copyWith(
      isQueryExecuting: true,
      clearQueryError: true,
      clearQueryResult: true,
    );
    final stopwatch = Stopwatch()..start();

    try {
      QueryResult result;

      if (firstWord == 'select' ||
          firstWord == 'pragma' ||
          firstWord == 'explain' ||
          firstWord == 'show') {
        final rows = await db.rawQuery(finalSql);
        List<String> columns = rows.isNotEmpty
            ? rows.first.keys.toList()
            : <String>[];

        if (rows.isEmpty) {
          final tableNameMatch = RegExp(
            r'\bfrom\s+([a-zA-Z_][a-zA-Z0-9_]*)',
            caseSensitive: false,
          ).firstMatch(finalSql);
          if (tableNameMatch != null) {
            final tableName = tableNameMatch.group(1)!;
            final cachedColumns = state.tableFields[tableName];
            if (cachedColumns != null) {
              final selectMatch = RegExp(
                r'\bselect\s+(.+?)\s+from\b',
                caseSensitive: false,
              ).firstMatch(finalSql);
              if (selectMatch != null) {
                final colsText = selectMatch.group(1)!.trim();
                if (colsText == '*') {
                  columns = cachedColumns;
                } else {
                  columns = colsText.split(',').map((c) {
                    final parts = c.trim().split(
                      RegExp(r'\s+as\s+|\s+', caseSensitive: false),
                    );
                    return parts.last
                        .replaceAll(RegExp(r'[\u0027\u0022`\[\]]'), '')
                        .split('.')
                        .last;
                  }).toList();
                }
              }
            }
          }
        }

        stopwatch.stop();
        result = QueryResult(
          columns: columns,
          rows: rows,
          affectedRows: 0,
          message: "${rows.length} row(s) returned",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: true,
        );
      } else if (firstWord == 'insert') {
        final lastInsertedId = await db.rawInsert(finalSql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: 1,
          message: "Row inserted successfully. Inserted ID: $lastInsertedId",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else if (firstWord == 'update') {
        final count = await db.rawUpdate(finalSql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: count,
          message: "$count row(s) updated",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else if (firstWord == 'delete') {
        final count = await db.rawDelete(finalSql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: count,
          message: "$count row(s) deleted",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else {
        await db.execute(finalSql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: 0,
          message: "Query executed successfully",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      }

      state = state.copyWith(
        queryResult: result,
        isQueryExecuting: false,
        clearQueryError: true,
      );

      if (firstWord == 'create' ||
          firstWord == 'drop' ||
          firstWord == 'alter') {
        await fetchDatabaseMetadata();
      }
    } catch (e) {
      stopwatch.stop();
      state = state.copyWith(
        isQueryExecuting: false,
        queryError: e.formattedMessage,
        clearQueryResult: true,
      );
    }
  }
}
