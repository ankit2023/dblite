import 'dart:async';
import 'dart:io';

import 'package:dblite/core/ads/interstitial_ad_manager.dart';
import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:dblite/features/sqlite/models/query_result.dart';
import 'package:dblite/features/sqlite/models/sql_query_log.dart';
import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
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
    if (path != null) {
      final pLower = path.toLowerCase();
      if (pLower.contains('/cache') ||
          pLower.contains('/files') ||
          pLower.contains('/app_flutter') ||
          pLower.contains('/imported_databases') ||
          pLower.contains('me.ankit.dblite')) {
        return;
      }
    }
    final isGranted = await Permission.manageExternalStorage.isGranted;
    if (!isGranted) {
      final status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        final storageGranted = await Permission.storage.isGranted;
        if (!storageGranted) {
          final storageStatus = await Permission.storage.request();
          if (storageStatus != PermissionStatus.granted) {
            // If the file actually exists and can be read, continue without throwing
            if (path != null && await File(path).exists()) {
              try {
                final testSync = await File(path).readAsBytes();
                if (testSync.isNotEmpty) return;
              } catch (_) {}
            }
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
        clearQueryLogs: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
      unawaited(InterstitialAdManager.instance.onSqliteDatabaseCreated());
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

      if (state.config != null) {
        try {
          await state.config?.database.close();
        } catch (_) {}
      }

      await _checkAndRequestPermission(dbPath);

      final exists = await File(dbPath).exists();

      if (!exists) throw Exception('Database not found');

      final db = await openDatabase(dbPath);

      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        openSqlEditor: true,
        clearQueryLogs: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
      unawaited(InterstitialAdManager.instance.onDatabaseOpened());
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> closeDatabase() async {
    try {
      await state.config?.database.close();
    } catch (_) {}
    state = const SqliteDbState();
  }

  void _addQueryLog({
    required String query,
    required bool isSuccess,
    required int executionTimeMs,
    int affectedRows = 0,
    int? rowsReturned,
    required String output,
    String? error,
  }) {
    final log = SqlQueryLog(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      query: query,
      timestamp: DateTime.now(),
      isSuccess: isSuccess,
      executionTimeMs: executionTimeMs,
      affectedRows: affectedRows,
      rowsReturned: rowsReturned,
      output: output,
      error: error,
    );
    final updated = [log, ...state.queryLogs];
    state = state.copyWith(
      queryLogs: updated.length > 500 ? updated.sublist(0, 500) : updated,
    );
  }

  Future<void> fetchDatabaseMetadata() async {
    final db = state.config?.database;
    if (db == null) return;

    try {
      final sw = Stopwatch()..start();
      const masterSql =
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';";
      final tablesResult = await db.rawQuery(masterSql);
      sw.stop();

      _addQueryLog(
        query: masterSql,
        isSuccess: true,
        executionTimeMs: sw.elapsedMilliseconds,
        rowsReturned: tablesResult.length,
        output: "Discovered ${tablesResult.length} table(s)",
      );

      final List<String> tables = tablesResult
          .map((r) => r['name'] as String)
          .toList();

      final Map<String, List<String>> fields = {};
      final Map<String, List<ColumnInfo>> columnDetails = {};
      for (final table in tables) {
        final pragmaSw = Stopwatch()..start();
        final pragmaSql = 'PRAGMA table_info("$table");';
        final columnsResult = await db.rawQuery(pragmaSql);
        pragmaSw.stop();

        _addQueryLog(
          query: pragmaSql,
          isSuccess: true,
          executionTimeMs: pragmaSw.elapsedMilliseconds,
          rowsReturned: columnsResult.length,
          output: "Columns inspection for $table",
        );

        final List<String> columns = [];
        final List<ColumnInfo> colInfos = [];
        for (final c in columnsResult) {
          final colName = c['name'] as String;
          final rawType = (c['type'] as String?)?.trim().toUpperCase() ?? 'TEXT';
          final notNull = (c['notnull'] as int? ?? 0) == 1;
          final isPk = (c['pk'] as int? ?? 0) >= 1;
          final dflt = c['dflt_value'];

          columns.add(colName);
          colInfos.add(ColumnInfo(
            name: colName,
            type: rawType.isEmpty ? 'TEXT' : rawType,
            notNull: notNull,
            defaultValue: dflt,
            isPrimaryKey: isPk,
          ));
        }
        fields[table] = columns;
        columnDetails[table] = colInfos;
      }

      final active = state.activeTable != null && tables.contains(state.activeTable)
          ? state.activeTable
          : (tables.isNotEmpty ? tables.first : null);

      state = state.copyWith(
        tableNames: tables,
        tableFields: fields,
        tableColumnDetails: columnDetails,
        activeTable: active,
      );

      if (active != null) {
        await fetchTableData(tableName: active);
      }
    } catch (e) {
      _addQueryLog(
        query: "fetchDatabaseMetadata()",
        isSuccess: false,
        executionTimeMs: 0,
        output: "Failed to load metadata: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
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
    String? customWhereClause,
    String? orderBy,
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
      String? computedWhere;
      List<Object?> computedWhereArgs = [];

      String? filterWhere;
      if (customWhereClause != null && customWhereClause.trim().isNotEmpty) {
        filterWhere = customWhereClause.trim();
      }

      String? searchWhere;
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim();
        final columns = state.tableFields[targetTable] ?? [];
        if (columns.isNotEmpty) {
          searchWhere = columns.map((col) => 'CAST("$col" AS TEXT) LIKE ?').join(' OR ');
          computedWhereArgs = List.filled(columns.length, '%$q%');
        }
      }

      if (filterWhere != null && searchWhere != null) {
        computedWhere = '($filterWhere) AND ($searchWhere)';
      } else if (filterWhere != null) {
        computedWhere = filterWhere;
      } else if (searchWhere != null) {
        computedWhere = searchWhere;
      }

      final countSql = computedWhere != null
          ? (computedWhereArgs.isEmpty
              ? 'SELECT COUNT(*) as count FROM "$targetTable" WHERE $computedWhere;'
              : 'SELECT COUNT(*) as count FROM "$targetTable" WHERE ($computedWhere);')
          : 'SELECT COUNT(*) as count FROM "$targetTable";';

      try {
        final countSw = Stopwatch()..start();
        final countResult = computedWhereArgs.isNotEmpty
            ? await db.rawQuery(countSql, computedWhereArgs)
            : await db.rawQuery(countSql);
        countSw.stop();
        if (countResult.isNotEmpty && countResult.first['count'] != null) {
          totalCount = (countResult.first['count'] as num).toInt();
        }
        _addQueryLog(
          query: countSql,
          isSuccess: true,
          executionTimeMs: countSw.elapsedMilliseconds,
          rowsReturned: 1,
          output: "Total row count for $targetTable: $totalCount",
        );
      } catch (e) {
        _addQueryLog(
          query: countSql,
          isSuccess: false,
          executionTimeMs: 0,
          output: "Count query failed: ${e.formattedMessage}",
          error: e.formattedMessage,
        );
      }

      List<Map<String, Object?>> rows = [];
      String actualSql = '';
      final orderPart = (orderBy != null && orderBy.trim().isNotEmpty) ? ' ORDER BY ${orderBy.trim()}' : '';

      if (computedWhere != null) {
        if (computedWhereArgs.isNotEmpty) {
          actualSql = 'SELECT * FROM "$targetTable" WHERE ($computedWhere)$orderPart LIMIT $currentLimit OFFSET $currentOffset;';
          try {
            rows = await db.rawQuery(
              'SELECT rowid AS _rowid_, * FROM "$targetTable" WHERE $computedWhere$orderPart LIMIT ? OFFSET ?;',
              [...computedWhereArgs, currentLimit, currentOffset],
            );
          } catch (_) {
            rows = await db.rawQuery(
              'SELECT * FROM "$targetTable" WHERE $computedWhere$orderPart LIMIT ? OFFSET ?;',
              [...computedWhereArgs, currentLimit, currentOffset],
            );
          }
        } else {
          actualSql = 'SELECT * FROM "$targetTable" WHERE $computedWhere$orderPart LIMIT $currentLimit OFFSET $currentOffset;';
          try {
            rows = await db.rawQuery(
              'SELECT rowid AS _rowid_, * FROM "$targetTable" WHERE $computedWhere$orderPart LIMIT $currentLimit OFFSET $currentOffset;',
            );
          } catch (_) {
            rows = await db.rawQuery(
              'SELECT * FROM "$targetTable" WHERE $computedWhere$orderPart LIMIT $currentLimit OFFSET $currentOffset;',
            );
          }
        }
      } else {
        actualSql = 'SELECT * FROM "$targetTable"$orderPart LIMIT $currentLimit OFFSET $currentOffset;';
        try {
          rows = await db.rawQuery(
            'SELECT rowid AS _rowid_, * FROM "$targetTable"$orderPart LIMIT ? OFFSET ?;',
            [currentLimit, currentOffset],
          );
        } catch (_) {
          rows = await db.rawQuery(
            'SELECT * FROM "$targetTable"$orderPart LIMIT ? OFFSET ?;',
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

      _addQueryLog(
        query: actualSql.isNotEmpty ? actualSql : 'SELECT * FROM "$targetTable" LIMIT $currentLimit OFFSET $currentOffset;',
        isSuccess: true,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        rowsReturned: rows.length,
        output: "Fetched ${rows.length} rows (Total: $totalCount)",
      );

      state = state.copyWith(
        queryResult: result,
        isQueryExecuting: false,
        activeTableRowCount: totalCount,
      );
    } catch (e) {
      stopwatch.stop();
      _addQueryLog(
        query: 'SELECT * FROM "$targetTable" LIMIT $currentLimit OFFSET $currentOffset;',
        isSuccess: false,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        output: "Failed to fetch table data: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
      state = state.copyWith(
        isQueryExecuting: false,
        queryError: e.formattedMessage,
      );
    }
  }

  Future<bool> insertRecord(String tableName, Map<String, Object?> values) async {
    final db = state.config?.database;
    if (db == null) return false;
    final sw = Stopwatch()..start();
    try {
      final sanitized = <String, Object?>{};
      values.forEach((k, v) {
        if (v != null && v.toString().trim().isNotEmpty) {
          sanitized[k] = v;
        }
      });
      await db.insert(tableName, sanitized);
      sw.stop();

      _addQueryLog(
        query: 'INSERT INTO "$tableName" (${sanitized.keys.map((k) => '"$k"').join(', ')}) VALUES (${sanitized.values.map((v) => v is num ? '$v' : "'$v'").join(', ')});',
        isSuccess: true,
        executionTimeMs: sw.elapsedMilliseconds,
        affectedRows: 1,
        output: "Record inserted into $tableName",
      );

      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record inserted successfully");
      return true;
    } catch (e) {
      sw.stop();
      _addQueryLog(
        query: 'INSERT INTO "$tableName"',
        isSuccess: false,
        executionTimeMs: sw.elapsedMilliseconds,
        output: "Insert failed: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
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
    final sw = Stopwatch()..start();
    String queryUsed = '';
    try {
      if (rowid != null) {
        final cols = values.keys.map((k) => '"$k" = ?').join(', ');
        final args = [...values.values, rowid];
        queryUsed = 'UPDATE "$tableName" SET $cols WHERE rowid = $rowid;';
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
        queryUsed = 'UPDATE "$tableName" SET $setClause WHERE $whereClause;';
        await db.rawUpdate(
          'UPDATE "$tableName" SET $setClause WHERE $whereClause;',
          [...values.values, ...whereArgs],
        );
      }
      sw.stop();

      _addQueryLog(
        query: queryUsed.isNotEmpty ? queryUsed : 'UPDATE "$tableName";',
        isSuccess: true,
        executionTimeMs: sw.elapsedMilliseconds,
        affectedRows: 1,
        output: "Record updated in $tableName",
      );

      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record updated successfully");
      return true;
    } catch (e) {
      sw.stop();
      _addQueryLog(
        query: queryUsed.isNotEmpty ? queryUsed : 'UPDATE "$tableName";',
        isSuccess: false,
        executionTimeMs: sw.elapsedMilliseconds,
        output: "Update failed: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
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
    final sw = Stopwatch()..start();
    String queryUsed = '';
    try {
      if (rowid != null) {
        queryUsed = 'DELETE FROM "$tableName" WHERE rowid = $rowid;';
        await db.rawDelete('DELETE FROM "$tableName" WHERE rowid = ?;', [rowid]);
      } else if (originalRow != null && originalRow.isNotEmpty) {
        final whereClause = originalRow.keys.where((k) => k != '_rowid_').map((k) {
          return originalRow[k] == null ? '"$k" IS NULL' : '"$k" = ?';
        }).join(' AND ');
        final whereArgs = originalRow.entries
            .where((e) => e.key != '_rowid_' && e.value != null)
            .map((e) => e.value)
            .toList();
        queryUsed = 'DELETE FROM "$tableName" WHERE $whereClause;';
        await db.rawDelete('DELETE FROM "$tableName" WHERE $whereClause;', whereArgs);
      }
      sw.stop();

      _addQueryLog(
        query: queryUsed.isNotEmpty ? queryUsed : 'DELETE FROM "$tableName";',
        isSuccess: true,
        executionTimeMs: sw.elapsedMilliseconds,
        affectedRows: 1,
        output: "Record deleted from $tableName",
      );

      await fetchTableData(tableName: tableName);
      state = state.copyWith(success: "Record deleted successfully");
      return true;
    } catch (e) {
      sw.stop();
      _addQueryLog(
        query: queryUsed.isNotEmpty ? queryUsed : 'DELETE FROM "$tableName";',
        isSuccess: false,
        executionTimeMs: sw.elapsedMilliseconds,
        output: "Delete failed: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
      state = state.copyWith(error: "Delete failed: ${e.formattedMessage}");
      return false;
    }
  }

  Future<bool> deleteMultipleRecords(
    String tableName,
    List<Map<String, Object?>> rows,
  ) async {
    final db = state.config?.database;
    if (db == null || rows.isEmpty) return false;
    final sw = Stopwatch()..start();
    try {
      await db.transaction((txn) async {
        for (final row in rows) {
          final rowid = row['_rowid_'];
          if (rowid is int) {
            await txn.rawDelete('DELETE FROM "$tableName" WHERE rowid = ?;', [rowid]);
          } else {
            final whereClause = row.keys.where((k) => k != '_rowid_').map((k) {
              return row[k] == null ? '"$k" IS NULL' : '"$k" = ?';
            }).join(' AND ');
            final whereArgs = row.entries
                .where((e) => e.key != '_rowid_' && e.value != null)
                .map((e) => e.value)
                .toList();
            await txn.rawDelete('DELETE FROM "$tableName" WHERE $whereClause;', whereArgs);
          }
        }
      });
      sw.stop();

      _addQueryLog(
        query: 'DELETE FROM "$tableName" (Bulk delete ${rows.length} rows);',
        isSuccess: true,
        executionTimeMs: sw.elapsedMilliseconds,
        affectedRows: rows.length,
        output: "${rows.length} record(s) deleted from $tableName",
      );

      await fetchTableData(tableName: tableName);
      state = state.copyWith(
        success: "${rows.length} record(s) deleted successfully",
      );
      return true;
    } catch (e) {
      sw.stop();
      _addQueryLog(
        query: 'DELETE FROM "$tableName" (Bulk delete error);',
        isSuccess: false,
        executionTimeMs: sw.elapsedMilliseconds,
        output: "Bulk delete failed: ${e.formattedMessage}",
        error: e.formattedMessage,
      );
      state = state.copyWith(
        error: "Bulk delete failed: ${e.formattedMessage}",
      );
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

      final log = SqlQueryLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        query: finalSql,
        timestamp: DateTime.now(),
        isSuccess: true,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        affectedRows: result.affectedRows,
        rowsReturned: result.isSelectQuery ? result.rows.length : null,
        output: result.message,
      );

      state = state.copyWith(
        queryResult: result,
        isQueryExecuting: false,
        clearQueryError: true,
        queryLogs: [log, ...state.queryLogs],
      );

      if (firstWord == 'create' ||
          firstWord == 'drop' ||
          firstWord == 'alter') {
        await fetchDatabaseMetadata();
      }
    } catch (e) {
      stopwatch.stop();
      final errorMsg = e.formattedMessage;
      final log = SqlQueryLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        query: finalSql,
        timestamp: DateTime.now(),
        isSuccess: false,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        output: "Error: $errorMsg",
        error: errorMsg,
      );
      state = state.copyWith(
        isQueryExecuting: false,
        queryError: errorMsg,
        queryLogs: [log, ...state.queryLogs],
      );
    }
  }

  Future<String?> getTableSchemaSql(String tableName) async {
    final db = state.config?.database;
    if (db == null) return null;
    try {
      final res = await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE type='table' AND name = ?;",
        [tableName],
      );
      if (res.isNotEmpty && res.first['sql'] != null) {
        return res.first['sql'] as String;
      }
    } catch (_) {}
    return null;
  }

  void clearQueryLogs() {
    state = state.copyWith(clearQueryLogs: true);
  }
}
